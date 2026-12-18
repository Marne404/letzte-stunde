// Browser-Test des Web-Builds: node tools/webtest.js <url> <ausgabe-prefix> [sekunden] [engine]
// Laedt die Seite, klickt "Starten", macht Bildschirmfotos und sammelt Konsolenmeldungen.
const pw = require('playwright');
(async () => {
  const [url, out, secs = '25', eng = 'chromium'] = process.argv.slice(2);
  const opts = eng === 'chromium' ? { executablePath: process.env.PW_EXE, args: ['--no-sandbox', '--ignore-gpu-blocklist', '--use-angle=gl', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'] } : {};
  const b = await pw[eng].launch(opts);
  const p = await b.newPage({ viewport: { width: 1280, height: 720 } });
  const logs = [];
  p.on('console', (m) => logs.push('[' + m.type() + '] ' + m.text()));
  p.on('pageerror', (e) => logs.push('[pageerror] ' + e.message));
  await p.goto(url, { waitUntil: 'load', timeout: 60000 });
  const t0 = Date.now();
  let started = false;
  for (let i = 0; i < 240; i++) {
    await p.waitForTimeout(500);
    const txt = await p.evaluate(() => { const g = document.getElementById('go'); return g ? g.textContent : 'GONE'; }).catch(() => 'NAV');
    if (txt === 'GONE') { started = true; break; }
    if (txt.startsWith('Klicken')) { await p.mouse.click(640, 400).catch(() => {}); }
    if (txt.startsWith('Das Spiel kann')) { break; }
  }
  console.log('started=' + started + ' after ' + ((Date.now() - t0) / 1000).toFixed(1) + 's isolated=' + await p.evaluate(() => self.crossOriginIsolated));
  const n = parseInt(secs, 10);
  const steps = (process.env.STEPS || '').split(';').filter(Boolean);   // z. B. "5:key:e;12:shot:a"
  const at = steps.map((s) => { const [t, k, v] = s.split(':'); return { t: parseFloat(t), k, v, done: false }; });
  const t1 = Date.now();
  while ((Date.now() - t1) / 1000 < n) {
    const el = (Date.now() - t1) / 1000;
    for (const s of at) {
      if (!s.done && el >= s.t) {
        s.done = true;
        if (s.k === 'key') { await p.keyboard.press(s.v); }
        if (s.k === 'down') { await p.keyboard.down(s.v); }
        if (s.k === 'up') { await p.keyboard.up(s.v); }
        if (s.k === 'click') { await p.mouse.click(640, 360); }
        if (s.k === 'shot') { await p.screenshot({ path: out + '_' + s.v + '.png' }); }
      }
    }
    await p.waitForTimeout(100);
  }
  await p.screenshot({ path: out + '_end.png' });
  const seen = {};
  for (const l of logs) { const k = l.slice(0, 600); seen[k] = (seen[k] || 0) + 1; }
  Object.entries(seen).slice(0, 60).forEach(([k, c]) => console.log((c > 1 ? c + 'x ' : '') + k));
  await b.close();
})().catch((e) => { console.error('FAIL', e.message); process.exit(1); });
