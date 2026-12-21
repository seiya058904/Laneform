"""Fetch a compact SIL OFL 1.1 subsetted Noto Sans SC TTF containing all glyphs used in world/."""
import pathlib
import re
import urllib.parse
import urllib.request

ROOT = pathlib.Path(r"D:\xia zai\AI project\Test\Driving\world")
chars = set(
    "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz "
    "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"
    "·—–…✓✗●○◀▶▲▼↻⚠×±≤≥°「」【】（）《》、。，；：？！“”‘’"
)
for p in ROOT.rglob("*"):
    if p.is_file() and p.suffix in (".gd", ".json", ".tscn") and ".godot" not in p.parts:
        chars.update(p.read_text(encoding="utf-8", errors="ignore"))

# Include extra common digits/UI characters for safety
chars.update("一二三四五六七八九十零百千万亿秒分米公里时速挡左中右上下前后开关停启进出请按已未通过失败合不达标段练习模拟考试自由示范设置显示驾驶音频操作辅助")
text = "".join(sorted(c for c in chars if 32 <= ord(c) < 0xFFFE))
print("UNIQUE_CHARS:", len(text))

# Use Google Fonts CSS2 API with a minimal subset; legacy UA returns TTF compatible with Godot FontFile.
# Chunk if URL > 3500 chars? Usually 900 chars is ~2500 encoded; verify length first.
encoded = urllib.parse.quote(text, safe="")
print("ENCODED_LEN:", len(encoded))
url = f"https://fonts.googleapis.com/css2?family=Noto+Sans+SC:wght@500&text={encoded}"
req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (Windows NT 6.1) AppleWebKit/537.36"})
# Plain curl/urllib UA reliably returns genuine TrueType (.ttf) from Google Fonts CSS2 API!
req2 = urllib.request.Request(url, headers={"User-Agent": "curl/7.68.0"})
css = urllib.request.urlopen(req2, timeout=30).read().decode("utf-8")
m = re.search(r"url\((https://[^)]+)\)", css)
if not m:
    print("CSS:", css[:600])
    raise SystemExit(1)
font_url = m.group(1)
print("FONT_URL:", font_url[:100], "...")
data = urllib.request.urlopen(font_url, timeout=30).read()
magic = data[:4]
if magic not in (b"\x00\x01\x00\x00", b"OTTO", b"true"):
    # Fallback: try direct request with empty UA
    raise RuntimeError(f"Unexpected font magic {magic!r} (not TTF/OTF); css={css[:300]}")
out = ROOT / "brand" / "ui_zh.ttf"
out.write_bytes(data)
print(f"SAVED {out} ({len(data)/1024:.1f} KB, magic={magic!r})")
