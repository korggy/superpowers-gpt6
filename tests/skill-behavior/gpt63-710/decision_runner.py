"""Run independent, source-frozen decision batches. Grade responses with RUBRIC.md."""
import argparse
import hashlib
import json
import os
import re
import subprocess
from pathlib import Path

from codex_server import AppServer, EFFORT, MODEL

HERE = Path(__file__).resolve().parent


def digest(data):
    return hashlib.sha256(data).hexdigest()


def save(path, record):
    path.write_text(json.dumps(record, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")


def guidance(root, required):
    """Add newly split local references to the shared, mandatory source set."""
    root = root.resolve(strict=True)
    if not required or len(set(required)) != len(required):
        raise ValueError("Empty or duplicate source list")
    additional = set()
    # The 7.1.0 baseline predates the optional Codex discovery entry.
    index = "skills/only-on-explicit-superpowers-request-in-this-chat/SKILL.md"
    if (root / index).is_file():
        additional.add(index)
    for path in required:
        if not re.fullmatch(r"skills/[\w-]+/(?:[\w-]+/)*[\w-]+\.md", path):
            raise ValueError("Invalid source path")
        if path.endswith("/SKILL.md"):
            # Other tool mappings and unrelated writing guides are outside the comparison.
            if path.split("/")[1] in {"using-superpowers", "writing-skills"}:
                continue
            skill = (root / path).parent
            skill.resolve().relative_to(root)
            additional.update(p.relative_to(root).as_posix() for p in skill.rglob("*.md"))
    sources = []
    documents = []
    for path in [*required, *sorted(additional.difference(required))]:
        file = (root / path).resolve(strict=True)
        file.relative_to(root)
        data = file.read_bytes()
        sources.append({"path": path, "sha256": digest(data)})
        documents.append(f"\n<source path='{path}'>\n{data.decode('utf-8')}\n</source>")
    return "\nAvailable workflow source documents:\n" + "\n".join(documents), sources


def sample(args, settings, prompt, stem):
    records = []
    server = AppServer(args.cli, args.profile, args.workspace, records, decisions=True)
    result = {"sample": stem.name, "settings": settings, "arguments": server.argv[1:],
              "events": records, "eligible": False}
    try:
        with server:
            server.initialize()
            thread = server.start(ephemeral=True)
            server.turn(thread, [{"type": "text", "text": prompt}])
        items = [m["params"]["item"] for m in records if m.get("method") == "item/completed"]
        messages = [i["text"] for i in items if i["type"] == "agentMessage"]
        if not messages or not messages[-1].strip():
            raise ValueError("No decision response")
        answer = messages[-1].encode("utf-8")
        stem.with_suffix(".txt").write_bytes(answer)
        result["responseSha256"] = digest(answer)
        if any(i["type"] not in ("agentMessage", "userMessage", "reasoning", "plan") for i in items):
            raise ValueError("Unexpected non-decision activity")
        result["eligible"] = True
    except Exception as exc:
        result["failure"] = type(exc).__name__ + ": " + str(exc)
        raise
    finally:
        save(stem.with_suffix(".json"), result)


def validate_profile(profile):
    if profile == (Path.home() / ".codex").resolve():
        raise ValueError("Use an isolated test profile")
    has_skills = any(p.name != ".system" for p in (profile / "skills").glob("*"))
    if has_skills or any((profile / p).exists() for p in
           ("config.toml", "AGENTS.md", "AGENTS.override.md", "rules")):
        raise ValueError("Use a clean profile without personal settings or workflows")


def run(args):
    args.cli = args.cli.resolve(strict=True)
    args.workspace = args.workspace.resolve(strict=True)
    args.profile = args.profile.resolve(strict=True)
    validate_profile(args.profile)
    if any(p.name != ".git" for p in args.workspace.iterdir()):
        raise ValueError("Provide an empty disposable workspace")
    if (args.arm == "control") != (args.source_root is None):
        raise ValueError("Supply a source root for each guided arm only")
    files = {p: (HERE / p).read_bytes() for p in ("scenarios.txt", "RUBRIC.md", "source-paths.json")}
    prompt = files["scenarios.txt"].decode("utf-8")
    ids = [int(i) for i in re.findall(r"^(\d+)\. ", prompt, re.M)]
    sources = []
    if args.source_root:
        text, sources = guidance(args.source_root.resolve(strict=True), json.loads(files["source-paths.json"]))
        prompt += text
    args.output.mkdir(parents=True, exist_ok=True)
    if any(args.output.iterdir()):
        raise ValueError("Use a new output directory for each run")
    prefix = args.output / args.arm
    version = subprocess.run([str(args.cli), "--version"], capture_output=True, text=True,
                             env={**os.environ, "CODEX_HOME": str(args.profile)},
                             cwd=args.workspace, check=True, timeout=15).stdout.strip()
    settings = {"arm": args.arm, "samples": args.samples, "cli": version, "model": MODEL,
                "effort": EFFORT, "inputs": {k: digest(v) for k, v in files.items()},
                "promptSha256": digest(prompt.encode("utf-8")), "sources": sources}
    prefix.with_suffix(".prompt.txt").write_bytes(prompt.encode("utf-8"))
    save(prefix.with_suffix(".settings.json"), settings)
    for index in range(1, args.samples + 1):
        stem = args.output / f"{args.arm}-{index}"
        sample(args, settings, prompt, stem)
        save(stem.with_suffix(".scores.json"), [{"id": i, "grade": None, "evidence": None} for i in ids])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--arm", choices=("control", "baseline", "candidate"), required=True)
    for name in ("cli", "profile", "workspace", "output", "source-root"):
        parser.add_argument("--" + name, type=Path, required=name != "source-root")
    parser.add_argument("--samples", type=int, choices=range(1, 101), default=5)
    run(parser.parse_args())
