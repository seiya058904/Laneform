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
  <img src="https://img.shields.io/badge/Godot-4.7.2%20%2B%20Jolt-576E99?style=flat-square" alt="Godot 4.7.2 and Jolt Physics" />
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

## 🚗 Built to Feel Like a Complete Driving Game

Start on the campus lot, choose **驾驶练习** or **模拟考试**, and drive immediately without memorizing a sheet of hotkeys. Contextual guidance, world-space arrows, offline Chinese voice callouts, and an honest post-drive review show what to do, why it matters, and where to improve.

<p align="center">
  <a href="docs/images/driving-practice.jpg"><img src="docs/images/driving-practice.jpg" width="100%" alt="Laneform practice driving on Jinxing West Rd with world-space route chevrons and speed cluster" /></a><br />
  <sub>Third-person practice view on Jinxing West Rd: world-space chevron arrows, contextual action card, live blinker timer, and digital speed cluster.</sub>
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
| **驾驶练习（9 分段 + 全程）** | Train campus exit, school zone `≤30 km/h`, crosswalk, gate merge, lane change + bus stop, signal crossings, 100 m straight-line `±30 cm`, U-turn, and pull-over + hazard lights independently or continuously. | World-space arrows, live `>3.0 s` blinker bar, `45 km/h` hold bar, `±30 cm` deviation rail, top-down pull-over edge radar, and Chinese voice/subtitle coaching. |
| **模拟考试** | Full 2.6 km run scored by the single source-of-truth `world/exam/judge.gd` engine (17 rules). Standard exam keeps no-voice sign items (`R05/R06/R07/R11/R12/R13`) strictly silent. | Optional **辅助模拟考试** toggle is clearly labeled and excluded from standard high scores. |
| **自动示范** | Real physics autopilot (`coach.gd`) drives the exact same Jolt vehicle and is graded by the exact same `judge.gd` (17/17, 100/100; all 9 segments pass at 100/100). | Pause, `1× / 2× / 4×` playback, and instant take-over. |
| **自由驾驶** | Explore Jinxing West Rd, campus lot, railway bridge, and opposite-direction ambient traffic without exam rules. | Minimal HUD, full physics and audio. |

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

- **Real-world reconstruction:** Built on OpenStreetMap road axes and survey measurements covering the campus parking area, school zone, gate merge, railway truss underpass, signalized intersections, 100 m straight-line corridor, Luqiu Rd U-turn, and return pull-over lane.
- **Physics & dynamics:** 120 Hz **Jolt Physics** rigid-body sedan with 4-wheel suspension/tire model (`world/sim/sedan.gd`, `wheel.gd`, `powertrain.gd`), automatic 6-speed torque-converter curve, curb sweeps, and wall anti-tunneling.
- **Multi-bus audio & offline Chinese voice:** Dedicated `Master / Engine / Ambience / Voice / UI` buses, cockpit low-pass filtering, bridge tunnel reverb, mechanical turn-signal relay clicks, reverse chime, tire/curb/wind synthesis, and 34 pre-synthesized OGG Chinese voice clips (~645 KB total).
- **WebGL 2.0 + Jolt without COOP/COEP:** Single-threaded Godot 4.7.2 WebAssembly (`web_nothreads_release`) with staged 1024px Lossy WebP textures, gzipped & split into `≤18 MiB` chunks (**~35.9 MB total wire download**, down from 198 MB desktop PCK) — works on GitHub Pages, Cloudflare Pages, Chrome, Edge, Firefox, Safari, Android, and iOS.
- **Settings & persistence:** Validated atomic JSON storage (`user://jinxing_v4_settings.json` & `progress.json`) resilient to corrupt files, with 15-second auto-revert confirmation on risky display changes.

<a id="performance"></a>

## 📊 Native 4K Performance (Windows · RX 7900 XT)

Measured with identical `lab/match.gd` replay (`3840×2160` native, Vulkan Forward+, VSync off, `quality=1`: MSAA 2×, 4096 shadows, SSAO ON, 2,318 sampled frames per view, `stride=4`, `warmup=90`).

