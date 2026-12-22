"""Tests for the changed-app-copy translation coverage gate."""

import importlib.util
import json
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
MODULE_PATH = ROOT / "scripts/check_app_translation_coverage.py"
SPEC = importlib.util.spec_from_file_location("app_translation_coverage", MODULE_PATH)
coverage = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(coverage)


class AppTranslationCoverageTests(unittest.TestCase):
    def test_registry_has_185_unique_codes_including_english(self) -> None:
        codes = coverage.language_codes(ROOT / "docs/languages.csv")
        self.assertEqual(len(codes), 185)
        self.assertEqual(len(set(codes)), 185)
        self.assertIn("en", codes)

    def test_registry_code_maps_to_arb_filename(self) -> None:
        self.assertEqual(
            coverage.arb_path("pt-PT"),
            Path("lib/l10n/arb/app_pt_PT.arb"),
        )

    def test_changed_message_keys_ignore_arb_metadata(self) -> None:
        before = {"@@locale": "en", "@title": {"description": "title"}, "title": "Title"}
        after = {"@@locale": "en", "@title": {"description": "new note"}, "title": "A title"}
        self.assertEqual(coverage.changed_message_keys(before, after), {"title"})

    def test_translation_only_change_to_unknown_key_is_not_silently_ignored(self) -> None:
        self.assertEqual(
            coverage.orphaned_translation_keys({"unregistered"}, {"title"}, {"title"}),
            {"unregistered"},
        )

    def test_removed_english_key_does_not_require_translation_coverage(self) -> None:
        self.assertEqual(
            coverage.orphaned_translation_keys({"oldLabel"}, {"oldLabel"}, set()),
            set(),
        )

    def test_changed_english_copy_requires_all_185_arb_files(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            docs = root / "docs"
            docs.mkdir()
            codes = ["en", *[f"l{i:03}" for i in range(1, 185)]]
            (docs / "languages.csv").write_text(
                "Locale code,Language name\n"
                + "".join(f"{code},Language {code}\n" for code in codes),
                encoding="utf-8",
            )
            for code in codes:
                path = root / coverage.arb_path(code)
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(
                    json.dumps({"@@locale": code, "newLabel": "Translated"}),
                    encoding="utf-8",
                )

            def fake_load(_root: Path, revision: str, _path: Path):
                value = "Old label" if revision == "base" else "New label"
                return {"@@locale": "en", "newLabel": value}

            with (
                patch.object(coverage, "changed_arb_paths", return_value=[coverage.arb_path("en")]),
                patch.object(coverage, "load_arb_at", side_effect=fake_load),
            ):
                changed, errors = coverage.check_changed_copy(root, "base", "head")

            self.assertEqual(changed, {"newLabel"})
            self.assertEqual(errors, [])
            (root / coverage.arb_path("l001")).unlink()
            with (
                patch.object(coverage, "changed_arb_paths", return_value=[coverage.arb_path("en")]),
                patch.object(coverage, "load_arb_at", side_effect=fake_load),
            ):
                _, errors = coverage.check_changed_copy(root, "base", "head")

        self.assertEqual(len(errors), 1)
        self.assertIn("l001: missing", errors[0])

    def test_missing_english_source_fails_closed(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            docs = root / "docs"
            docs.mkdir()
            codes = ["en", *[f"l{i:03}" for i in range(1, 185)]]
            (docs / "languages.csv").write_text(
                "Locale code,Language name\n"
                + "".join(f"{code},Language {code}\n" for code in codes),
                encoding="utf-8",
            )
            with (
                patch.object(coverage, "changed_arb_paths", return_value=[coverage.arb_path("en")]),
                patch.object(coverage, "load_arb_at", return_value=None),
            ):
                changed, errors = coverage.check_changed_copy(root, "base", "head")

        self.assertEqual(changed, set())
        self.assertEqual(len(errors), 2)
        self.assertIn("English source is missing", errors[1])

    def test_missing_locale_file_is_reported_for_changed_copy(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            path = root / coverage.arb_path("en")
            path.parent.mkdir(parents=True)
            path.write_text(json.dumps({"@@locale": "en", "newLabel": "New label"}), encoding="utf-8")

            errors = coverage.missing_copies(root, ["en", "fr"], {"newLabel"})

        self.assertEqual(len(errors), 1)
        self.assertIn("fr: missing lib/l10n/arb/app_fr.arb", errors[0])

    def test_empty_copy_is_reported(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for code, value in (("en", "New label"), ("fr", " ")):
                path = root / coverage.arb_path(code)
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(
                    json.dumps({"@@locale": code, "newLabel": value}),
                    encoding="utf-8",
                )

            errors = coverage.missing_copies(root, ["en", "fr"], {"newLabel"})

        self.assertEqual(len(errors), 1)
        self.assertIn("fr: 1 changed keys missing or empty: newLabel", errors[0])

    def test_changed_paths_use_the_supplied_base_and_head(self) -> None:
        completed = subprocess.CompletedProcess(
            args=["git", "diff"],
            returncode=0,
            stdout="lib/l10n/arb/app_en.arb\nlib/l10n/arb/app_fr.arb\nsite/src/i18n/ui/fr.json\n",
            stderr="",
        )
        with patch.object(coverage.subprocess, "run", return_value=completed) as run:
            paths = coverage.changed_arb_paths(ROOT, "base-sha", "head-sha")

        self.assertEqual(
            paths,
            [Path("lib/l10n/arb/app_en.arb"), Path("lib/l10n/arb/app_fr.arb")],
        )
        self.assertEqual(run.call_args.args[0][4], "base-sha...head-sha")


EXEMPTIONS_PATH = "docs/app-translation-coverage-exemptions.json"


class PartialCoverageExemptionTests(unittest.TestCase):
    """Exempt keys need the shipped locales only, not all 185 registry codes."""

    def build_root(
        self,
        temporary: str,
        shipped: dict[str, dict[str, str]],
        exemptions: dict | None,
        registry_extra: int = 3,
    ) -> Path:
        root = Path(temporary)
        (root / "docs").mkdir()
        codes = ["en", *[f"l{i:03}" for i in range(1, 185)]]
        (root / "docs/languages.csv").write_text(
            "Locale code,Language name\n"
            + "".join(f"{code},Language {code}\n" for code in codes),
            encoding="utf-8",
        )
        for code, messages in shipped.items():
            path = root / coverage.arb_path(code)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(
                json.dumps({"@@locale": code.replace("-", "_"), **messages}),
                encoding="utf-8",
            )
        if exemptions is not None:
            (root / EXEMPTIONS_PATH).write_text(json.dumps(exemptions), encoding="utf-8")
        return root

    def run_check(self, root: Path, changed_codes: list[str]) -> tuple[set[str], list[str]]:
        paths = [coverage.arb_path(code) for code in changed_codes]

        def load(_root: Path, revision: str, path: Path):
            if revision == "base":
                return None
            file = root / path
            return json.loads(file.read_text(encoding="utf-8")) if file.is_file() else None

        with patch.object(coverage, "changed_arb_paths", return_value=paths), patch.object(
            coverage, "load_arb_at", side_effect=load
        ):
            return coverage.check_changed_copy(root, "base", "head")

    EXEMPT = {
        "partial_coverage_keys": {"statsTitle": "Shipped locales only; the other registry codes have no app file."},
        "fallback_only_locales": [],
    }

    def test_exempt_key_needs_only_the_shipped_locales(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = self.build_root(
                temporary,
                {"en": {"statsTitle": "Stats"}, "l001": {"statsTitle": "Stats 1"}},
                self.EXEMPT,
            )
            _, errors = self.run_check(root, ["en", "l001"])
        self.assertEqual(errors, [])

    def test_key_without_an_exemption_still_needs_all_185(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = self.build_root(
                temporary,
                {"en": {"otherKey": "Other"}, "l001": {"otherKey": "Other 1"}},
                self.EXEMPT,
            )
            _, errors = self.run_check(root, ["en", "l001"])
        self.assertTrue(any("l002: missing" in error for error in errors))

    def test_exempt_key_missing_from_a_shipped_locale_is_reported(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = self.build_root(
                temporary,
                {
                    "en": {"statsTitle": "Stats"},
                    "l001": {"statsTitle": "Stats 1"},
                    "l002": {"somethingElse": "Else"},
                },
                self.EXEMPT,
            )
            _, errors = self.run_check(root, ["en", "l001"])
        self.assertEqual(len(errors), 1)
        self.assertIn("l002: 1 changed keys missing or empty: statsTitle", errors[0])

    def test_fallback_only_locale_is_not_required_to_have_the_key(self) -> None:
        exemptions = {**self.EXEMPT, "fallback_only_locales": ["l002"]}
        with tempfile.TemporaryDirectory() as temporary:
            root = self.build_root(
                temporary,
                {
                    "en": {"statsTitle": "Stats"},
                    "l001": {"statsTitle": "Stats 1"},
                    "l002": {"somethingElse": "Else"},
                },
                exemptions,
            )
            _, errors = self.run_check(root, ["en", "l001"])
        self.assertEqual(errors, [])

    def test_shipped_locale_outside_the_registry_is_allowed_for_exempt_keys_only(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = self.build_root(
                temporary,
                {"en": {"statsTitle": "Stats", "plain": "Plain"}, "xx": {"statsTitle": "Stats xx"}},
                self.EXEMPT,
            )
            _, errors = self.run_check(root, ["en", "xx"])
            self.assertFalse(any("not in docs/languages.csv" in error for error in errors))

            (root / coverage.arb_path("xx")).write_text(
                json.dumps({"@@locale": "xx", "statsTitle": "Stats xx", "plain": "Plain xx"}),
                encoding="utf-8",
            )
            _, errors = self.run_check(root, ["en", "xx"])
        self.assertTrue(any("xx.arb: app locale is not in docs/languages.csv" in error for error in errors))

    def test_exemption_file_must_give_a_reason_for_every_key(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = self.build_root(
                temporary,
                {"en": {"statsTitle": "Stats"}},
                {"partial_coverage_keys": {"statsTitle": " "}, "fallback_only_locales": []},
            )
            with self.assertRaises(ValueError):
                self.run_check(root, ["en"])

    def test_missing_exemption_file_means_no_exemptions(self) -> None:
        with tempfile.TemporaryDirectory() as temporary:
            root = self.build_root(temporary, {"en": {"statsTitle": "Stats"}}, None)
            _, errors = self.run_check(root, ["en"])
        self.assertTrue(any("l001: missing" in error for error in errors))


if __name__ == "__main__":
    unittest.main()
