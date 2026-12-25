"""Tests for tool/gen_moments_icons.py (GM-icons generator)."""
import re
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tool"))

from gen_moments_icons import (  # noqa: E402
    ICON_ORDER,
    SUPPORTED_CMDS,
    _emit,
    _fmt_num,
    _parse_path,
    _parse_svg,
    generate,
)


class TestIconOrder(unittest.TestCase):
    def test_has_41_entries(self):
        self.assertEqual(len(ICON_ORDER), 41)

    def test_no_duplicate_svg_names(self):
        svg_names = [svg for svg, _ in ICON_ORDER]
        self.assertEqual(len(svg_names), len(set(svg_names)))

    def test_no_duplicate_dart_names(self):
        dart_names = [d for _, d in ICON_ORDER]
        self.assertEqual(len(dart_names), len(set(dart_names)))

    def test_all_expected_svg_files_exist(self):
        svg_dir = ROOT / "assets" / "icons" / "moments"
        for svg_name, _ in ICON_ORDER:
            svg_path = svg_dir / f"{svg_name}.svg"
            self.assertTrue(svg_path.exists(), f"Missing SVG: {svg_path}")


class TestParsePath(unittest.TestCase):
    def test_moveto(self):
        segs = _parse_path("M 3 4")
        self.assertEqual(len(segs), 1)
        self.assertEqual(segs[0]["cmd"], "M")
        self.assertEqual(segs[0]["args"], [3.0, 4.0])

    def test_lineto_after_moveto(self):
        segs = _parse_path("M 0 0 L 10 20")
        cmds = [s["cmd"] for s in segs]
        self.assertEqual(cmds, ["M", "L"])

    def test_implicit_lineto_after_moveto(self):
        # SVG: extra coords after M are implicit L
        segs = _parse_path("M 0 0 5 5")
        cmds = [s["cmd"] for s in segs]
        self.assertIn("L", cmds)

    def test_arc(self):
        segs = _parse_path("M 0 0 A 5 5 0 0 1 10 0")
        arc = next(s for s in segs if s["cmd"] == "A")
        self.assertEqual(arc["args"][0], 5.0)  # rx
        self.assertEqual(arc["args"][1], 5.0)  # ry

    def test_close(self):
        segs = _parse_path("M 0 0 L 1 1 Z")
        self.assertEqual(segs[-1]["cmd"], "Z")

    def test_unsupported_command_raises(self):
        with self.assertRaises(ValueError) as ctx:
            _parse_path("M 0 0 Q 1 1 2 2")
        self.assertIn("Q", str(ctx.exception))

    def test_relative_command_raises(self):
        with self.assertRaises(ValueError):
            _parse_path("M 0 0 c 1 1 2 2 3 3")

    def test_horizontal_and_vertical_become_lines(self):
        segs = _parse_path("M3 4H10V20")
        self.assertEqual(
            [(s["cmd"], s["args"]) for s in segs],
            [("M", [3.0, 4.0]), ("L", [10.0, 4.0]), ("L", [10.0, 20.0])],
        )

    def test_cubic_curve(self):
        segs = _parse_path("M0 0C1 2 3 4 5 6V9")
        self.assertEqual(segs[1]["cmd"], "C")
        self.assertEqual(segs[1]["args"], [1.0, 2.0, 3.0, 4.0, 5.0, 6.0])
        self.assertEqual(segs[2]["args"], [5.0, 9.0])

    def test_full_path_with_arc(self):
        d = "M 12 2 A 10 10 0 1 0 12 22 A 10 10 0 1 0 12 2 Z"
        segs = _parse_path(d)
        cmds = [s["cmd"] for s in segs]
        self.assertEqual(cmds.count("A"), 2)
        self.assertEqual(cmds[-1], "Z")


