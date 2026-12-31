<a id="top"></a>

<p align="center">
  <a href="https://seiya058904.github.io/Laneform/">
    <img src="docs/images/readme-cover.svg" width="100%" alt="Laneform — Real-route driving practice and exam simulator." />
  </a>
</p>

<h1 align="center">Laneform</h1>

<p align="center">
  <strong>Real-route Subject 3 driving practice &amp; exam simulation — in Windows, desktop browsers, and mobile landscape.</strong><br />
  金星西路 · 北京大兴东方时尚驾校总校 · 2.6 km real road geometry, 9 training segments, and 17 exam rules.
</p>

<p align="center">
  <a href="https://seiya058904.github.io/Laneform/"><img src="https://img.shields.io/badge/Play-Web%20%26%20Mobile-2DD4A0?style=flat-square" alt="Play online" /></a>
  <a href="https://github.com/seiya058904/Laneform/releases/latest"><img src="https://img.shields.io/github/v/release/seiya058904/Laneform?style=flat-square&amp;label=release&amp;color=3987E5" alt="Latest release" /></a>
  <img src="https://img.shields.io/badge/Godot-4.8%20%2B%20Jolt-576E99?style=flat-square" alt="Godot 4.8 and Jolt Physics" />
  <img src="https://img.shields.io/badge/Platform-Win%20%7C%20WebGL2%20%7C%20Touch-3269A3?style=flat-square" alt="Cross platform" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT%20(code)-7669A5?style=flat-square" alt="MIT license for code" /></a>
</p>

<p align="center">
  <a href="https://seiya058904.github.io/Laneform/"><strong>▶ Play Online</strong></a>
  &nbsp;·&nbsp; <a href="https://github.com/seiya058904/Laneform/releases/latest"><strong>↓ Download Windows</strong></a>
  &nbsp;·&nbsp; <a href="#preview">Screenshots</a>
  &nbsp;·&nbsp; <a href="#modes">Modes</a>
  &nbsp;·&nbsp; <a href="#controls">Controls</a>
  &nbsp;·&nbsp; <a href="#performance">Performance</a>
  &nbsp;·&nbsp; <a href="#development">Build</a>
</p>

<p align="center"><sub>简体中文界面 &nbsp;·&nbsp; No account &nbsp;·&nbsp; Offline-ready voice prompts &nbsp;·&nbsp; Single-threaded WebAssembly (no COOP/COEP) &nbsp;·&nbsp; Local settings persistence</sub></p>

---

<a id="preview"></a>

## 🚗 Built to Feel Like a Complete Driving Game (V5)

Start on the campus lot under crisp Beijing summer daylight, choose **驾驶练习** or **模拟考试**, and drive immediately without memorizing a sheet of hotkeys. V5 elevates visual artistry, driving feel, living road traffic, exam rigor, and full-platform speed — with photographic 3-sky lighting, weathered asphalt & urban skyline horizons, deep charcoal cockpit optics, red-light-obeying traffic, hardened anti-exploit rules, and faster 4K & WebGL 2.0 performance.

<p align="center">
  <a href="docs/images/driving-practice.jpg"><img src="docs/images/driving-practice.jpg" width="100%" alt="Laneform V5 practice driving on Jinxing West Rd with sunlit skyline, bus shelter, weathered asphalt, and route chevrons" /></a><br />
  <sub>V5 third-person practice view on Jinxing West Rd: sunny summer lighting, multi-scale asphalt wear, suburban bus shelter, railway truss bridge, world-space chevrons, and contextual HUD.</sub>
</p>

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/images/menu.jpg"><img src="docs/images/menu.jpg" width="100%" alt="Main menu over live 3D campus fleet" /></a><br />
      <strong>Clean Game Entry</strong><br />
      <sub>Live 3D driving school backdrop (mirrors off to keep GPU idle low), two core modes, Settings, and Quit.</sub>
    </td>
    <td width="50%" valign="top">
      <a href="docs/images/practice-hub.jpg"><img src="docs/images/practice-hub.jpg" width="100%" alt="Practice hub with 9 segments and live route map" /></a><br />
      <strong>9-Segment Practice Hub</strong><br />
      <sub>Real route map generated from <code>guide.bin</code>, segment goals, evidence tags, completion badges, and one-click segment demos.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/images/cockpit-bridge.jpg"><img src="docs/images/cockpit-bridge.jpg" width="100%" alt="First-person cockpit view inside railway underpass" /></a><br />
      <strong>First-Person Cockpit &amp; Mirrors</strong><br />
      <sub>Four staggered real-time mirror cameras (left, right, interior, blind-spot) with working gauges and tunnel reverb acoustics.</sub>
    </td>
    <td width="50%" valign="top">
      <a href="docs/images/exam-result.jpg"><img src="docs/images/exam-result.jpg" width="100%" alt="Exam result review with jump-to-segment buttons" /></a><br />
      <strong>Actionable Exam Review</strong><br />
      <sub>Shows pass/fail score, expected vs actual operations, transparent simulation disclaimer, and direct jump-to-segment buttons.</sub>
    </td>
  </tr>
