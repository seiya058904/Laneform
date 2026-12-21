"""Comprehensive Playwright Web loading & runtime performance benchmark for Laneform.

Measures cold load, cached reload, phase breakdown, long tasks, interactive FPS, JS heap,
and captures desktop + mobile screenshots under BOTH real hardware GPU and SwiftShader.
"""
import argparse
import functools
import http.server
import json
import socketserver
import threading
import time
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist-web"
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format, *args):
        pass


def start_server(directory: Path):
    handler = functools.partial(QuietHandler, directory=str(directory))
    httpd = socketserver.TCPServer(("127.0.0.1", 0), handler)
    port = httpd.server_address[1]
    t = threading.Thread(target=httpd.serve_forever, daemon=True)
    t.start()
    return httpd, f"http://127.0.0.1:{port}/"


INSTRUMENT_JS = """
(() => {
  window.__lfBench = {
    t0: performance.now(),
    marks: [],
    longTasks: [],
    wireBytes: 0,
    cachedHits: 0,
    netFetches: 0,
  };
  try {
    const po = new PerformanceObserver((list) => {
      for (const e of list.getEntries()) {
        window.__lfBench.longTasks.push({
          start: Math.round(e.startTime),
          dur: Math.round(e.duration * 10) / 10,
        });
      }
    });
    po.observe({ type: 'longtask', buffered: true });
  } catch (_) {}

  // Observe status text transitions inside loader
  const rec = () => {
    const st = document.getElementById('status');
    const det = document.getElementById('detail');
    const fill = document.getElementById('fill');
    if (st) {
      const msg = st.textContent + '|' + (det ? det.textContent : '');
      const last = window.__lfBench.marks[window.__lfBench.marks.length - 1];
      if (!last || last.msg !== msg) {
        window.__lfBench.marks.push({
          t: Math.round(performance.now()),
          pct: fill ? fill.style.width : '',
          msg,
        });
      }
    }
  };
  const iv = setInterval(() => {
    rec();
    if (!document.getElementById('loader')) {
      window.__lfBench.marks.push({ t: Math.round(performance.now()), pct: '100%', msg: 'LOADER_REMOVED' });
      clearInterval(iv);
    }
  }, 50);
})();
"""


def wait_ready(page, timeout_s=150):
    t0 = time.perf_counter()
    while time.perf_counter() - t0 < timeout_s:
        err = page.evaluate("""() => {
            const eb = document.getElementById('errbox');
            if (eb && getComputedStyle(eb).display !== 'none') return eb.textContent;
            return '';
        }""")
        if err:
            raise RuntimeError(f"Loader error: {err}")
        if page.evaluate("() => !document.getElementById('loader')"):
            return time.perf_counter() - t0
        time.sleep(0.15)
    raise TimeoutError("Timed out waiting for loader")


def measure_fps(page, duration_ms=3000):
    return page.evaluate(f"""() => new Promise((resolve) => {{
        const dts = [];
        let last = performance.now();
        const end = last + {duration_ms};
        function tick(now) {{
            dts.push(now - last);
            last = now;
            if (now < end) requestAnimationFrame(tick);
            else {{
                dts.sort((a, b) => a - b);
                const mean = dts.reduce((s, v) => s + v, 0) / Math.max(1, dts.length);
                const p95 = dts[Math.min(dts.length - 1, Math.floor(dts.length * 0.95))] || 0;
                const worst = dts[dts.length - 1] || 0;
                const over33 = dts.filter(x => x > 33.3).length;
                const mem = performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1048576 * 10) / 10 : -1;
                resolve({{
                    frames: dts.length,
                    avg_fps: Math.round(1000 / Math.max(0.1, mean) * 10) / 10,
                    p95_ms: Math.round(p95 * 10) / 10,
                    worst_ms: Math.round(worst * 10) / 10,
                    over33,
                    js_heap_mb: mem,
                }});
            }}
        }}
        requestAnimationFrame(tick);
    }})""")


