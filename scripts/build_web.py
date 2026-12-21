"""Build a lean, fast-loading, single-threaded WebGL2 + Jolt Laneform Web package.

Stages world/ to a temp directory so desktop Windows textures stay 100% lossless full-res.
Optimizes Web textures (1024px cap, Lossy WebP import), exports with Godot 4.7.2 Web template,
gzips wasm + pck, and splits files > 18 MiB so the output deploys seamlessly on BOTH
Cloudflare Pages (25 MiB cap) and GitHub Pages (100 MiB cap) without COOP/COEP headers.
"""
import gzip
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "world"
WEB_SRC = ROOT / "web"
OUT = ROOT / "dist-web"
GODOT = Path(os.environ.get("GODOT4", r"D:\tools\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe"))
CHUNK_LIMIT = 18 * 1024 * 1024  # 18 MiB per file (safe on Cloudflare Pages 25 MiB & GitHub Pages 100 MiB)

SKIP_WORLD_NAMES = {
    ".godot", "scene.json", "motor.gd", "sites.gd", "view.gd", "surface.gdshader",
    "bus.png", "campus.png", "grade.png", "leaf0.png", "leaf1.png", "leaf2.png",
    "merge.png", "right.png", "school.png", "speed.png", "straight.png", "turn.png", "walk.png",
}

def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest().upper()

def downscale_image(path: Path, max_dim: int, is_jpg: bool, q: int = 80):
    try:
        im = Image.open(path)
        w, h = im.size
        if max(w, h) > max_dim:
            scale = max_dim / max(w, h)
            im = im.resize((max(1, int(round(w * scale))), max(1, int(round(h * scale)))), Image.LANCZOS)
        if is_jpg:
            if im.mode != "RGB":
                im = im.convert("RGB")
            im.save(path, format="JPEG", quality=q, optimize=True)
        else:
            im.save(path, format="PNG", optimize=True)
    except Exception as exc:
        print(f"WARN downscale skipped {path.name}: {exc}")

def patch_import_for_web(imp_path: Path):
    txt = imp_path.read_text(encoding="utf-8", errors="ignore")
    # Use Lossy WebP (compress/mode=1) for Web so PCK stays tiny and works on all GPUs
    # (Skip normal maps? Keep normal maps lossy 0.88 or lossless only if tiny; sky_road/school use lossy 0.90)
    name = imp_path.stem.lower()
    if name.endswith(".hdr"):
        return
    if "normal" in name:
        q = "0.86"
    elif name.startswith("face_") or name.startswith("sign_"):
        q = "0.90"
    elif name.startswith("sky_"):
        q = "0.92"
    else:
        q = "0.78"
    txt = re.sub(r"compress/mode=\d+", "compress/mode=1", txt)
    txt = re.sub(r"compress/lossy_quality=[0-9.]+", f"compress/lossy_quality={q}", txt)
    txt = re.sub(r"process/size_limit=\d+", "process/size_limit=1024", txt)
    imp_path.write_text(txt, encoding="utf-8")

def write_chunks(raw_bytes: bytes, base_name: str, out_dir: Path):
    gz = gzip.compress(raw_bytes, compresslevel=9, mtime=0)
    chunks = []
    if len(gz) <= CHUNK_LIMIT:
        fn = base_name
        (out_dir / fn).write_bytes(gz)
        chunks.append({"file": fn, "bytes": len(gz), "sha256": sha256_bytes(gz)})
    else:
        idx = 0
        for off in range(0, len(gz), CHUNK_LIMIT):
            part = gz[off:off + CHUNK_LIMIT]
            fn = f"{base_name}.{idx:02d}"
            (out_dir / fn).write_bytes(part)
            chunks.append({"file": fn, "bytes": len(part), "sha256": sha256_bytes(part)})
            idx += 1
    return chunks, len(gz)

