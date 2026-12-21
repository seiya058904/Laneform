"""Generate Laneform original brand assets: logo SVG, README cover SVG, PNG icons, Windows ICO, and OG preview."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(r"D:\xia zai\AI project\Test\Driving")
BRAND = ROOT / "assets" / "brand"
WBRAND = ROOT / "world" / "brand"
DOCS = ROOT / "docs" / "images"
WEB = ROOT / "web"
for d in (BRAND, WBRAND, DOCS, WEB):
    d.mkdir(parents=True, exist_ok=True)

# 1. Crisp geometric brand logo SVG (minimalist lane arcs + jade divider)
LOGO_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" fill="none">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="256" y2="256" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#13202A"/>
      <stop offset="100%" stop-color="#0B1319"/>
    </linearGradient>
    <linearGradient id="lane" x1="64" y1="216" x2="196" y2="44" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#2DD4A0"/>
      <stop offset="100%" stop-color="#69EBC2"/>
    </linearGradient>
  </defs>
  <rect width="256" height="256" rx="56" fill="url(#bg)"/>
  <rect x="4" y="4" width="248" height="248" rx="52" stroke="#FFFFFF" stroke-opacity="0.10" stroke-width="2"/>
  <!-- Outer perspective road rails -->
  <path d="M58 212 L106 54" stroke="#E8EFF3" stroke-opacity="0.30" stroke-width="11" stroke-linecap="round"/>
  <path d="M198 212 L150 54" stroke="#E8EFF3" stroke-opacity="0.30" stroke-width="11" stroke-linecap="round"/>
  <!-- Signature flowing jade lane line forming a stylized 'L' path -->
  <path d="M96 206 C100 156, 126 118, 174 82" stroke="url(#lane)" stroke-width="16" stroke-linecap="round"/>
  <!-- Forward chevron beacon -->
  <circle cx="179" cy="77" r="10" fill="#2DD4A0"/>
  <path d="M128 206 L128 178" stroke="#FFFFFF" stroke-opacity="0.58" stroke-width="7" stroke-linecap="round"/>
  <path d="M128 152 L128 130" stroke="#FFFFFF" stroke-opacity="0.38" stroke-width="6" stroke-linecap="round"/>
</svg>
"""
(BRAND / "logo.svg").write_text(LOGO_SVG, encoding="utf-8")
(WEB / "favicon.svg").write_text(LOGO_SVG, encoding="utf-8")

