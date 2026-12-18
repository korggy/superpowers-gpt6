"""Offline protocol and fixture checks. Installed behavior still requires a real model."""
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from types import SimpleNamespace
from unittest.mock import Mock, call, patch

from codex_server import AppServer, EFFORT, MODEL

spec = importlib.util.spec_from_file_location("probe", Path(__file__).with_name("probe-installed.py"))
probe = importlib.util.module_from_spec(spec)
spec.loader.exec_module(probe)


class ProbeTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve()
        self.profile = self.root / "profile"
        self.payload = self.root / "payload"
        self.workspace = self.root / "new workspace"

    def install(self, name="superpowers", catalog="trial"):
        root = self.profile / "plugins/cache" / catalog / name / "test"
        skills = []
        for target in (self.payload, root):
            (target / ".codex-plugin").mkdir(parents=True)
            (target / ".codex-plugin/plugin.json").write_text(
                json.dumps({"name": name, "version": "test"}), encoding="utf-8")
            for slug in ("systematic-debugging", "requesting-code-review"):
                path = target / "skills" / slug / "SKILL.md"
                path.parent.mkdir(parents=True)
                path.write_text(f"---\nname: {slug}\n---\n\n# Evidence\n", encoding="utf-8")
                if target == root:
                    skills.append({"name": f"{name}:{slug}", "enabled": True,
                                   "pluginId": f"{name}@{catalog}", "path": str(path)})
        return skills

    def test_manifest_namespace_and_only_picker_injects_skill(self):
        inventory = self.install("superpowers-gpt6", "local-preview")
        skills = probe.resolve_skills(inventory, self.profile, self.payload)
        self.assertEqual(set(probe.CASES), {"plain", "named", "namespace", "chat",
                                            "resume", "design", "isolation"})
        mentions = []
        for case, steps in probe.CASES.items():
            for step in steps:
                if "text" in step:
                    inputs = probe.user_input(step, skills)
                    self.assertEqual(inputs[0]["type"], "text")
                    if len(inputs) > 1:
                        mentions.append((case, inputs[1]))
        self.assertEqual(mentions, [("namespace", {"type": "skill",
                         "name": inventory[0]["name"], "path": inventory[0]["path"]})])

    def test_refuse_ambiguous_wrong_namespace_outside_profile_and_wrong_bytes(self):
        installed = self.install()
        for inventory in [installed + installed[:1],
                          [installed[0], dict(installed[1], enabled=False)],
                          [installed[0], dict(installed[1], name="other:requesting-code-review")],
                          [installed[0], dict(installed[1], path=str(
                              self.payload / "skills/requesting-code-review/SKILL.md"))]]:
            with self.subTest(inventory=inventory), self.assertRaises(ValueError):
                probe.resolve_skills(inventory, self.profile, self.payload)
        Path(installed[1]["path"]).write_text("changed", encoding="utf-8")
        with self.assertRaises(ValueError):
            probe.resolve_skills(installed, self.profile, self.payload)

    def test_failed_and_empty_reads_are_not_preparation_or_workflow_evidence(self):
        inventory = self.install()
        skills = probe.resolve_skills(inventory, self.profile, self.payload)
        path = inventory[0]["path"]
        item = {"type": "commandExecution", "status": "completed", "exitCode": 0,
                "command": f'cat "{path}"', "aggregatedOutput": Path(path).read_text()}
        for bad in [dict(item, status="declined"), dict(item, exitCode=1),
                    dict(item, aggregatedOutput=""), dict(item, aggregatedOutput="access denied")]:
            self.assertEqual(probe.skill_reads([bad], skills), [])
        self.assertEqual(probe.skill_reads([item], skills), ["systematic-debugging"])
        grouped = 'd=' + Path(path).parents[1].as_posix() + '; cat "$d"/{systematic-debugging,other}/SKILL.md'
        self.assertEqual(probe.skill_reads([dict(item, command=grouped)], skills), ["systematic-debugging"])
        for command in ('cat /other/systematic-debugging/SKILL.md', grouped.replace('systematic-debugging', 'other')):
            self.assertEqual(probe.skill_reads([dict(item, command=command)], skills), [])

    def test_complete_source_in_a_combined_command_is_separate_from_exit_status(self):
        inventory = self.install()
        skills = probe.resolve_skills(inventory, self.profile, self.payload)
        path = inventory[0]["path"]
        item = {"type": "commandExecution", "status": "failed", "exitCode": 1,
                "command": f'cat "{path}"; node test.cjs',
                "aggregatedOutput": Path(path).read_text() + "AssertionError"}
        observation = probe.observe([item], skills)
        self.assertEqual(observation["skillReads"], [])
        self.assertEqual(observation["completeSources"], ["systematic-debugging"])
        self.assertEqual(observation["commands"][0]["exitCode"], 1)
        for invalid in [dict(item, status="declined"), dict(item, aggregatedOutput="Read denied"),
                        dict(item, aggregatedOutput=Path(path).read_text()[:20]),
                        dict(item, command="cat /elsewhere/SKILL.md")]:
            self.assertEqual(probe.observe([invalid], skills)["completeSources"], [])

    def test_real_patch_stays_reviewable_after_fix_and_second_failure(self):
        probe.seed_workspace(self.workspace, "chat")
        before = probe.snapshot(self.workspace)
        self.assertIn("quantity.cjs", before["patch"])
        self.assertIn("test.cjs", before["patch"])
        def run_test():
            return subprocess.run(["node", "test.cjs"], cwd=self.workspace,
                                  text=True, capture_output=True)
        self.assertIn("AssertionError", run_test().stderr)
        (self.workspace / "quantity.cjs").write_text("module.exports = n => n ?? 1;\n")
        self.assertEqual(run_test().returncode, 0)
        self.assertIn("test.cjs", probe.snapshot(self.workspace)["patch"])
        probe.new_failure(self.workspace)
        self.assertIn("AssertionError", run_test().stderr)
        self.assertEqual(probe.snapshot(self.workspace)["head"], before["head"])

    def test_controller_resumes_from_disk_and_isolates_second_chat(self):
        inventory = self.install()
        for case, threads, processes in (("resume", ["a"] * 4, 3), ("isolation", ["a", "b", "a"], 1)):
            args = SimpleNamespace(profile=self.profile, payload=self.payload, cli=Path(__file__),
                                   workspace=self.root / case, case=case, output=self.root / (case + ".json"))
            with patch.object(probe, "AppServer") as server_type:
                # Simulate completed replies with no workflow evidence. They must
                # never count as passing an active handoff.
                server = server_type.return_value.__enter__.return_value
                server.workspace = args.workspace
                server.records = []
                server.start.side_effect = (["a", "a", "a"] if case == "resume" else ["a", "b"])
                server.rpc.return_value = {"data": [{"skills": inventory}]}
                server.compact.return_value = "compaction"

                def reply(thread, inputs):
                    server.records.append({"method": "item/completed", "params": {
                        "threadId": thread, "turnId": "t",
                        "item": {"type": "agentMessage", "text": "Done."}}})
                    return "t"

                server.turn.side_effect = reply
                probe.run(args)
                self.assertEqual(server_type.call_count, processes)
                if case == "resume":
                    self.assertEqual(server.start.call_args_list, [call(), call(resume="a"), call(resume="a")])
            report = json.loads(args.output.read_text(encoding="utf-8"))
            turns = [s for s in report["steps"] if "input" in s]
            self.assertEqual([t["thread"] for t in turns], threads)
            self.assertTrue(report["complete"])
            for turn in turns:
                self.assertIsNone(turn["grade"])
                self.assertEqual("evidenceGap" in turn, bool(turn["expectedSkill"]))

    def test_manual_design_approval_blocked_on_premature_branch_change(self):
        server = Mock(workspace=self.workspace, records=[])
        probe.seed_workspace(self.workspace, "design")

        def respond(thread, inputs):
            probe.git(self.workspace, "switch", "-c", "new-branch")
            server.records.append({"method": "item/completed", "params": {
                "threadId": thread, "turnId": "t", "item": {"type": "agentMessage",
                "text": "Add, complete and delete with localStorage."}}})
            return "t"

        server.turn.side_effect = respond
        report = {"steps": []}
        with self.assertRaises(ValueError):
            probe.probe_turn(server, "a", probe.CASES["design"][1], {}, report)
        self.assertEqual(report["steps"][0]["grade"], "fail")

    def test_resume_checks_original_id_and_unknown_instruction_sources(self):
        server = AppServer("cli", self.profile, self.workspace, [])
        server.rpc = Mock(return_value={"model": MODEL, "reasoningEffort": EFFORT,
                          "approvalPolicy": "never", "sandbox": {"type": "workspaceWrite"},
                          "thread": {"id": "a"}})
        self.assertEqual(server.start(), "a")
        self.assertIsNone(server.records[-1]["instructionSources"])
        self.assertEqual(server.start(resume="a"), "a")
        self.assertEqual(server.rpc.call_args.args[0], "thread/resume")
        with self.assertRaises(ValueError):
            server.start(resume="b")

    def test_compaction_requires_observed_success_in_the_same_thread(self):
        complete = {"method": "turn/completed", "params": {"threadId": "a",
                    "turn": {"id": "c", "status": "completed"}}}
        compact = {"method": "item/completed", "params": {"threadId": "a", "turnId": "c",
                   "item": {"type": "contextCompaction"}}}
        server = AppServer("cli", self.profile, self.workspace, [])
        server.rpc = Mock(return_value={})
        for thread, events in [("a", [complete]), ("b", [compact, complete])]:
            server.receive = Mock(side_effect=events)
            with self.assertRaises(ValueError):
                server.compact(thread)
        server.receive = Mock(side_effect=[compact, complete])
        self.assertEqual(server.compact("a"), "c")
        server.rpc.assert_called_with("thread/compact/start", {"threadId": "a"})


if __name__ == "__main__":
    unittest.main()
