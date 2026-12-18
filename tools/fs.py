#!/usr/bin/env python3
"""freesound.org ohne Konto: Suche + HQ-Vorschau laden.
   fs.py s "<suche>" [n] [min_s] [max_s]     -> Trefferliste (CC0 zuerst nach Downloads)
   fs.py g <id> <zielname>                     -> laedt HQ-Vorschau nach dl/fs/<zielname>.mp3"""
import sys, re, os, html, urllib.request, urllib.parse
UA = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) Chrome/126.0"}
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def search(q, n=8, lo=0.0, hi=9999.0, cc0=True):
    f = 'duration:[%s TO %s]' % (lo, hi)
    if cc0: f += ' license:"Creative Commons 0"'
    url = "https://freesound.org/search/?" + urllib.parse.urlencode({"q": q, "f": f, "s": "Downloads (most first)"})
    t = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read().decode("utf8", "replace")
    out = []
    for blk in t.split('class="bw-player"')[1:]:
        g = lambda k: (re.search(r'data-%s="([^"]*)"' % k, blk) or [None, ""])[1]
        sid = g("sound-id"); mp3 = g("mp3"); dur = g("duration"); title = html.unescape(g("title"))
        if not sid or any(o[0] == sid for o in out): continue
        out.append((sid, float(dur or 0), title, mp3))
        if len(out) >= n: break
    return out

def get(sid_or_url, name):
    dest = os.path.join(ROOT, "dl", "fs", name + ".mp3")
    if os.path.exists(dest): return dest
    url = sid_or_url
    if not url.startswith("http"):
        t = urllib.request.urlopen(urllib.request.Request("https://freesound.org/s/%s/" % sid_or_url, headers=UA), timeout=30).read().decode("utf8", "replace")
        m = re.search(r'(https://cdn\.freesound\.org/previews/[^"\']+?)-(?:lq|hq)\.mp3', t)
        url = m.group(1) + "-hq.mp3"
    url = url.replace("-lq.mp3", "-hq.mp3")
    data = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60).read()
    open(dest, "wb").write(data)
    return dest

if __name__ == "__main__":
    if sys.argv[1] == "s":
        q = sys.argv[2]; n = int(sys.argv[3]) if len(sys.argv) > 3 else 8
        lo = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0; hi = float(sys.argv[5]) if len(sys.argv) > 5 else 9999.0
        res = search(q, n, lo, hi)
        if len(res) < 3: res += [r for r in search(q, n, lo, hi, cc0=False) if r not in res]
        print("##", q)
        for sid, dur, title, mp3 in res: print("  %-8s %6.1fs  %s" % (sid, dur, title[:70]))
    else:
        print(get(sys.argv[2], sys.argv[3]))