def run_profile(pw, url: str, out_dir: Path, mode: str, gpu: bool, shots: bool):
    args = ["--headless=new", "--ignore-gpu-blocklist"]
    if not gpu:
        args += ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"]
    else:
        args += ["--use-gl=angle", "--use-angle=d3d11", "--enable-webgl"]

    browser = pw.chromium.launch(executable_path=CHROME, headless=True, args=args)
    ctx_kw = {"viewport": {"width": 1280, "height": 720}}
    if mode == "mobile":
        ctx_kw = {
            "viewport": {"width": 844, "height": 390},
            "has_touch": True,
            "is_mobile": True,
            "user_agent": "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36",
        }

    ctx = browser.new_context(**ctx_kw)
    ctx.add_init_script(INSTRUMENT_JS)
    page = ctx.new_page()
    errs = []
    page.on("pageerror", lambda e: errs.append(str(e)))
    console_tail = []
    page.on("console", lambda m: console_tail.append(f"[{m.type}] {m.text}"))

    # 1) Cold load
    t_cold0 = time.perf_counter()
    page.goto(url, wait_until="domcontentloaded")
    cold_s = wait_ready(page)
    time.sleep(1.0)
    gl_renderer = page.evaluate("""() => {
        const c = document.createElement('canvas');
        const gl = c.getContext('webgl2');
        if (!gl) return 'none';
        const ext = gl.getExtension('WEBGL_debug_renderer_info');
        return ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER);
    }""")
    cold_bench = page.evaluate("() => window.__lfBench")
    menu_fps = measure_fps(page, 2500)
    tag = f"{mode}_{'gpu' if gpu else 'sw'}"
    if shots:
        page.screenshot(path=str(out_dir / f"{tag}_menu.jpg"), type="jpeg", quality=90)

    # Enter practice drive and measure driving FPS
    page.keyboard.press("Enter")
    time.sleep(1.5)
    page.keyboard.press("Enter")
    time.sleep(2.2)
    drive_fps = measure_fps(page, 3000)
    if shots:
        page.screenshot(path=str(out_dir / f"{tag}_drive.jpg"), type="jpeg", quality=90)
        if mode == "mobile":
            page.set_viewport_size({"width": 390, "height": 844})
            time.sleep(1.2)
            page.screenshot(path=str(out_dir / f"{tag}_portrait.jpg"), type="jpeg", quality=88)
            page.set_viewport_size({"width": 844, "height": 390})

    # 2) Cached reload (same context -> Cache API hot!)
    page.reload(wait_until="domcontentloaded")
    cached_s = wait_ready(page)
    cached_bench = page.evaluate("() => window.__lfBench")

    ctx.close()
    browser.close()

    lt_cold = cold_bench.get("longTasks", [])
    lt_cached = cached_bench.get("longTasks", [])
    return {
        "tag": tag,
        "renderer": gl_renderer,
        "cold_ready_s": round(cold_s, 2),
        "cached_ready_s": round(cached_s, 2),
        "cold_long_tasks": len(lt_cold),
        "cold_max_lt_ms": max((x["dur"] for x in lt_cold), default=0),
        "cached_long_tasks": len(lt_cached),
        "cached_max_lt_ms": max((x["dur"] for x in lt_cached), default=0),
        "menu_fps": menu_fps,
        "drive_fps": drive_fps,
        "cold_marks": cold_bench.get("marks", [])[:30],
        "cached_marks": cached_bench.get("marks", [])[:30],
        "page_errors": errs,
        "console_tail": console_tail[-12:],
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="artifacts/v4_baseline/web")
    ap.add_argument("--dist", default=str(DIST))
    ap.add_argument("--url", default="")
    ap.add_argument("--no-sw", action="store_true")
    args = ap.parse_args()

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    httpd = None
    url = args.url
    if not url:
        httpd, url = start_server(Path(args.dist))

    results = {}
    try:
        with sync_playwright() as pw:
            results["desktop_gpu"] = run_profile(pw, url, out_dir, "desktop", True, True)
            results["mobile_gpu"] = run_profile(pw, url, out_dir, "mobile", True, True)
            if not args.no_sw:
                results["desktop_sw"] = run_profile(pw, url, out_dir, "desktop", False, False)
    finally:
        if httpd:
            httpd.shutdown()

    (out_dir / "web_bench.json").write_text(json.dumps(results, indent=2, ensure_ascii=False), encoding="utf-8")
    for k, v in results.items():
        print(
            f"{k}: renderer={v['renderer']} | cold={v['cold_ready_s']}s cached={v['cached_ready_s']}s | "
            f"LT(cold)={v['cold_long_tasks']} max={v['cold_max_lt_ms']}ms | "
            f"menu_fps={v['menu_fps']['avg_fps']} drive_fps={v['drive_fps']['avg_fps']} | errs={len(v['page_errors'])}"
        )


if __name__ == "__main__":
    main()