</table>

<p align="center">
  <a href="docs/images/uturn.jpg"><img src="docs/images/uturn.jpg" width="49%" alt="Luqiu Rd U-turn junction" /></a>
  <a href="docs/images/settings-keys.jpg"><img src="docs/images/settings-keys.jpg" width="49%" alt="Two-column keybind settings with conflict detection" /></a>
</p>

<p align="center">
  <a href="docs/images/mobile-landscape.jpg"><img src="docs/images/mobile-landscape.jpg" width="88%" alt="Mobile browser landscape multi-touch driving controls" /></a><br />
  <sub>Mobile browser landscape view (<code>844×390</code> Chromium emulation): safe-area dual-thumb controls, slide-between steering/pedals, touch-aware prompts, and portrait rotation guide.</sub>
</p>

<a id="modes"></a>

## 🎯 Modes & Teaching System

| Mode | Purpose | Guidance |
| :--- | :--- | :--- |
| **驾驶练习（9 分段 + 全程）** | Train campus exit, school zone `≤30 km/h`, crosswalk, gate merge, lane change + bus stop, signal crossings, 100 m straight-line `±30 cm`, U-turn, and pull-over + hazard lights independently or continuously, with **smart weak-spot recommendations**. | World-space arrows, live `>3.0 s` blinker bar, `45 km/h` hold bar, `±30 cm` deviation rail, top-down pull-over edge radar, and Chinese voice/subtitle coaching. |
| **模拟考试** | Full 2.6 km run scored by the single source-of-truth `world/exam/judge.gd` engine (17 rules + V5 anti-exploit deceleration locks & lane hysteresis). Standard exam keeps no-voice sign items (`R05/R06/R07/R11/R12/R13`) strictly silent and isolates same-side traffic. | Optional **辅助模拟考试** toggle is clearly labeled and excluded from standard high scores; results include **Smoothness (0–100)** and personal best pull-over margin. |
| **自动示范** | Real physics autopilot (`coach.gd`) drives the exact same Jolt vehicle and is graded by the exact same `judge.gd` (17/17, 100/100 at both **120 Hz desktop** and **60 Hz Web**; all 9 segments pass at 100/100). | Pause, `1× / 2× / 4×` playback, and instant take-over. |
| **自由驾驶** | Explore Jinxing West Rd, campus lot, railway bridge, living traffic (with optional active same-side flow), and **3 CC0 lighting atmospheres** (`晴朗夏晨 / 柔和多云 / 午后暖阳`) without exam rules. | Minimal HUD, full physics, dynamic tunnel exposure & audio. |

> **Transparent scoring note:** Exam grading uses a 100-point **simulated** scoring system (`≥90` to pass). Rules derived from reference video subtitles/audio (strict `>3.0 s` turn signals, `60 km/h` route limit, `30 km/h` school zone, `±30 cm` over 100 m straight line, etc.) are explicitly separated from user-training-experience/simulator settings (`45 km/h` hold `≥5.0 s`, `30 cm` pull-over margin, exact point deductions) in [`考试规则清单.md`](考试规则清单.md).

<a id="controls"></a>

## 🎮 Controls (Desktop & Mobile)

### Desktop (Keyboard + Mouse — fully rebindable in `设置 → 操作`)
| Action | Default Keys | Notes |
| :--- | :--- | :--- |
| Drive / Brake / Steer | `W S A D` or `↑ ↓ ← →` | Progressive keyboard curves with configurable sensitivity & return speed |
| Contextual Reverse | Hold `S` / `↓` when stopped (~0.65 s) | Never engages Reverse while braking at speed; `X` toggles `D / R` manually |
| Handbrake | `Space` | Emergency stop / hold |
| Turn Signals | `Q` (left) / `E` (right) | Strict `>3.0 s` timer resets if canceled or switched |
| Observation Look | `Z` / `C` or Right-click drag | Never auto-passes unobserved checkpoints |
| Hazard Lights | `F` | Required after pull-over |
| Camera / Top-down Assist | `V` / `Tab` | Third-person default for beginners; `Tab` disabled in standard exam |
| Headlights / Retry / Pause | `L` / `R` / `Esc` | `Esc` pauses cleanly without freezing UI animations |

