#!/usr/bin/env python3
"""Generate lib/shared/moments/moments_icons.g.dart from assets/icons/moments/*.svg.

Run from the repository root:
    python3 tool/gen_moments_icons.py

The output is a Dart `part of` file for moments_icon.dart.
Each SVG must use only absolute M, L, H, V, C, A and Z path commands.
"""
import re
import sys
from pathlib import Path

# ── SVG icon → Dart enum name mapping ────────────────────────────────────────
# Ordered to match `enum GmMIcon` in moments_icon.dart.
ICON_ORDER = [
    # Play
    ("carer",        "carer"),
    ("pause",        "pause"),
    ("check",        "check"),
    ("chat",         "chat"),
    ("sound-on",     "soundOn"),
    ("sound-off",    "soundOff"),
    ("home",         "home"),
    ("restart",      "restart"),
    ("refresh",      "refresh"),
    ("eye",          "eye"),
    # Move
    ("arrow-left",   "arrowLeft"),
    ("arrow-right",  "arrowRight"),
    ("chevron-left", "chevronLeft"),
    ("chevron-right","chevronRight"),
    ("close",        "close"),
    ("plus",         "plus"),
    # Carers
    ("sliders",      "sliders"),
    ("photo",        "photo"),
    ("bell",         "bell"),
    ("clock",        "clock"),
    ("text-size",    "textSize"),
    ("globe",        "globe"),
    ("lock",         "lock"),
    ("help",         "help"),
    ("share",        "share"),
    ("trash",        "trash"),
    ("pencil",       "pencil"),
    ("library",      "library"),
    ("calendar",     "calendar"),
    ("idea",         "idea"),
    ("leaf",         "leaf"),
    ("heart",        "heart"),
    ("heart-filled", "heartFilled"),
    ("eye-off",      "eyeOff"),
    ("search",       "search"),
    ("alert",        "alert"),
    ("done",         "done"),
    ("expand",       "expand"),
    # Buttons
    ("play",         "play"),
    ("themes",       "themes"),
    ("pictures",     "pictures"),
]

SUPPORTED_CMDS = frozenset("MLHVCAZ")


# ── SVG parser ────────────────────────────────────────────────────────────────

def _tokenise(d: str) -> list[str]:
    """Split an SVG path `d` attribute into command letters and number strings."""
    # Match every command letter so unsupported ones are reported, not dropped.
    return re.findall(r'[A-DF-Za-df-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?', d)


def _end(segments: list[dict]) -> tuple[float, float]:
    """The point the last segment ends on; H and V need it."""
    if not segments or segments[-1]["cmd"] == "Z":
        raise ValueError("H or V must follow a drawn segment")
    return tuple(segments[-1]["args"][-2:])


def _parse_path(d: str) -> list[dict]:
    """Parse SVG path data into a list of segment dicts.

    Supported commands, absolute only: M (moveto), L, H and V (lineto),
    C (cubic curve), A (arc), Z (close). H and V become L.
    Returns list of dicts with keys: cmd (str), args (list of float).
    Raises ValueError for unsupported commands.
    """
    tokens = _tokenise(d)
    segments: list[dict] = []
    i = 0
    current_cmd = None
    while i < len(tokens):
        t = tokens[i]
        if t.isalpha():
            cmd = "Z" if t == "z" else t
            if cmd not in SUPPORTED_CMDS:
                raise ValueError(f"Unsupported SVG command: {t!r}")
            current_cmd = cmd
            i += 1
        else:
            cmd = current_cmd
            if cmd is None:
                raise ValueError(f"Path data starts without a command: {d!r}")

        if cmd == "M":
            args = [float(tokens[i]), float(tokens[i + 1])]
            i += 2
            segments.append({"cmd": "M", "args": args})
            # Implicit L after M
            current_cmd = "L"
        elif cmd == "L":
            args = [float(tokens[i]), float(tokens[i + 1])]
            i += 2
            segments.append({"cmd": "L", "args": args})
        elif cmd in "HV":
            value = float(tokens[i])
            i += 1
            x, y = _end(segments)
            args = [value, y] if cmd == "H" else [x, value]
            segments.append({"cmd": "L", "args": args})
        elif cmd == "C":
            args = [float(token) for token in tokens[i:i + 6]]
            i += 6
            segments.append({"cmd": "C", "args": args})
        elif cmd == "A":
            # rx ry x-rotation large-arc-flag sweep-flag x y
            args = [
                float(tokens[i]),     # rx
                float(tokens[i + 1]), # ry
                float(tokens[i + 2]), # x-rotation (degrees)
                float(tokens[i + 3]), # large-arc-flag (0 or 1)
                float(tokens[i + 4]), # sweep-flag (0 or 1)
                float(tokens[i + 5]), # x
                float(tokens[i + 6]), # y
            ]
            i += 7
            segments.append({"cmd": "A", "args": args})
        elif cmd == "Z":
            segments.append({"cmd": "Z", "args": []})
    return segments


