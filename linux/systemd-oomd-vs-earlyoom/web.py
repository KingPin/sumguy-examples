#!/usr/bin/env python3
"""Innocent bystander: holds 200 MB and reads part of it on every request."""
import http.server
data = bytearray(b"x" * (200 << 20))
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        sum(data[::4096]); self.send_response(200); self.end_headers(); self.wfile.write(b"ok")
    def log_message(self, *a): pass
http.server.HTTPServer(("127.0.0.1", 8099), H).serve_forever()
