"""Local review server for the World 2 art viewer (assets/_viewer/index.html).

    python scripts/viewer_server.py [--port 8771]

Serves the repo read-only on 127.0.0.1 and adds /api/assets: every GLB and preview PNG under
assets/ with its size and modified time, so the viewer can pick up new builds while they land.
It only reads files; it never writes, and it listens on localhost only.
"""

import argparse
import functools
import json
import os
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"


def listing():
    out = []
    for path in ASSETS.rglob("*.glb"):
        rel = path.relative_to(ROOT).as_posix()
        if "/_packs/" in rel or path.name.startswith("all_"):
            continue
        st = path.stat()
        out.append({"path": rel, "id": path.stem, "size": st.st_size, "mtime": st.st_mtime})
    previews = {}
    for path in ASSETS.rglob("*_front.png"):
        previews.setdefault(path.name[: -len("_front.png")], []).append(path.relative_to(ROOT).as_posix())
    effects = []
    for path in sorted((ASSETS / "effect" / "previews").glob("fx_*")):
        if path.suffix in (".gif", ".png"):
            effects.append({"path": path.relative_to(ROOT).as_posix(), "id": path.stem, "mtime": path.stat().st_mtime})
    return {"glbs": sorted(out, key=lambda x: x["path"]), "previews": previews, "effects": effects}


class Handler(SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.split("?")[0] == "/api/assets":
            body = json.dumps(listing()).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        super().do_GET()

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_POST(self):
        self.send_error(405)

    def log_message(self, *args):
        pass


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=int(os.environ.get("PORT", 8771)))
    a = ap.parse_args()
    server = ThreadingHTTPServer(("127.0.0.1", a.port), functools.partial(Handler, directory=str(ROOT)))
    print(f"viewer: http://127.0.0.1:{a.port}/assets/_viewer/index.html", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