def main():
    stage = Path(tempfile.gettempdir()) / "laneform_web_stage"
    if stage.exists():
        shutil.rmtree(stage)
    print(f"Staging web project to {stage} ...")
    def ignore_fn(directory, names):
        d = Path(directory)
        if d == WORLD:
            return [n for n in names if n in SKIP_WORLD_NAMES or (n.endswith(".import") and n[:-7] in SKIP_WORLD_NAMES)]
        if d == WORLD / "car":
            # Web uses crisp LOD1 vehicle_web.bin (4.86 MB) instead of desktop 373k-tri vehicle.bin (14.32 MB)!
            return [n for n in names if n == "vehicle.bin"]
        return []
    shutil.copytree(WORLD, stage, ignore=ignore_fn)

    # Optimize staged textures for fast Web download (desktop world/ stays untouched)
    maps = stage / "maps"
    for p in maps.iterdir():
        if p.suffix.lower() in (".jpg", ".jpeg"):
            q = 82 if "normal" in p.name.lower() else 76
            downscale_image(p, 512 if "pbr" in p.name.lower() else 1024, True, q)
        elif p.suffix.lower() == ".png":
            if p.name in ("sky_road.png", "sky_school.png", "leaf.png"):
                downscale_image(p, 1024, False)
            elif p.name in ("seat_grain.png", "hide_grain.png"):
                downscale_image(p, 512, False)

    # Downscale sky HDRIs for lean Web download (primary sunny sky 1024x512, optional secondary skies 512x256)
    for hdr_name, target_sz in [("sky_sunny_hdr.hdr", (1024, 512)), ("sky_hdr.hdr", (512, 256)), ("sky_golden_hdr.hdr", (512, 256))]:
        hdr = maps / hdr_name
        if hdr.exists():
            try:
                import cv2
                img = cv2.imread(str(hdr), cv2.IMREAD_UNCHANGED)
                if img is not None and img.shape[1] > target_sz[0]:
                    small = cv2.resize(img, target_sz, interpolation=cv2.INTER_AREA)
                    cv2.imwrite(str(hdr), small)
                    print(f"Downscaled {hdr_name} to {target_sz[0]}x{target_sz[1]}")
            except Exception as exc:
                print(f"HDR downscale skipped {hdr_name}: {exc}")

    # Patch staged .import files for universal Lossy WebP inside PCK
    for imp in (stage / "maps").glob("*.import"):
        patch_import_for_web(imp)

    # Update export preset path inside stage
    raw_out = stage / "_export"
    raw_out.mkdir(parents=True, exist_ok=True)
    ep = stage / "export_presets.cfg"
    ep_txt = ep.read_text(encoding="utf-8")
    ep_txt = ep_txt.replace("../dist-web/laneform.html", "./_export/laneform.html")
    web_tmpl = (Path(os.environ["APPDATA"]) / "Godot" / "export_templates" / "4.7.2.stable" / "web_nothreads_release.zip").as_posix()
    ep_txt = ep_txt.replace('custom_template/debug=""', f'custom_template/debug="{web_tmpl}"')
    ep_txt = ep_txt.replace('custom_template/release=""', f'custom_template/release="{web_tmpl}"')
    ep.write_text(ep_txt, encoding="utf-8")

    # Reimport staged Web project
    print("Importing staged web project ...")
    r1 = subprocess.run([str(GODOT), "--headless", "--path", str(stage), "--import", "--quit"],
                        capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r1.returncode != 0:
        print(r1.stdout[-2000:])
        print(r1.stderr[-2000:])
        raise RuntimeError(f"Web import failed: {r1.returncode}")

    # Export Web PCK using --export-pack (no debug template needed!) and extract release WASM/JS directly
    print("Exporting Web PCK (--export-pack) ...")
    r2 = subprocess.run([str(GODOT), "--headless", "--path", str(stage), "--export-pack", "Web", "./_export/laneform.pck"],
                        capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(r2.stdout[-1200:])
    if r2.returncode != 0 or not (raw_out / "laneform.pck").exists():
        print(r2.stderr[-2000:])
        raise RuntimeError(f"Web export-pack failed: {r2.returncode}")

    import zipfile
    with zipfile.ZipFile(web_tmpl) as zf:
        for src_name, dst_name in [
            ("godot.js", "laneform.js"),
            ("godot.wasm", "laneform.wasm"),
            ("godot.audio.worklet.js", "laneform.audio.worklet.js"),
            ("godot.audio.position.worklet.js", "laneform.audio.position.worklet.js"),
        ]:
            if src_name in zf.namelist():
                (raw_out / dst_name).write_bytes(zf.read(src_name))

    # Prepare dist-web/
    if OUT.exists():
        for child in list(OUT.iterdir()):
            if child.is_file():
                child.unlink()
    OUT.mkdir(parents=True, exist_ok=True)

    raw_wasm = (raw_out / "laneform.wasm").read_bytes()
    raw_pck = (raw_out / "laneform.pck").read_bytes()
    print(f"Raw export: laneform.wasm={len(raw_wasm)/1048576:.2f} MB, laneform.pck={len(raw_pck)/1048576:.2f} MB")

    wasm_chunks, wasm_gz_len = write_chunks(raw_wasm, "laneform.wasm.gz", OUT)
    pck_chunks, pck_gz_len = write_chunks(raw_pck, "laneform.pck.gz", OUT)
    print(f"Compressed: wasm.gz={wasm_gz_len/1048576:.2f} MB ({len(wasm_chunks)} file), pck.gz={pck_gz_len/1048576:.2f} MB ({len(pck_chunks)} files)")

    # Copy Godot JS loader & audio worklets
    for fn in ("laneform.js", "laneform.audio.worklet.js", "laneform.audio.position.worklet.js"):
        src = raw_out / fn
        if src.exists():
            shutil.copy2(src, OUT / fn)

    # Copy custom Laneform shell & brand files
    for fn in ("index.html", "favicon.svg", "icon-192.png", "icon-512.png", "og-preview.jpg", "manifest.webmanifest", "_headers"):
        src = WEB_SRC / fn
        if src.exists():
            shutil.copy2(src, OUT / fn)

    build_id = hashlib.sha256((wasm_chunks[0]["sha256"] + "".join(c["sha256"] for c in pck_chunks)).encode("ascii")).hexdigest()[:10]
    manifest = {
        "name": "Laneform",
        "version": "5.0.0",
        "build_id": build_id,
        "wasm": {
            "file": wasm_chunks[0]["file"],
            "raw_bytes": len(raw_wasm),
            "gz_bytes": wasm_gz_len,
            "sha256": wasm_chunks[0]["sha256"],
        },
        "pck": {
            "raw_bytes": len(raw_pck),
            "gz_bytes": pck_gz_len,
            "chunks": pck_chunks,
        },
    }
    (OUT / "web-manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    shutil.rmtree(stage, ignore_errors=True)
    print("WEB_BUILD_DONE ->", OUT)

if __name__ == "__main__":
    main()
