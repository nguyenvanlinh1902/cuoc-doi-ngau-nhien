"""Máy chủ thử cho bản web: gửi bản nén sẵn (.br / .gz) nếu trình duyệt nhận, cho phép tải song song."""
import os, sys
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):
        super().__init__(*a, directory=ROOT, **k)

    def send_head(self):
        path = self.translate_path(self.path.split("?")[0])
        accept = self.headers.get("Accept-Encoding", "")
        for ext, enc in ((".br", "br"), (".gz", "gzip")):
            if enc in accept and os.path.isfile(path + ext):
                f = open(path + ext, "rb")
                self.send_response(200)
                self.send_header("Content-Type", self.guess_type(path))
                self.send_header("Content-Encoding", enc)
                self.send_header("Content-Length", str(os.fstat(f.fileno()).st_size))
                self.send_header("Vary", "Accept-Encoding")
                self.send_header("Cache-Control", "public, max-age=3600")
                self.end_headers()
                return f
        return super().send_head()


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8060
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
