import os
from http.server import BaseHTTPRequestHandler, HTTPServer

# Settings come from environment variables (not hard-coded)
HOST = os.environ.get("APP_HOST", "127.0.0.1")
PORT = int(os.environ.get("APP_PORT", "5000"))
APP_DIR = os.path.dirname(os.path.abspath(__file__))

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            body, ctype = b"OK", "text/plain"
        elif self.path in ("/", "/index.html"):
            with open(os.path.join(APP_DIR, "index.html"), "rb") as f:
                body = f.read()
            ctype = "text/html"
        else:
            self.send_response(404)
            self.end_headers()
            return
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.end_headers()
        self.wfile.write(body)

if __name__ == "__main__":
    print(f"Listening on {HOST}:{PORT}")
    HTTPServer((HOST, PORT), Handler).serve_forever()
