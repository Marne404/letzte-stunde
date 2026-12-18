#!/usr/bin/env python3
"""Liest Titel, Autor und Lizenz aller in snd.py benutzten Freesound-IDs -> dl/fs_lic.json"""
import re, os, json, html, urllib.request, concurrent.futures as cf
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UA = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) Chrome/126.0"}
ids = sorted(set(re.findall(r'fs:(\d+)', open(os.path.join(ROOT, "tools", "snd.py")).read())))
def one(i):
    try:
        r = urllib.request.urlopen(urllib.request.Request("https://freesound.org/s/%s/" % i, headers=UA), timeout=40)
        t = r.read().decode("utf8", "replace"); url = r.geturl()
        m = re.search(r'/people/([^/]+)/sounds/', url)
        ti = re.search(r'<title>([^<]*)</title>', t)
        lic = re.search(r'creativecommons\.org/(licenses|publicdomain)/([a-z0-9-]+)/([0-9.]+)', t)
        return i, {"author": m.group(1) if m else "?", "title": html.unescape(ti.group(1)).strip() if ti else "?", "lic": (lic.group(2) + " " + lic.group(3)) if lic else "?", "url": url}
    except Exception as e:
        return i, {"err": str(e)}
with cf.ThreadPoolExecutor(6) as ex:
    out = dict(ex.map(one, ids))
json.dump(out, open(os.path.join(ROOT, "dl", "fs_lic.json"), "w"), indent=1)
from collections import Counter
print(len(out), Counter(v.get("lic", "ERR") for v in out.values()))
for i, v in out.items():
    if v.get("lic", "?") not in ("zero 1.0",): print(i, v)
