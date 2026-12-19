#!/bin/bash
# Baut den Web-Export nach docs/ (GitHub Pages). Aufruf: tools/build_web.sh
#   docs/index.*     Variante mit Threads (Desktop-Browser)
#   docs/nt/index.*  Variante ohne Threads (iPad/iPhone und als Rueckfall), teilt sich docs/index.pck
set -e
cd "$(dirname "$0")/.."
python3 tools/credits.py
mkdir -p docs docs/nt
touch docs/.gdignore docs/.nojekyll
godot --headless --path . --export-release "Web" docs/index.html 2>&1 | grep -i -E "error|warning" || true
TMP=$(mktemp -d)
godot --headless --path . --export-release "WebNT" "$TMP/index.html" 2>&1 | grep -i -E "error|warning" || true
cp "$TMP/index.js" "$TMP/index.wasm" "$TMP/index.audio.worklet.js" "$TMP/index.audio.position.worklet.js" docs/nt/
cmp -s "$TMP/index.pck" docs/index.pck && echo "pck identisch" || echo "HINWEIS: pck der beiden Varianten unterscheidet sich ($(stat -c %s "$TMP/index.pck") / $(stat -c %s docs/index.pck) Bytes)"
rm -rf "$TMP"
NT=$(stat -c %s docs/nt/index.wasm)
sed -i "s|const NT_WASM_SIZE = 0; /\*NT_WASM_SIZE\*/|const NT_WASM_SIZE = $NT;|" docs/index.html
grep -q "const NT_WASM_SIZE = $NT;" docs/index.html
# Service Worker: neue Fassung sofort uebernehmen und offene Seiten einmal neu laden,
# sonst sehen Besucher nach einem Update weiter die alte, zwischengespeicherte Fassung.
cat >> docs/index.service.worker.js <<'JS'

// --- Zusatz: Updates sofort aktivieren ---
let hadOldCache = false;
self.addEventListener('install', (event) => {
	event.waitUntil(caches.keys().then((keys) => {
		hadOldCache = keys.some((k) => k.startsWith(CACHE_PREFIX) && k !== CACHE_NAME);
	}).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (event) => {
	event.waitUntil(self.clients.claim().then(() => {
		if (!hadOldCache) { return null; }
		return self.clients.matchAll({ type: 'window' }).then((cs) => { cs.forEach((c) => { c.navigate(c.url).catch(() => {}); }); });
	}));
});
JS
cp web/credits.html docs/credits.html
ls -la docs/index.html docs/index.pck docs/index.wasm docs/nt/
