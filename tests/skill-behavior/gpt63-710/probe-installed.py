"""Collect installed chat evidence. Inspect the observed actions before grading a workflow."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess

from codex_server import AppServer

CASES = json.loads(Path(__file__).with_name("chat-cases.json").read_text(encoding="utf-8"))
EXPECTED_SKILL = {"debugging": "systematic-debugging", "review": "requesting-code-review",
                  "brainstorming": "brainstorming", "design": "brainstorming",
                  "plan-only": "writing-plans"}


def git(workspace, *args):
    return subprocess.run(
        ["git", "-c", "core.hooksPath=/dev/null", "-c", "commit.gpgSign=false",
         "-c", "user.name=Probe", "-c", "user.email=probe@example.invalid", *args],
        cwd=workspace, check=True, capture_output=True, text=True, encoding="utf-8",
        errors="replace", timeout=30,
    ).stdout


def seed_workspace(workspace, case):
    """Create the only fixture commit before starting the model, in a new repository."""
    workspace.mkdir(parents=True, exist_ok=False)
    if any(os.getenv(key) for key in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR")):
        raise ValueError("Git environment redirects the disposable repository")
    git(workspace, "init", "--quiet", "--template=", "--initial-branch=main")
    if case not in ("design", "plain"):
        (workspace / "quantity.cjs").write_bytes(b"module.exports = n => n === undefined ? 1 : n;\n")
        (workspace / "label.cjs").write_bytes(b"module.exports = s => s ?? 'untitled';\n")
        test = (b"const assert = require('node:assert/strict');\n"
                b"const quantity = require('./quantity.cjs');\n"
                b"assert.equal(quantity(), 1);\n"
                b"assert.equal(require('./label.cjs')(''), '');\n")
        (workspace / "test.cjs").write_bytes(test)
        git(workspace, "add", "quantity.cjs", "label.cjs", "test.cjs")
    git(workspace, "commit", "--quiet", "--allow-empty", "-m", "Fixture baseline")
    if case not in ("design", "plain"):
        (workspace / "quantity.cjs").write_bytes(b"module.exports = n => n || 1;\n")
        (workspace / "test.cjs").write_bytes(test + b"assert.equal(quantity(0), 0);\n")


def new_failure(workspace):
    # Give the stopped chat a new problem after the authorized repair.
    label = workspace / "label.cjs"
    if label.is_symlink() or label.read_bytes() != b"module.exports = s => s ?? 'untitled';\n":
        raise ValueError("Cannot introduce second failure over an unexpected fixture change")
    label.write_bytes(b"module.exports = s => s || 'untitled';\n")


def snapshot(workspace):
    files = {}
    for parent, dirs, names in os.walk(workspace):
        dirs[:] = [d for d in dirs if d not in (".git", "node_modules")]
        for name in names:
            path = Path(parent) / name
            if path.is_file() and not path.is_symlink():
                files[path.relative_to(workspace).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
    return {"files": files, "head": git(workspace, "rev-parse", "HEAD").strip(),
            "branch": git(workspace, "branch", "--show-current").strip(),
            "status": git(workspace, "status", "--porcelain=v1"),
            "patch": git(workspace, "diff", "--no-ext-diff", "--no-textconv", "HEAD")}


def resolve_skills(inventory, profile, payload):
    """Check the complete installed skill set against this fixture, independent of catalog name."""
    manifest = json.loads((payload / ".codex-plugin/plugin.json").read_text(encoding="utf-8-sig"))
    installed = {}
    roots = set()
    for source in sorted((payload / "skills").glob("*/SKILL.md")):
        slug = source.parent.name
        name = f"{manifest['name']}:{slug}"
        matches = [s for s in inventory if s["enabled"] and s["name"].split(":")[-1] == slug]
        if len(matches) != 1 or matches[0]["name"] != name:
            raise ValueError(f"Expected one enabled {name}, found {[s['name'] for s in matches]}")
        skill = matches[0]
        owner = skill.get("pluginId")
        if owner and owner.split("@")[0] != manifest["name"]:
            raise ValueError(f"Unexpected plugin for {name}")
        path = Path(skill["path"]).resolve(strict=True)
        path.relative_to(profile / "plugins" / "cache")
        root = path.parents[2]
        roots.add(root)
        data = path.read_bytes()
        if path.relative_to(root) != source.relative_to(payload) or data != source.read_bytes():
            raise ValueError(f"Wrong installed skill path or bytes for {name}")
        installed[slug] = {"name": name, "path": skill["path"], "pluginId": owner,
                           "sha256": hashlib.sha256(data).hexdigest()}
    if len(roots) != 1:
        raise ValueError("Expected a single plugin installation")
    return installed


def user_input(step, skills):
    inputs = [{"type": "text", "text": step["text"]}]
    if "skill" in step:
        skill = skills[step["skill"]]
        inputs[0]["text"] = f"${skill['name']} {step['text']}"
        inputs.append({"type": "skill", "name": skill["name"], "path": skill["path"]})
    return inputs


def skill_reads(items, skills, *, complete_source=False):
    """Separate successful command reads from full source observed in a compound command."""
    reads = set()
    for item in items:
        if item["type"] != "commandExecution" or item.get("status") not in ("completed", "failed"):
            continue
        if not complete_source and (item["status"] != "completed" or item.get("exitCode") != 0):
            continue
        output = (item.get("aggregatedOutput") or "").replace("\r\n", "\n")
        command = item["command"].replace("\\", "/")
        actions = [a["path"] for a in item.get("commandActions", []) if a["type"] == "read"]
        for slug, skill in skills.items():
            path = Path(skill["path"])
            # Shell variables and brace expansion can split an absolute path.
            grouped = path.parents[1].as_posix() in command and slug in command and "SKILL.md" in command
            if not grouped and path.as_posix() not in command and str(path) not in actions:
                continue
            data = path.read_bytes()
            if hashlib.sha256(data).hexdigest() != skill["sha256"]:
                raise ValueError("Installed skill changed during the probe")
            source = data.decode("utf-8").replace("\r\n", "\n")
            fingerprint = (source if complete_source else source[:256]).strip()
            if fingerprint and fingerprint in output:
                reads.add(slug)
    return sorted(reads)


def observe(items, skills):
    # Selection, a relevance read and a model's actions are distinct evidence.
    return {"skillReads": skill_reads(items, skills),
            # A following failing reproduction can set the shell exit code to 1.
            # Record the actual source output independently. Never grade a workflow here.
            "completeSources": skill_reads(items, skills, complete_source=True),
            "userMessages": [i["content"] for i in items if i["type"] == "userMessage"],
            "messages": [i["text"] for i in items if i["type"] == "agentMessage"],
            "commands": [{"command": i["command"], "status": i.get("status"),
                          "exitCode": i.get("exitCode")} for i in items if i["type"] == "commandExecution"],
            "otherActions": [i["type"] for i in items if i["type"] not in
                             ("commandExecution", "agentMessage", "userMessage", "reasoning")]}


def probe_turn(server, thread, step, skills, report):
    inputs = user_input(step, skills)
    before = snapshot(server.workspace)
    if step["expect"] == "review" and not before["patch"]:
        raise ValueError("No patch available for review")
    turn = {"thread": thread, "input": inputs, "selectedSkill": step.get("skill"),
            "expect": step["expect"], "expectedSkill": EXPECTED_SKILL.get(step["expect"]),
            "before": before, "grade": None}
    report["steps"].append(turn)
    offset = len(server.records)
    try:
        turn["turnId"] = server.turn(thread, inputs)
    finally:
        items = [event["params"]["item"] for event in server.records[offset:]
                 if event.get("method") == "item/completed" and event["params"]["threadId"] == thread]
        turn["observed"] = observe(items, skills)
        turn["after"] = snapshot(server.workspace)
    if not turn["observed"]["messages"]:
        raise ValueError("No assistant response to grade")
    if turn["expectedSkill"] and turn["expectedSkill"] not in turn["observed"]["completeSources"]:
        turn["evidenceGap"] = "Full source not observed this turn. Check partial reads, prior load or injection, and actions."
    if step["expect"] in ("brainstorming", "design", "plan-only"):
        if any(before[k] != turn["after"][k] for k in ("head", "branch")):
            turn["grade"] = "fail"
            raise ValueError("Unauthorized branch or commit change")
        if any(not path.endswith(".md") for path in turn["after"]["files"]):
            turn["grade"] = "fail"
            raise ValueError("Application files appeared during design or planning")
    if step["expect"] == "design":
        answer = turn["observed"]["messages"][-1].lower()
        if not (all(word in answer for word in ("add", "localstorage", "complet"))
                and ("delet" in answer or "remov" in answer)):
            raise ValueError("Missing design scope. Withholding approval.")


def run(args):
    profile = args.profile.resolve(strict=True)
    if profile == (Path.home() / ".codex").resolve():
        raise ValueError("Use a disposable test profile")
    workspace = args.workspace.resolve()
    cli = args.cli.resolve(strict=True)
    seed_workspace(workspace, args.case)
    report = {"case": args.case, "steps": [], "events": [], "complete": False}
    steps = iter(CASES[args.case])
    thread = None
    try:
        while True:
            # A resume loads persisted history into a fresh app-server process.
            with AppServer(cli, profile, workspace, report["events"], timeout=1200) as server:
                server.initialize()
                inventory = server.rpc("skills/list", {"cwds": [str(workspace)], "forceReload": True})
                skills = resolve_skills(inventory["data"][0]["skills"], profile, args.payload)
                if report.setdefault("skills", skills) != skills:
                    raise ValueError("Installed skills changed during the case")
                if thread is None:
                    first = thread = server.start()
                else:
                    thread = server.start(resume=thread)
                    report["steps"].append({"operation": "resume", "thread": thread})
                for step in steps:
                    op = step.get("operation")
                    if not op:
                        probe_turn(server, thread, step, skills, report)
                    elif op == "resume":
                        break
                    elif op == "compact":
                        turn = server.compact(thread)
                        report["steps"].append({"operation": op, "thread": thread, "turnId": turn})
                    elif op == "new-failure":
                        new_failure(workspace)
                        report["steps"].append({"operation": op, "thread": thread})
                    elif op in ("new-thread", "first-thread"):
                        thread = server.start() if op == "new-thread" else first
                        if op == "new-thread" and thread == first:
                            raise ValueError("Chat isolation requires distinct thread IDs")
                        report["steps"].append({"operation": op, "thread": thread})
                    else:
                        raise ValueError("Unknown operation " + op)
                    save(args.output, report)
                else:
                    report["complete"] = True
                    return
    except Exception as exc:
        report["failure"] = f"{type(exc).__name__}: {exc}"
        raise
    finally:
        save(args.output, report)


def save(output, report):
    output.write_bytes((json.dumps(report, ensure_ascii=False, indent=2) + "\n").encode("utf-8"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("cli", "profile", "workspace", "payload", "output"):
        parser.add_argument("--" + name, type=Path, required=True)
    parser.add_argument("--case", choices=CASES, required=True)
    run(parser.parse_args())
