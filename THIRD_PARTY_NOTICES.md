# Third-Party Notices

This repository contains original code and brand assets licensed under the MIT License (see `LICENSE`), alongside the following third-party resources used under their respective terms:

## OpenStreetMap
- Road network and geographic reference data used to generate `world/geo/map.bin` and `world/path.json` © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
- License: **ODbL 1.0** (Open Database License).

## Poly Haven (CC0)
Textures and sky HDRIs inside `world/maps/` (full manifest with URLs and MD5 hashes in `creation/cc0.json`):
- `kloofendal_48d_partly_cloudy_puresky` (`sky_sunny_hdr.hdr`) — V5 flagship sunny daylight sky
- `kloofendal_overcast_puresky` (`sky_hdr.hdr`) — soft overcast sky
- `evening_road_01_puresky` (`sky_golden_hdr.hdr`) — golden late afternoon sky
- `asphalt_02` (`road_color.jpg`, `road_normal.jpg`, `road_pbr.jpg`)
- `clean_asphalt` (`tar_color.jpg`, `tar_normal.jpg`, `tar_pbr.jpg`)
- `concrete_wall_003` (`cast_color.jpg`, `cast_normal.jpg`, `cast_pbr.jpg`)
- `rectangular_paving` (`path_color.jpg`, `path_normal.jpg`, `path_pbr.jpg`)
- `grass_ground` (`grass_color.jpg`, `grass_normal.jpg`, `grass_pbr.jpg`)
- `chinese_hackberry_bark` (`bark_*.jpg`) and remaining entries listed in `creation/cc0.json`
- License: **CC0 1.0 Universal** (Public Domain Dedication) — https://polyhaven.com/license

## Godot Engine & Jolt Physics
- Engine runtime (`Godot Engine 4.7.2`) and `Jolt Physics`: **MIT License** — https://godotengine.org/license/

## Offline Chinese Voice Prompts (`world/audio/voice/*.ogg`)
- Pre-synthesized locally using the built-in Windows Speech Synthesis voice (`Microsoft Huihui Desktop`, zh-CN) and encoded to OGG Vorbis with FFmpeg for offline playback without network requests. Subject to Microsoft Windows system voice usage terms; users rebuilding the project may regenerate voice lines locally or replace them with any custom voice pack.

## Embedded Web UI Font (`world/brand/ui_zh.ttf`)
- Subsetted **Noto Sans SC** (Medium, 724 glyphs, ~177 KB, verified 100% UI glyph coverage via `scripts/check_font_coverage.py`) used on Web/mobile sandboxes where system CJK fonts are unavailable.
- License: **SIL Open Font License 1.1** — https://fonts.google.com/noto/specimen/Noto+Sans+SC

## Excluded Non-Redistributable Local Materials
- Private reference driving videos, extracted video frames (`evidence/`), cached speech recognition models (`references/asr/`), Esri World Imagery satellite tiles used strictly for local offline inspection (`references/geo0.jpg`, `geo1.jpg`), and personal hand-drawn route sketches are **excluded** from this public repository and release archives.
- Driving school signage, exam car decals, and exam scoring thresholds are approximate educational reconstructions; scoring rules include simulator-defined training items clearly labeled in `考试规则清单.md` and do not represent official test software or exact official scoring criteria.
