"""Real Chromium (Playwright) test harness for Laneform dist-web/ (or any live URL)."""
import functools
import http.server
import socketserver
import sys
import threading
import time
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(r"D:\xia zai\AI project\Test\Driving")
DIST = ROOT / "dist-web"
OUT = ROOT / "artifacts" / "web_test"
OUT.mkdir(parents=True, exist_ok=True)

def start_server():
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(DIST))
    httpd = socketserver.TCPServer(("127.0.0.1", 0), handler)
    port = httpd.server_address[1]
    t = threading.Thread(target=httpd.serve_forever, daemon=True)
    t.start()
    return httpd, f"http://127.0.0.1:{port}/"

def wait_game_ready(page, timeout_s=90):
    t0 = time.time()
    while time.time() - t0 < timeout_s:
        err = page.evaluate("""() => {
            const eb = document.getElementById('errbox');
            if (eb && getComputedStyle(eb).display !== 'none') return eb.textContent;
            return '';
        }""")
        if err:
            raise RuntimeError(f"Loader error: {err}")
        gone = page.evaluate("() => !document.getElementById('loader')")
        if gone:
            return time.time() - t0
        time.sleep(0.5)
    raise TimeoutError("Timed out waiting for Web game loader to finish")

def run_suite(url: str, prefix: str = "web", mobile_only: bool = False):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            executable_path=r"C:\Program Files\Google\Chrome\Application\chrome.exe",
            headless=True,
            args=[
                "--headless=new",
                "--use-gl=angle",
                "--use-angle=swiftshader",
                "--enable-unsafe-swiftshader",
                "--ignore-gpu-blocklist",
            ],
        )
        if not mobile_only:
            # 1) Desktop 1280x720
            ctx = browser.new_context(viewport={"width": 1280, "height": 720})
            page = ctx.new_page()
            logs = []
            errs = []
            page.on("console", lambda m: logs.append(f"[{m.type}] {m.text}"))
            page.on("pageerror", lambda e: errs.append(str(e)))
            page.goto(url, wait_until="domcontentloaded")
            time.sleep(0.6)
            if page.evaluate("() => !!document.getElementById('loader')"):
                page.screenshot(path=str(OUT / f"{prefix}_loader.jpg"), type="jpeg", quality=88)
            elapsed = wait_game_ready(page, timeout_s=120)
            print(f"DESKTOP_READY in {elapsed:.1f}s")
            time.sleep(3.5)
            page.screenshot(path=str(OUT / f"{prefix}_desktop_menu.jpg"), type="jpeg", quality=90)
            page.keyboard.press("Enter")
            time.sleep(2.0)
            page.screenshot(path=str(OUT / f"{prefix}_desktop_hub.jpg"), type="jpeg", quality=90)
            page.keyboard.press("Enter")
            time.sleep(2.5)
            page.screenshot(path=str(OUT / f"{prefix}_desktop_drive.jpg"), type="jpeg", quality=90)
            page.keyboard.press("Escape")
            time.sleep(1.5)
            page.screenshot(path=str(OUT / f"{prefix}_desktop_pause.jpg"), type="jpeg", quality=88)
            print("DESKTOP_CONSOLE_TAIL:")
            for line in logs[-25:]:
                print(" ", line)
            print("DESKTOP_PAGE_ERRORS:", errs)
            ctx.close()

        # 2) Mobile Landscape 844x390 (touch + mobile UA)
        mctx = browser.new_context(
            viewport={"width": 844, "height": 390},
            has_touch=True,
            is_mobile=True,
            user_agent="Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36",
        )
        mpage = mctx.new_page()
        merrs = []
        mpage.on("pageerror", lambda e: merrs.append(str(e)))
        mpage.goto(url, wait_until="domcontentloaded")
        elapsed_m = wait_game_ready(mpage, timeout_s=120)
        print(f"MOBILE_LANDSCAPE_READY in {elapsed_m:.1f}s")
        time.sleep(3.0)
        mpage.screenshot(path=str(OUT / f"{prefix}_mobile_menu.jpg"), type="jpeg", quality=88)
        mpage.keyboard.press("Enter")
        time.sleep(1.8)
        mpage.keyboard.press("Enter")
        time.sleep(2.8)
        mpage.screenshot(path=str(OUT / f"{prefix}_mobile_drive.jpg"), type="jpeg", quality=90)
        # 3) Rotate to Portrait 390x844 and verify landscape prompt!
        mpage.set_viewport_size({"width": 390, "height": 844})
        time.sleep(1.8)
        mpage.screenshot(path=str(OUT / f"{prefix}_mobile_portrait.jpg"), type="jpeg", quality=88)
        print("MOBILE_PAGE_ERRORS:", merrs)
        mctx.close()
        browser.close()

if __name__ == "__main__":
    args = sys.argv[1:]
    mob = "--mobile-only" in args
    args = [a for a in args if a != "--mobile-only"]
    if len(args) > 0:
        run_suite(args[0], args[1] if len(args) > 1 else "live", mobile_only=mob)
    else:
        httpd, u = start_server()
        try:
            run_suite(u, "web_v2", mobile_only=mob)
        finally:
            httpd.shutdown()