# 2. Editorial wide README cover SVG (inspired by seiya058904 Folio-Atelier / Diskly style)
COVER_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 420" fill="none">
  <defs>
    <linearGradient id="sky" x1="0" y1="0" x2="1280" y2="420" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#0C141A"/>
      <stop offset="52%" stop-color="#111E27"/>
      <stop offset="100%" stop-color="#0B1318"/>
    </linearGradient>
    <radialGradient id="glow" cx="76%" cy="54%" r="48%">
      <stop offset="0%" stop-color="#2DD4A0" stop-opacity="0.22"/>
      <stop offset="60%" stop-color="#2DD4A0" stop-opacity="0.05"/>
      <stop offset="100%" stop-color="#2DD4A0" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="stripe" x1="650" y1="410" x2="1080" y2="80" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#2DD4A0" stop-opacity="0.95"/>
      <stop offset="70%" stop-color="#5BE7B9" stop-opacity="0.72"/>
      <stop offset="100%" stop-color="#2DD4A0" stop-opacity="0.08"/>
    </linearGradient>
    <linearGradient id="rail" x1="0" y1="420" x2="0" y2="120" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#E8F0F4" stop-opacity="0.34"/>
      <stop offset="100%" stop-color="#E8F0F4" stop-opacity="0.04"/>
    </linearGradient>
  </defs>
  <rect width="1280" height="420" rx="22" fill="url(#sky)"/>
  <rect width="1280" height="420" rx="22" fill="url(#glow)"/>
  <rect x="1" y="1" width="1278" height="418" rx="21" stroke="#FFFFFF" stroke-opacity="0.10" stroke-width="2"/>

  <!-- Subtle architectural horizon grid -->
  <g stroke="#FFFFFF" stroke-opacity="0.04" stroke-width="1">
    <line x1="0" y1="150" x2="1280" y2="150"/>
    <line x1="0" y1="220" x2="1280" y2="220"/>
    <line x1="0" y1="300" x2="1280" y2="300"/>
    <line x1="0" y1="380" x2="1280" y2="380"/>
  </g>

  <!-- Perspective 3D road abstraction on right half -->
  <path d="M560 420 L925 150 L962 150 L1210 420" fill="#182731" fill-opacity="0.55"/>
  <path d="M560 420 L925 150" stroke="url(#rail)" stroke-width="3.5"/>
  <path d="M1210 420 L962 150" stroke="url(#rail)" stroke-width="3.5"/>
  <path d="M722 420 L937 150" stroke="#FFFFFF" stroke-opacity="0.14" stroke-width="2" stroke-dasharray="18 22"/>
  <path d="M1046 420 L950 150" stroke="#FFFFFF" stroke-opacity="0.14" stroke-width="2" stroke-dasharray="18 22"/>
  <!-- Signature flowing guidance arc -->
  <path d="M880 420 C888 338, 912 252, 944 166" stroke="url(#stripe)" stroke-width="9" stroke-linecap="round"/>
  <!-- Subtle waypoint markers -->
  <circle cx="944" cy="166" r="7" fill="#2DD4A0"/>
  <circle cx="944" cy="166" r="18" stroke="#2DD4A0" stroke-opacity="0.35" stroke-width="2"/>
  <circle cx="905" cy="285" r="4" fill="#F5A623" fill-opacity="0.88"/>
  <!-- Distance ticks -->
  <g stroke="#2DD4A0" stroke-opacity="0.28" stroke-width="2">
    <line x1="860" y1="380" x2="904" y2="380"/>
    <line x1="882" y1="340" x2="922" y2="340"/>
    <line x1="900" y1="300" x2="934" y2="300"/>
    <line x1="916" y1="260" x2="942" y2="260"/>
  </g>

  <!-- Brand lockup (left) -->
  <rect x="74" y="96" width="52" height="52" rx="14" fill="#13222C" stroke="#2DD4A0" stroke-opacity="0.55" stroke-width="1.5"/>
  <path d="M87 137 L96 108" stroke="#E8EFF3" stroke-opacity="0.35" stroke-width="3" stroke-linecap="round"/>
  <path d="M113 137 L104 108" stroke="#E8EFF3" stroke-opacity="0.35" stroke-width="3" stroke-linecap="round"/>
  <path d="M93 136 C96 125, 102 118, 111 111" stroke="#2DD4A0" stroke-width="4" stroke-linecap="round"/>
  <circle cx="111" cy="111" r="2.8" fill="#2DD4A0"/>

  <text x="142" y="128" fill="#2DD4A0" font-family="Segoe UI, Microsoft YaHei UI, sans-serif" font-size="14" font-weight="700" letter-spacing="3.2">SUBJECT 3 DRIVING SIMULATOR</text>
  <text x="74" y="218" fill="#F2F6F9" font-family="Segoe UI, Microsoft YaHei UI, sans-serif" font-size="76" font-weight="700" letter-spacing="-1.5">Laneform</text>
  <text x="76" y="264" fill="#B6C6D2" font-family="Segoe UI, Microsoft YaHei UI, sans-serif" font-size="22" font-weight="500">Real-route driving practice &amp; exam simulation.</text>
  <text x="76" y="298" fill="#7D93A4" font-family="Microsoft YaHei UI, Segoe UI, sans-serif" font-size="16">金星西路 · 北京大兴总校  ·  2.6 km  ·  17 Exam Rules  ·  Windows / Web / Mobile</text>

  <!-- Minimal bottom capability strip -->
  <g transform="translate(76, 336)">
    <rect x="0" y="0" width="128" height="30" rx="15" fill="#2DD4A0" fill-opacity="0.14" stroke="#2DD4A0" stroke-opacity="0.45" stroke-width="1"/>
    <text x="64" y="20" text-anchor="middle" fill="#63E8BE" font-family="Segoe UI, sans-serif" font-size="12" font-weight="600">Godot 4.7 + Jolt</text>
    <rect x="140" y="0" width="112" height="30" rx="15" fill="#FFFFFF" fill-opacity="0.06" stroke="#FFFFFF" stroke-opacity="0.16" stroke-width="1"/>
    <text x="196" y="20" text-anchor="middle" fill="#D4DFE7" font-family="Segoe UI, sans-serif" font-size="12" font-weight="600">9 Segments</text>
    <rect x="264" y="0" width="118" height="30" rx="15" fill="#FFFFFF" fill-opacity="0.06" stroke="#FFFFFF" stroke-opacity="0.16" stroke-width="1"/>
    <text x="323" y="20" text-anchor="middle" fill="#D4DFE7" font-family="Segoe UI, sans-serif" font-size="12" font-weight="600">Touch &amp; Keys</text>
  </g>
