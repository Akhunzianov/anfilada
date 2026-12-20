"""Loopback-only offline test harness for a guest Flutter web release."""

import argparse
import hashlib
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from mimetypes import guess_type
from pathlib import Path
from urllib.parse import unquote, urlsplit

PAGE = """<!doctype html><html lang="ru"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Анфилада · проверка без сервера</title>
<style>
body{margin:0;background:#112722;color:#ffdf91;font:14px system-ui;
height:100dvh;display:flex;flex-direction:column;text-align:center}
div{padding:7px}iframe{flex:1;min-height:0;border:0;width:100%}
</style>
<div>JS <code>BUILD_ID</code> · <span id="host">Проверка…</span> · <span id="cache">Загрузка…</span></div>
<script>
async function probe(){
  let ok=false;
  try {ok=(await fetch('/ping',{cache:'no-store'})).ok;}catch{}
  document.querySelector('#host').textContent=ok?'Сервер доступен':'Сервер недоступен';
}
probe();setInterval(probe,2000);
async function start(){
  const status=document.querySelector('#cache');
  if(!navigator.serviceWorker.controller){
    await navigator.serviceWorker.register('/offline.js');
    await navigator.serviceWorker.ready;
    location.reload();
    return;
  }
  status.textContent='Из кэша';
  const frame=document.createElement('iframe');
  frame.title='Анфилада';
  frame.src='/index.html';
  document.body.append(frame);
}
start().catch(()=>document.querySelector('#cache').textContent='Ошибка кэша');
</script></html>"""

WORKER = """
const name='anfilada-demo-BUILD_ID';
self.addEventListener('install', e=>e.waitUntil((async()=>{
  const cache=await caches.open(name);
  await cache.addAll(FILES);
  await self.skipWaiting();
})()));
self.addEventListener('activate', e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e=>{
  const url=new URL(e.request.url);
  if(url.origin===location.origin && url.pathname==='/ping')return;
  e.respondWith((async()=>{
    if(url.origin!==location.origin || e.request.method!=='GET')return Response.error();
    const cache=await caches.open(name);
    return await cache.match(url.pathname) || Response.error();
  })());
});
"""


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path("app/build/web"))
    parser.add_argument("--port", type=int, default=8126)
    args = parser.parse_args()
    root = args.root.resolve()
    if not (root / "main.dart.js").is_file() or not (root / "index.html").is_file():
        parser.error("Expected a Flutter web build under --root")
    files = {}
    for path in root.rglob("*"):
        if not path.is_file() or not path.resolve().is_relative_to(root):
            continue
        rel = path.relative_to(root)
        if any(part.startswith(".") for part in rel.parts):
            continue
        if path.name == "flutter_service_worker.js" or path.suffix in {
            ".md",
            ".symbols",
            ".map",
        }:
            continue
        files["/" + rel.as_posix()] = path.read_bytes()
    if b'"useLocalCanvasKit":true' not in files.get("/flutter_bootstrap.js", b""):
        parser.error("Build with --no-web-resources-cdn first")
    digest = hashlib.sha256(files["/main.dart.js"]).hexdigest()
    # Flutter's default worker unregisters itself. Only the test wrapper installs a worker.
    loader = files["/flutter_bootstrap.js"]
    if loader.count(b"_flutter.loader.load({") != 1:
        parser.error("Unsupported Flutter loader. Use Flutter 3.50.0")
    files["/flutter_bootstrap.js"] = (
        loader.split(b"_flutter.loader.load({")[0] + b"_flutter.loader.load();"
    )
    files["/"] = PAGE.replace("BUILD_ID", digest[:10]).encode()
    files["/offline.js"] = (
        WORKER.replace("BUILD_ID", digest)
        .replace("FILES", json.dumps(sorted(files)))
        .encode()
    )
    files["/ping"] = b"ok"

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            key = unquote(urlsplit(self.path).path)
            if key not in files:
                self.send_error(404)
                return
            self.send_response(200)
            self.send_header(
                "Content-Type",
                guess_type(key or "/")[0]
                or ("text/html" if key == "/" else "application/octet-stream"),
            )
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(files[key])))
            self.end_headers()
            self.wfile.write(files[key])

    with ThreadingHTTPServer(("127.0.0.1", args.port), Handler) as server:
        print(
            f"http://127.0.0.1:{args.port}/  main.dart.js SHA256 {digest}", flush=True
        )
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
