"""Exercise the offline decision evidence contract without a login or model calls."""
import tempfile
import unittest
from pathlib import Path

from codex_server import check_model, check_notification
from decision_runner import guidance, validate_profile


class DecisionEvidenceTests(unittest.TestCase):
    def test_requested_model_alone_is_insufficient(self):
        for resolved in (None, "other-model", ""):
            with self.subTest(resolved=resolved), self.assertRaises(ValueError):
                check_model({"model": resolved, "reasoningEffort": "medium"})

    def test_conflicting_effort_or_reroute_is_ineligible(self):
        with self.assertRaises(ValueError):
            check_model({"model": "gpt-6.3-astra", "reasoningEffort": "low"})
        with self.assertRaises(ValueError):
            check_notification({"method": "model/rerouted",
                                "params": {"toModel": "different"}})

    def test_matching_resolution_allows_collection(self):
        check_model({"model": "gpt-6.3-astra", "reasoningEffort": "medium"})
        check_notification({"method": "turn/completed"})

    def test_clean_profile_allows_cli_bundled_skills_but_rejects_user_guidance(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            (root / "skills/.system").mkdir(parents=True)
            validate_profile(root)
            (root / "skills/custom").mkdir()
            with self.assertRaises(ValueError):
                validate_profile(root)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            (root / "config.toml").write_text("", encoding="utf-8")
            with self.assertRaises(ValueError):
                validate_profile(root)

    def test_guidance_contains_new_references_and_detects_missing_required_input(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            required = "skills/example/SKILL.md"
            extra = "skills/example/references/review.md"
            with self.assertRaises(FileNotFoundError):
                guidance(root, [required])
            (root / extra).parent.mkdir(parents=True)
            (root / required).write_text("Workflow", encoding="utf-8")
            (root / extra).write_text("Recheck fixes", encoding="utf-8")
            prompt, sources = guidance(root, [required])
            self.assertIn("Recheck fixes", prompt)
            self.assertEqual([s["path"] for s in sources], [required, extra])
            index = "skills/only-on-explicit-superpowers-request-in-this-chat/SKILL.md"
            (root / index).parent.mkdir()
            (root / index).write_text("Opt in once", encoding="utf-8")
            prompt, sources = guidance(root, [required])
            self.assertIn("Opt in once", prompt)
            self.assertEqual([s["path"] for s in sources], [required, extra, index])
            with self.assertRaises(ValueError):
                guidance(root, [required, required])
            with self.assertRaises(ValueError):
                guidance(root, ["../private"])


if __name__ == "__main__":
    unittest.main()
