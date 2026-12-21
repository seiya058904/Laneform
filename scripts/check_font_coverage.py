"""Verify 100% glyph coverage of world/brand/ui_zh.ttf against all CJK/UI characters in world/."""
import pathlib
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
WORLD = ROOT / "world"
FONT_PATH = WORLD / "brand" / "ui_zh.ttf"


def parse_ttf_cmap(data: bytes) -> set[int]:
    """Read Unicode codepoints covered by a TrueType font's cmap table (format 4 & 12)."""
    num_tables = struct.unpack_from(">H", data, 4)[0]
    cmap_off = None
    for i in range(num_tables):
        tag = data[12 + i * 16 : 16 + i * 16]
        if tag == b"cmap":
            cmap_off = struct.unpack_from(">I", data, 12 + i * 16 + 8)[0]
            break
    if cmap_off is None:
        raise RuntimeError("No cmap table found in TTF")
    subtables = struct.unpack_from(">H", data, cmap_off + 2)[0]
    cps: set[int] = set()
    for i in range(subtables):
        sub_off = cmap_off + struct.unpack_from(">I", data, cmap_off + 4 + i * 8 + 4)[0]
        fmt = struct.unpack_from(">H", data, sub_off)[0]
        if fmt == 4:
            seg_count = struct.unpack_from(">H", data, sub_off + 6)[0] // 2
            end_off = sub_off + 14
            start_off = end_off + seg_count * 2 + 2
            for s in range(seg_count):
                end_c = struct.unpack_from(">H", data, end_off + s * 2)[0]
                start_c = struct.unpack_from(">H", data, start_off + s * 2)[0]
                if start_c != 0xFFFF:
                    cps.update(range(start_c, end_c + 1))
        elif fmt == 12:
            n_groups = struct.unpack_from(">I", data, sub_off + 12)[0]
            for g in range(n_groups):
                start_c, end_c, _ = struct.unpack_from(">III", data, sub_off + 16 + g * 12)
                cps.update(range(start_c, end_c + 1))
    return cps


def main():
    assert FONT_PATH.is_file(), f"Missing font {FONT_PATH}"
    covered = parse_ttf_cmap(FONT_PATH.read_bytes())
    needed: set[str] = set()
    for p in WORLD.rglob("*"):
        if p.is_file() and p.suffix in (".gd", ".json", ".tscn") and ".godot" not in p.parts:
            txt = p.read_text(encoding="utf-8", errors="ignore")
            for ch in txt:
                cp = ord(ch)
                if 0x4E00 <= cp <= 0x9FFF or ch in "✓●○◀▶▲▼↻⚠×±≤≥°·—–…":
                    needed.add(ch)
    missing = sorted(ch for ch in needed if ord(ch) not in covered)
    print(f"FONT_COVERAGE: needed={len(needed)}, ttf_glyphs={len(covered)}, missing={len(missing)}")
    if missing:
        print("MISSING_CHARS:", "".join(missing))
        sys.exit(1)
    print("PASS font_glyph_coverage_100pct")


if __name__ == "__main__":
    main()
