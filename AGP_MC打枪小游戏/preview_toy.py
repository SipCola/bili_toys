"""Serve the packaged Toy locally on loopback, without exposing project files."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from zipfile import ZipFile
import mimetypes
import webbrowser

archive = Path(__file__).resolve().parent / "release/BlockGunner-Toy.zip"
with ZipFile(archive) as z:
    files = {name: z.read(name) for name in z.namelist()}

class Preview(BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.partition("?")[0]
        if not path.startswith("/toy/"):
            self.send_error(404)
            return
        name = path[5:] or "index.html"
        if name not in files:
            self.send_error(404)
            return
        types = {".wasm":"application/wasm", ".js":"text/javascript", ".css":"text/css"}
        self.send_response(200)
        self.send_header("Content-Type", types.get(Path(name).suffix) or mimetypes.guess_type(name)[0] or "application/octet-stream")
        self.send_header("Content-Length", str(len(files[name])))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(files[name])

if __name__ == "__main__":
    with ThreadingHTTPServer(("127.0.0.1", 8765), Preview) as server:
        url = "http://127.0.0.1:8765/toy/"
        print(url, "关闭窗口或按 Ctrl+C 停止预览")
        webbrowser.open(url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