</svg>
"""
(DOCS / "readme-cover.svg").write_text(COVER_SVG, encoding="utf-8")

# 3. Rasterize crisp square icon PNG (512px) + Windows ICO (multi-size) using Pillow Supersampling
def render_icon(sz=512):
    scale = 4
    S = sz * scale
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = int(S * 0.22)
    # Deep slate rounded square
    d.rounded_rectangle([0, 0, S - 1, S - 1], radius=r, fill=(14, 24, 32, 255))
    d.rounded_rectangle([8, 8, S - 9, S - 9], radius=r - 6, outline=(255, 255, 255, 32), width=6)
    # Road outer rails
    d.line([(int(S*0.23), int(S*0.83)), (int(S*0.41), int(S*0.21))], fill=(232, 239, 243, 86), width=int(S*0.044))
    d.line([(int(S*0.77), int(S*0.83)), (int(S*0.59), int(S*0.21))], fill=(232, 239, 243, 86), width=int(S*0.044))
    # Subtle lane dashes
    d.line([(int(S*0.50), int(S*0.80)), (int(S*0.50), int(S*0.69))], fill=(255, 255, 255, 145), width=int(S*0.026))
    d.line([(int(S*0.50), int(S*0.59)), (int(S*0.50), int(S*0.50))], fill=(255, 255, 255, 96), width=int(S*0.022))
    # Signature emerald curve
    pts = []
    for i in range(40):
        t = i / 39.0
        x = (1-t)**3 * 0.375 + 3*(1-t)**2*t * 0.39 + 3*(1-t)*t**2 * 0.49 + t**3 * 0.68
        y = (1-t)**3 * 0.805 + 3*(1-t)**2*t * 0.61 + 3*(1-t)*t**2 * 0.46 + t**3 * 0.32
        pts.append((x * S, y * S))
    d.line(pts, fill=(45, 212, 160, 255), width=int(S*0.064), joint="curve")
    bx, by = int(S * 0.70), int(S * 0.30)
    br = int(S * 0.042)
    d.ellipse([bx - br, by - br, bx + br, by + br], fill=(95, 235, 190, 255))
    return im.resize((sz, sz), Image.LANCZOS)

icon512 = render_icon(512)
icon512.save(BRAND / "icon.png")
icon512.resize((256, 256), Image.LANCZOS).save(WBRAND / "icon.png")
icon512.resize((192, 192), Image.LANCZOS).save(WEB / "icon-192.png")
icon512.resize((512, 512), Image.LANCZOS).save(WEB / "icon-512.png")
icon512.save(BRAND / "icon.ico", format="ICO", sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])

# 4. OG Share Preview (1200x630) composited on our best real screenshot
hero_path = ROOT / "artifacts" / "v4_gallery" / "v4_practice_1080.jpg"
if not hero_path.exists():
    hero_path = ROOT / "artifacts" / "v4_gallery" / "v4_menu_1600.jpg"
hero = Image.open(hero_path).convert("RGBA")
tw, th = 1200, 630
hw, hh = hero.size
scale = max(tw / hw, th / hh)
hero = hero.resize((int(hw * scale), int(hh * scale)), Image.LANCZOS)
ox = (hero.width - tw) // 2
oy = (hero.height - th) // 2
hero = hero.crop((ox, oy, ox + tw, oy + th))
# Left dark editorial vignette
ov = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
od = ImageDraw.Draw(ov)
for x in range(tw):
    a = int(228 * max(0.0, 1.0 - (x / 760.0) ** 1.35))
    od.line([(x, 0), (x, th)], fill=(9, 16, 22, a))
for y in range(th - 180, th):
    a = int(120 * ((y - (th - 180)) / 180.0))
    od.line([(0, y), (tw, y)], fill=(9, 16, 22, a))
comp = Image.alpha_composite(hero, ov)
logo_sm = icon512.resize((72, 72), Image.LANCZOS)
comp.paste(logo_sm, (68, 178), logo_sm)
draw = ImageDraw.Draw(comp)
def load_font(paths, sz):
    for p in paths:
        if Path(p).exists():
            return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
f_tag = load_font([r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\msyhbd.ttc"], 16)
f_title = load_font([r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\msyhbd.ttc"], 76)
f_sub = load_font([r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\segoeui.ttf"], 24)
f_meta = load_font([r"C:\Windows\Fonts\msyh.ttc", r"C:\Windows\Fonts\segoeui.ttf"], 18)
draw.text((156, 206), "SUBJECT 3 DRIVING SIMULATOR", fill=(45, 212, 160, 255), font=f_tag)
draw.text((68, 272), "Laneform", fill=(244, 247, 250, 255), font=f_title)
draw.text((70, 366), "金星西路 · 大兴总校 真实路线驾驶训练", fill=(208, 220, 230, 255), font=f_sub)
draw.text((70, 408), "Windows / Web / Mobile  ·  9 分段练习  ·  17 项判定规则", fill=(140, 160, 176, 255), font=f_meta)
comp.convert("RGB").save(WEB / "og-preview.jpg", quality=90)
print("BRAND_ASSETS_DONE")
