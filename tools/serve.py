#!/usr/bin/env python3
"""Lokaler Testserver wie GitHub Pages: tools/serve.py [port]  ->  http://localhost:<port>/letzte-stunde/
   (ohne COOP/COEP-Header, damit der Service-Worker-Weg wie auf Pages geprueft wird)"""
import sys, os, http.server, functools
ROOT = os.environ.get("SERVE_ROOT") or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")
class H(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        p = path.split("?")[0].split("#")[0]
        if p.startswith("/letzte-stunde"):
            p = p[len("/letzte-stunde"):] or "/"
        return super().translate_path(p)
    def log_message(self, *a): pass
H.extensions_map.update({".wasm": "application/wasm", ".pck": "application/octet-stream"})
port = int(sys.argv[1]) if len(sys.argv) > 1 else 8377
http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(H, directory=ROOT)).serve_forever()