def _parse_svg(svg_text: str) -> list[dict]:
    """Return a list of path records from an SVG string.

    Each record has:
      stroke: bool  – True when drawn as a stroke, False as a fill
      accent: bool  – True when the path uses --icon-accent
      segs: list of segment dicts
    """
    paths = []
    for m in re.finditer(r'<path\b([^>]*/?>)', svg_text):
        attrs_str = m.group(1)

        # Extract d attribute
        dm = re.search(r'\bd="([^"]+)"', attrs_str)
        if not dm:
            raise ValueError(f"<path> missing d attribute: {attrs_str}")
        d = dm.group(1)
        segs = _parse_path(d)

        # Determine stroke vs fill
        fill_attr = re.search(r'\bfill="([^"]+)"', attrs_str)
        stroke_attr = re.search(r'\bstroke="([^"]+)"', attrs_str)
        is_stroke = fill_attr is not None and fill_attr.group(1) == "none"

        # Determine accent usage
        color_attrs = attrs_str
        is_accent = "--icon-accent" in color_attrs

        paths.append({"stroke": is_stroke, "accent": is_accent, "segs": segs})
    return paths


# ── Dart emitter ─────────────────────────────────────────────────────────────

def _fmt_bool(b: bool) -> str:
    return "true" if b else "false"


def _fmt_num(n: float) -> str:
    """Format a float: drop trailing .0 when it is a whole number."""
    if n == int(n) and abs(n) < 1e9:
        return str(int(n))
    return repr(n)


def _fmt_seg(seg: dict) -> str:
    cmd = seg["cmd"]
    a = seg["args"]
    if cmd == "M":
        return f"_GmSeg.moveTo({_fmt_num(a[0])}, {_fmt_num(a[1])})"
    if cmd == "L":
        return f"_GmSeg.lineTo({_fmt_num(a[0])}, {_fmt_num(a[1])})"
    if cmd == "C":
        return f"_GmSeg.cubicTo({', '.join(_fmt_num(n) for n in a)})"
    if cmd == "A":
        return (
            f"_GmSeg.arc({_fmt_num(a[0])}, {_fmt_num(a[1])}, "
            f"{_fmt_num(a[2])}, la: {_fmt_bool(a[3] != 0)}, "
            f"cw: {_fmt_bool(a[4] != 0)}, "
            f"x: {_fmt_num(a[5])}, y: {_fmt_num(a[6])})"
        )
    if cmd == "Z":
        return "_GmSeg.close()"
    raise ValueError(f"Unknown cmd: {cmd}")


def _emit(icon_data: list[tuple[str, list[dict]]]) -> str:
    """Produce the full Dart source for moments_icons.g.dart."""
    lines = [
        "// Generated by tool/gen_moments_icons.py – do not edit.",
        "// Regenerate from the repo root: `python3 tool/gen_moments_icons.py && dart format lib/shared/moments`.",
        "// ignore_for_file: lines_longer_than_80_chars",
        "",
        "part of 'moments_icon.dart';",
        "",
        "// ignore: library_private_types_in_public_api",
        "const Map<GmMIcon, List<_GmPath>> _kIconPaths = {",
    ]
    for dart_name, paths in icon_data:
        lines.append(f"  GmMIcon.{dart_name}: [")
        for path in paths:
            segs_str = ", ".join(_fmt_seg(s) for s in path["segs"])
            lines.append(
                f"    _GmPath(stroke: {_fmt_bool(path['stroke'])}, "
                f"accent: {_fmt_bool(path['accent'])}, segs: [{segs_str}]),"
            )
        lines.append("  ],")
    lines.append("};")
    lines.append("")
    return "\n".join(lines)


# ── Main ──────────────────────────────────────────────────────────────────────

def generate(root: Path) -> str:
    """Parse all SVGs and return the generated Dart source."""
    svg_dir = root / "assets" / "icons" / "moments"
    icon_data = []
    for svg_name, dart_name in ICON_ORDER:
        svg_path = svg_dir / f"{svg_name}.svg"
        if not svg_path.exists():
            raise FileNotFoundError(f"SVG not found: {svg_path}")
        svg_text = svg_path.read_text(encoding="utf-8")
        paths = _parse_svg(svg_text)
        if not paths:
            raise ValueError(f"No <path> elements found in {svg_path.name}")
        icon_data.append((dart_name, paths))
    return _emit(icon_data)


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    dart_source = generate(root)
    out = root / "lib" / "shared" / "moments" / "moments_icons.g.dart"
    out.write_text(dart_source, encoding="utf-8")
    print(f"Written: {out.relative_to(root)}")


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:  # noqa: BLE001
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)