class TestParseSvg(unittest.TestCase):
    def _svg(self, path_attrs: str) -> str:
        return textwrap.dedent(f"""\
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <path {path_attrs}/>
            </svg>
        """)

    def test_currentcolor_fill(self):
        svg = self._svg('d="M 0 0 L 10 10 Z" fill="currentColor"')
        paths = _parse_svg(svg)
        self.assertEqual(len(paths), 1)
        self.assertFalse(paths[0]["stroke"])
        self.assertFalse(paths[0]["accent"])

    def test_stroke_path(self):
        svg = self._svg('d="M 0 0 L 10 10 Z" fill="none" stroke="currentColor"')
        paths = _parse_svg(svg)
        self.assertTrue(paths[0]["stroke"])

    def test_accent_path(self):
        svg = self._svg(
            'd="M 0 0 L 10 10 Z" fill="var(--icon-accent, currentColor)"'
        )
        paths = _parse_svg(svg)
        self.assertTrue(paths[0]["accent"])

    def test_multiple_paths(self):
        svg = textwrap.dedent("""\
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <path d="M 0 0 L 10 10 Z" fill="currentColor"/>
              <path d="M 5 5 L 15 15 Z" fill="none" stroke="currentColor"/>
            </svg>
        """)
        paths = _parse_svg(svg)
        self.assertEqual(len(paths), 2)

    def test_unsupported_command_propagates(self):
        svg = self._svg('d="M 0 0 Q 5 5 10 0 Z" fill="currentColor"')
        with self.assertRaises(ValueError):
            _parse_svg(svg)


class TestFmtNum(unittest.TestCase):
    def test_integer_whole(self):
        self.assertEqual(_fmt_num(10.0), "10")

    def test_float_with_decimal(self):
        result = _fmt_num(10.5)
        self.assertIn("10.5", result)

    def test_negative(self):
        self.assertEqual(_fmt_num(-3.0), "-3")


class TestEmit(unittest.TestCase):
    def _minimal_icon_data(self) -> list:
        return [
            (
                "home",
                [
                    {
                        "stroke": False,
                        "accent": False,
                        "segs": [
                            {"cmd": "M", "args": [0.0, 0.0]},
                            {"cmd": "L", "args": [10.0, 10.0]},
                            {"cmd": "Z", "args": []},
                        ],
                    }
                ],
            )
        ]

    def test_contains_part_of(self):
        src = _emit(self._minimal_icon_data())
        self.assertIn("part of 'moments_icon.dart';", src)

    def test_contains_generated_header(self):
        src = _emit(self._minimal_icon_data())
        self.assertIn("Generated by tool/gen_moments_icons.py", src)

    def test_contains_icon_enum_key(self):
        src = _emit(self._minimal_icon_data())
        self.assertIn("GmMIcon.home:", src)

    def test_contains_path_struct(self):
        src = _emit(self._minimal_icon_data())
        self.assertIn("_GmPath(", src)
        self.assertIn("_GmSeg.moveTo(", src)
        self.assertIn("_GmSeg.lineTo(", src)
        self.assertIn("_GmSeg.close()", src)


class TestGenerateMatchesCheckedIn(unittest.TestCase):
    """The checked-in .g.dart must match a fresh generator run."""

    def test_generated_file_is_up_to_date(self):
        generated = generate(ROOT)
        checked_in = (
            ROOT / "lib" / "shared" / "moments" / "moments_icons.g.dart"
        ).read_text(encoding="utf-8")
        # The checked-in file is passed through `dart format`; compare the
        # code itself, ignoring layout whitespace and trailing commas.
        def code(text):
            return re.sub(r"[\s,]", "", text)

        if code(generated) != code(checked_in):
            # Show a short diff for debugging
            gen_lines = generated.splitlines()
            ci_lines = checked_in.splitlines()
            diff_lines = []
            for i, (g, c) in enumerate(zip(gen_lines, ci_lines)):
                if g != c:
                    diff_lines.append(f"Line {i+1}:\n  generated: {g!r}\n  on disk:   {c!r}")
                if len(diff_lines) >= 5:
                    break
            self.fail(
                "moments_icons.g.dart is stale – run:\n"
                "  python3 tool/gen_moments_icons.py && dart format lib/shared/moments\n\n"
                "First differences:\n" + "\n".join(diff_lines)
            )

    def test_no_svg_uses_unsupported_command(self):
        """All 27 SVGs parse without ValueError (no C, Q, S, etc.)."""
        generate(ROOT)  # raises ValueError on unsupported command


if __name__ == "__main__":
    unittest.main()
