"""Capture the actual Flutter web build at mobile dimensions.
Requires playwright in a development-only Python environment and a served web build.
Usage: python tool/capture_screenshots.py --theme light
"""
import asyncio
import argparse
from functools import partial
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from threading import Thread
import json
from pathlib import Path
from urllib.parse import urlencode
from playwright.async_api import async_playwright

SCREENS = {
    'wallet': '/',
    'profile': '/profile',
    'verification': '/verification',
    'verification-tier1-sample': '/previews/overview',
    'tiers': '/verification/tiers',
    'funding': '/fund',
    'bvn-form': '/previews/bvn/form',
    'bvn-processing': '/previews/bvn/processing',
    'bvn-success': '/previews/bvn/success',
    'bvn-failed': '/previews/bvn/failed',
    'nin-form': '/previews/nin/form',
    'nin-processing': '/previews/nin/processing',
    'nin-success': '/previews/nin/success',
    'nin-failed': '/previews/nin/failed',
    'review-pending': '/previews/bvn/pending',
    'review-rejected': '/previews/bvn/rejected',
    'face-introduction': '/previews/face/introduction',
    'camera-permission': '/previews/face/permission',
    'face-positioning': '/previews/face/positioning',
    'liveness-capture': '/previews/face/capture',
    'face-processing': '/previews/face/processing',
    'face-success': '/previews/face/success',
    'face-failed': '/previews/face/failed',
    'camera-denied': '/previews/face/denied',
}

async def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--base', help='Existing server URL; otherwise serve build/web automatically')
    parser.add_argument('--theme', choices=['light', 'dark'])
    args = parser.parse_args()
    server = None
    if args.base:
        base = args.base
    else:
        class QuietHandler(SimpleHTTPRequestHandler):
            def log_message(self, *args): pass
        server = ThreadingHTTPServer(('127.0.0.1', 0), partial(QuietHandler, directory=str(Path('build/web').resolve())))
        Thread(target=server.serve_forever, daemon=True).start()
        base = f'http://127.0.0.1:{server.server_port}'
    output = Path('screenshots'); output.mkdir(exist_ok=True)
    errors = []
    manifest = []
    async with async_playwright() as p:
        browser = await p.chromium.launch(executable_path='/usr/bin/google-chrome', headless=True,
            args=['--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader'])
        context = await browser.new_context(viewport={'width': 390, 'height': 844}, device_scale_factor=2, service_workers='block',
            reduced_motion='reduce')
        page = await context.new_page()
        page.on('pageerror', lambda e: errors.append(str(e)))
        for theme in ([args.theme] if args.theme else ['light', 'dark']):
            for name, route in SCREENS.items():
                url = base + '/?' + urlencode({'screen': route, 'theme': theme})
                await page.goto(url, wait_until='networkidle')
                await page.wait_for_selector('flutter-view', state='attached')
                await page.wait_for_timeout(650)
                path = output / f'{name}-{theme}.png'
                await page.screenshot(path=str(path))
                manifest.append({'screen': name, 'route': route, 'theme': theme, 'viewport': '390x844 @2x', 'file': str(path)})
                print(path, flush=True)
        await browser.close()
    if server: server.shutdown()
    prior_path = output / 'manifest.json'
    prior = json.loads(prior_path.read_text())['captures'] if prior_path.exists() else []
    current_files = {c['file'] for c in manifest}
    manifest = [c for c in prior if c['file'] not in current_files] + manifest
    prior_path.write_text(json.dumps({'captures': manifest, 'browser_errors': errors}, indent=2) + '\n')
    if errors:
        raise RuntimeError(errors)

if __name__ == '__main__':
    asyncio.run(main())