### Mobile Browser (Landscape Multi-Touch)
- Auto-detected on phones/tablets (also manually configurable in `设置 → 辅助 → 移动端触控控件`).
- Dedicated dual-thumb landscape layout with **safe-area insets**, simultaneous steering/pedals/signals, thumb-slide between Left/Right steering and Brake/Throttle, haptic feedback, and zero stuck touches on tab switch or pause.
- Portrait orientation displays a clean rotate-to-landscape guide with fullscreen/orientation-lock support where the browser allows it.

<a id="features"></a>

## 🛠️ Engineering Highlights

- **Photographic Visuals & World Craft (V5):** Three CC0 Poly Haven sky HDRIs (`晴朗夏晨` default, `柔和多云`, `午后暖阳`), 81 suburban horizon skyline buildings & 885 boundary grove trees closing distant views, Beijing suburban bus shelter, multi-scale asphalt cracks & intersection patina, railway underpass warm luminaire pools with smooth eye-adaptation exposure, analytic cabin ambient occlusion for deep charcoal VA3 interiors, and calibrated Vulkan Forward+ vs WebGL 2.0 color parity.
- **Physics, Cameras & Living Traffic:** 120 Hz desktop / 60 Hz Web **Jolt Physics** rigid-body sedan (`world/sim/sedan.gd`), speed-sensitive caster return, progressive keyboard/touch precision curves, steering look-ahead chase camera, and 18 IDM-spaced traffic vehicles with real red-light stopping, glowing rear brake lights, contact shadows, oncoming Doppler whoosh audio, and strict exam-fairness isolation.
- **Hardened Rules & Audio Immersion:** Anti-exploit relative deceleration checks, `±0.14 m` lane divider hysteresis, forward-only `45 km/h` timer, smoothness scoring, and 5-bus audio (`Master / Engine / Ambience / Voice / UI`) with pooled SFX, 4-cyl load harmonics, lift-off overrun, reverse gear whine, tunnel reverb, and 34 offline OGG Chinese voice lines.
- **Fast `JX03` Pre-Bucketed Streaming & Lean WebGL 2.0:** Pre-bucketed spatial MultiMesh format (`JX03`) + LOD1 Web hero sedan (`vehicle_web.bin`, 4.87 MB with working spinning wheels & 4 mirrors) shrink Web wire download to **30.10 MB** (-16.6% vs V4), halve peak cold ANGLE compile freeze, and verify downloads via SHA-256 with automatic stale cache eviction and 100% CJK font coverage (`scripts/check_font_coverage.py`).

<a id="performance"></a>

## 📊 Native 4K & Web Performance (V4.0.1 vs V5.0.0)

### Native 4K (`3840×2160`, RX 7900 XT, Vulkan Forward+, `lab/match.gd`, `stride=4`, 2,318 frames/view)

| Metric | V4.0.1 (`q1`) | **V5.0.0 (`q1` Equal)** | Delta | **V5.0.0 (`q2` Ultra)** |
| :--- | ---: | ---: | ---: | ---: |
| Cockpit Avg / 1% Low FPS | 145.55 / 116.78 | **150.32 / 125.40** | **+4.77 / +8.62 FPS** | 71.27 / 48.06 |
| Cockpit P95 / Worst (ms) | 8.22 / 8.72 | **7.61 / 8.14** | **-0.61 ms** | 16.05 / 99.92 |
| Cockpit GPU P95 / Draws | 6.52 ms / 2,139 | **6.23 ms / 2,101** | **-0.29 ms / -38** | 12.33 ms / 2,989 |
| Chase Avg / 1% Low FPS | 155.78 / 125.23 | **158.61 / 132.18** | **+2.83 / +6.95 FPS** | 78.84 / 67.65 |
| Chase P95 / Worst (ms) | 7.67 / 8.25 | **7.32 / 7.66** | **-0.35 ms** | 14.26 / 15.18 |
| Chase GPU P95 / Draws | 7.09 ms / 1,476 | **6.73 ms / 1,422** | **-0.36 ms / -54** | 13.67 ms / 1,587 |
| Frames > 16.7 ms | 0 | **0** | Zero hitches | 9 (Cockpit), 0 (Chase) |
| VRAM Alloc / Startup | 1,064.7 MB / 2,096 ms | **1,062.6 MB / 2,006 ms** | **-2.1 MB / -90 ms** | 1,843.0 MB / 1,980 ms |

*`q1` Equal-Quality keeps MSAA 2×, 4096 shadows, SSAO ON while adding V5 skyline, groves, bus shelter, living traffic, and upgraded shaders. `q2` Ultra enables MSAA 4×, 8192 shadows, SSIL, SSR, and HDR Glow.*

### WebGL 2.0 Loading & Runtime (Chromium Playwright · `scripts/bench_web.py`)

