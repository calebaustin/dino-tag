"""A pretend GitHub for testing updates: python3 tools/fake_github.py, then --updatetest=folder."""
import hashlib, http.server, json, time
GAME = bytes(range(250)) * 20000
SUM = "sha256:" + hashlib.sha256(GAME).hexdigest()
AT = "http://127.0.0.1:47799/files/"
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        n = self.path.strip("/")
        if n.startswith("files/"):
            n = n[6:]
            self.send_response(200); self.send_header("Content-Length", str(len(GAME))); self.end_headers()
            try:
                if n == "damaged": self.wfile.write(GAME[:-1] + b"!")
                elif n == "cut": self.wfile.write(GAME[:900000])
                elif n == "slow":
                    for i in range(0, len(GAME), 250000): self.wfile.write(GAME[i:i + 250000]); time.sleep(.2)
                else: self.wfile.write(GAME)
            except OSError: pass
            return
        if n == "gone": self.send_error(404); return
        r = {"tag_name": "v1.6" if n == "old" else "v1.8", "assets": [{"name": a, "size": len(GAME), "digest": None if n == "nosum" else SUM,
             "browser_download_url": ("http://elsewhere.example/" if n == "elsewhere" else AT) + n} for a in ("DinoTag.apk", "DinoTag-Windows.exe")]}
        b = b"<html>not json" if n == "junk" else json.dumps(r).encode()
        self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
http.server.ThreadingHTTPServer(("127.0.0.1", 47799), H).serve_forever()