| Metric | V3 (`v3_AB4`) | V4 (`v4_AB2`, w/ traffic & UI) | Delta |
| :--- | ---: | ---: | ---: |
| Cockpit Avg / 1% Low FPS | 152.29 / 121.20 | 144.09 / 113.56 | — |
| Cockpit GPU P95 (ms) | 6.55 | **6.49** | **-0.06 ms** |
| Cockpit Draws / Prims P95 | 2,146 / 10.26M | **2,139 / 10.25M** | **-7 draws** |
| Chase Avg / 1% Low FPS | 164.18 / 130.72 | 149.25 / 125.73 | — |
| Chase Draws / Prims P95 | 1,483 / 6.09M | **1,476 / 6.09M** | **-7 draws** |
| Frames > 16.7 / 33.3 ms | 0 / 0 | **0 / 0** | Zero hitches |
| VRAM Alloc (MB) | 1,072.9 | **1,064.7** | **-8.1 MB** |

*(Compatibility renderer menu idle on desktop OpenGL 3.3: **160.1 FPS**, `gpu_ms=3.27 ms`, `544 draws`, `mirror_active=false`. Real mobile device thermal/FPS testing has not yet been performed on physical phones; see Limitations below.)*

<a id="development"></a>

## 📦 Build & Run Locally

### Prerequisites
- **Godot 4.7.2** (with Windows & Web release export templates)
- **Python 3.10+** (`Pillow`, `opencv-python` optional for HDR downscale, `playwright` optional for browser smoke checks)

### Commands
```bash
# Open in Godot editor
godot --path world --editor

# Run headless physics regression suite (30 / 60 / 120 Hz)
godot --headless --path world --script ../lab/suite.gd -- artifacts/physics

# Run V4 rules, 9-segment autopilot, full 17/17 route & settings tests (30/30 checks)
godot --headless --path world --script ../lab/test_v4_rules.gd

# Export Windows release build (keeps full-res lossless desktop textures)
godot --headless --path world --export-release "Windows" ../build/Laneform.exe

# Build lean compressed chunked WebGL2 + Jolt package -> dist-web/ (~35.9 MB wire)
python scripts/build_web.py
```

## 📁 Project Structure
```text
world/          Godot 4.7.2 project (drive.gd, exam/, sim/, car/, geo/, core/, ui/, shaders/, audio/, maps/)
lab/            Automated physics regression, rule/segment tests, 4K benchmark & UI harnesses
scripts/        Brand SVG/ICO generator, Web staging/compression packager, Playwright smoke test
web/            Custom WebGL2 loader (DecompressionStream gzip chunks), PWA manifest, favicon, OG preview
creation/       Procedural geometry/material generation scripts and CC0 manifest (cc0.json)
docs/images/    README cover SVG and curated clean screenshots
```

## ⚠️ Current Limitations
- Mobile touch layout and responsive behavior have been verified in Chromium mobile emulation (`844×390` landscape & `390×844` portrait), **not** on physical iOS/Android hardware for real thermal throttling or sustained FPS.
- Browser WebGL 2.0 download is ~35.9 MB on first visit; very old browsers lacking WebGL 2.0 or `DecompressionStream` are not supported.
- Simulated manual-transmission clutch/shifting is omitted (automatic AG6 model); dynamic ambient traffic runs strictly on the opposite carriageway to preserve exam fairness.
- Full 2.6 km manual human playthrough remains unverified end-to-end (verified via 120 Hz physics autopilot + targeted interactive input checks).

## 📄 License & Attributions
Original source code, shaders, UI, documentation, and `Laneform` brand SVGs/icons are licensed under the **[MIT License](LICENSE)**.
Third-party assets — OpenStreetMap road data (**ODbL 1.0**), Poly Haven textures/HDRI (**CC0 1.0**), Godot Engine & Jolt Physics (**MIT**), and locally pre-synthesized offline Chinese voice clips — are detailed in **[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)**. Private reference videos, video frames, cached ASR models, and satellite imagery used during local reconstruction are **excluded** from this repository and releases.
