#!/usr/bin/env python3
"""Laedt kostenlose itch.io-Assets ohne Konto.
   tools/itch.py list <url>            -> zeigt Dateien
   tools/itch.py get <url> <zielordner> [filter] -> laedt (alle oder die mit Filter im Namen)"""
import sys, re, os, json, html, urllib.request, urllib.parse, http.cookiejar

UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36"

class Itch:
    def __init__(self, url):
        self.url = url.rstrip("/")
        self.cj = http.cookiejar.CookieJar()
        self.op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(self.cj))
        self.op.addheaders = [("User-Agent", UA)]
        self.page = self.op.open(self.url, timeout=40).read().decode("utf8", "replace")
        m = re.search(r'name="csrf_token" value="([^"]+)"', self.page)
        self.csrf = m.group(1) if m else ""
        self.key = None

    def post(self, url):
        data = urllib.parse.urlencode({"csrf_token": self.csrf}).encode()
        req = urllib.request.Request(url, data=data, headers={"User-Agent": UA, "X-Requested-With": "XMLHttpRequest", "Referer": self.url})
        return json.loads(self.op.open(req, timeout=40).read().decode())

    def uploads(self):
        page = self.page
        if 'data-upload_id' not in page:
            try:
                r = self.post(self.url + "/download_url")
            except Exception as e:
                return [], "download_url: %s" % e
            if "url" not in r:
                return [], str(r)
            self.dl_url = r["url"]
            m = re.search(r"/download/([^/?]+)", self.dl_url)
            self.key = m.group(1) if m else None
            page = self.op.open(self.dl_url, timeout=40).read().decode("utf8", "replace")
        out = []
        for m in re.finditer(r'data-upload_id="(\d+)"', page):
            uid = m.group(1)
            seg = page[m.end(): m.end() + 1500]
            n = re.search(r'class="name" title="([^"]*)"', seg)
            s = re.search(r'class="file_size"><span>([^<]*)<', seg)
            out.append((uid, html.unescape(n.group(1)) if n else "?", s.group(1) if s else "?"))
        seen = set(); res = []
        for u in out:
            if u[0] not in seen:
                seen.add(u[0]); res.append(u)
        return res, ""

    def fetch(self, uid, dest):
        q = "?source=game_download"
        r = self.post(self.url + "/file/" + uid + q)
        if "url" not in r:
            raise RuntimeError(str(r))
        req = urllib.request.Request(r["url"], headers={"User-Agent": UA})
        with self.op.open(req, timeout=300) as resp, open(dest, "wb") as f:
            while True:
                b = resp.read(1 << 16)
                if not b: break
                f.write(b)

if __name__ == "__main__":
    cmd, url = sys.argv[1], sys.argv[2]
    it = Itch(url)
    ups, err = it.uploads()
    if cmd == "list":
        price = re.search(r'itemprop="price" content="([^"]+)"', it.page)
        lic = re.search(r'License</td><td>(.*?)</td>', it.page)
        print(url, "| preis:", price.group(1) if price else "-", "| lizenz:", re.sub("<[^>]+>", "", lic.group(1)) if lic else "-", "|", err)
        for u in ups: print("   ", u)
    else:
        dest = sys.argv[3]; flt = sys.argv[4] if len(sys.argv) > 4 else ""
        os.makedirs(dest, exist_ok=True)
        for uid, name, size in ups:
            if flt and flt.lower() not in name.lower(): continue
            p = os.path.join(dest, re.sub(r"[^\w.\-]+", "_", name))
            if not os.path.exists(p):
                try:
                    it.fetch(uid, p); print("ok", p, os.path.getsize(p))
                except Exception as e:
                    print("FEHLER", name, e)