| Environment | Wire Size | Cold Ready / Max Long Task | Cached Ready / Max LT | Menu / Drive FPS | Errors |
| :--- | ---: | ---: | ---: | ---: | ---: |
| V4.0.1 Desktop GPU (D3D11) | 36.10 MB | 28.89 s / 24,440 ms | 3.56 s / 963 ms | 160.4 / 159.1 | 0 |
| **V5.0.0 Desktop GPU (D3D11)** | **30.10 MB (-16.6%)** | 32.78 s / **12,312 ms (-50%)** | **3.41 s / 424 ms (-56%)** | **160.2 / 159.8** | **0** |
| **V5.0.0 Mobile GPU (844×390)** | **30.10 MB** | 32.93 s / **12,385 ms** | **3.42 s / 423 ms** | **160.2 / 152.8** | **0** |
| **V5.0.0 SwiftShader (CPU)** | **30.10 MB** | 15.40 s / 2,731 ms | 14.66 s / 2,700 ms | 1.2 / 0.9 | **0** |

*Note: First-visit D3D11 ANGLE shader compilation on an empty browser profile accounts for ~28 s of cold load (split in half by 2-stage progressive reveal from a 24.4 s single freeze down to 12.3 s); repeat visits hit versioned Cache API + ANGLE cache in **3.4 s**. Mobile values are from Chromium mobile emulation on desktop GPU, not physical phone hardware.*

<a id="development"></a>

## 📦 Build & Run Locally

### Prerequisites
- **Godot 4.8** (with Windows & Web release export templates)
- **Python 3.10+** (`Pillow`, `numpy`, `opencv-python` optional for HDR downscale, `playwright` optional for browser checks)

### Commands
```bash
# Open in Godot editor
godot --path world --editor

# Verify 100% embedded Web CJK font glyph coverage
python scripts/check_font_coverage.py

# Run headless physics regression suite (120 Hz)
godot --headless --path world --script ../lab/suite.gd -- artifacts/physics

# Run V4 rules, 9-segment autopilot, full 17/17 120 Hz route & settings tests (30/30)
godot --headless --path world --script ../lab/test_v4_rules.gd

# Run V5 anti-exploit, traffic signal, exam isolation & Web 60 Hz 17/17 suite (16/16)
godot --headless --path world --script ../lab/test_v5_suite.gd

# Export Windows release build (full-res desktop vehicle & lossless textures)
godot --headless --path world --export-release "Windows" ../build/Laneform.exe

# Build lean compressed chunked WebGL2 + Jolt package -> dist-web/ (30.10 MB wire)
python scripts/build_web.py
```

## 📁 Project Structure
```text
world/          Godot 4.8 project (drive.gd, exam/, sim/, car/, geo/, core/, ui/, shaders/, audio/, maps/)
lab/            Automated physics, V4/V5 rule & 60/120 Hz autopilot suites, 4K benchmark & UI/spot harnesses
scripts/        Brand SVG/ICO generator, font subset & coverage guard, Web packager, Playwright bench
web/            Custom WebGL2 loader (SHA-256 + retry + versioned Cache API), PWA manifest, favicon, OG preview
creation/       Procedural geometry/material/JX03 compiler and CC0 manifest (cc0.json)
docs/images/    README cover SVG and curated V5 screenshots
```

## ⚠️ Current Limitations
- Mobile touch controls, safe-area layout, portrait guard, and 3-finger multi-touch + blur handling were verified in Chromium mobile emulation (`844×390` / `390×844`), **not** on physical Android/iOS hardware (real phone thermal throttling, Safari fullscreen quirks, and sustained mobile GPU FPS are unverified).
- The v5.0.1 Web build transfers **29.58 MiB** of compressed engine and game data. It requires WebGL 2.0 and `DecompressionStream`. In the historical v5.0.0 measurements, cold ANGLE/D3D11 shader compilation took ~25–30 s on Windows Chrome first boot before dropping to **3.4 s** on cached visits.
- Simulated manual-transmission clutch/shifting is omitted (automatic AG6 powertrain); standard exam locks traffic to exam-safe isolation while optional active same-side traffic is available in Practice / Free Drive.
- Full 2.6 km continuous human manual playthrough was not performed end-to-end (verified via 120 Hz & 60 Hz physics autopilot 17/17 runs + targeted interactive manual driving, braking, reverse, camera, and touch tests).

## 📄 License & Attributions
Original source code, shaders, UI, documentation, and `Laneform` brand SVGs/icons are licensed under the **[MIT License](LICENSE)**.
Third-party assets — OpenStreetMap road data (**ODbL 1.0**), Poly Haven textures & 3 sky HDRIs (**CC0 1.0**), Godot Engine & Jolt Physics (**MIT**), Noto Sans SC font subset (**SIL OFL 1.1**), and locally pre-synthesized offline Chinese voice clips — are detailed in **[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)**. Private reference videos, video frames, cached ASR models, and satellite imagery used during local reconstruction are **excluded** from this repository and releases.
