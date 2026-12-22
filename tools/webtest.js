// Browser-Test des Web-Builds: node tools/webtest.js <url> <ausgabe-prefix> [sekunden] [engine]
// Laedt die Seite, klickt "Starten", macht Bildschirmfotos und sammelt Konsolenmeldungen.
const pw = require('playwright');
(async () => {
  const [url, out, secs = '25', eng = 'chromium'] = process.argv.slice(2);
  const opts = eng === 'chromium' ? { executablePath: process.env.PW_EXE, args: ['--no-sandbox', '--ignore-gpu-blocklist', '--enable-gpu', '--use-angle=' + (process.env.ANGLE || 'gl'), '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'] } : {};
  const b = await pw[eng].launch(opts);
  // DEVICE=ipad: wie ein iPad im Querformat (Touch, iPad-Kennung) -> Seite waehlt die Variante ohne Threads
  const ctxOpts = process.env.DEVICE === 'ipad' ? Object.assign({}, pw.devices['iPad Pro 11 landscape']) : { viewport: { width: 1280, height: 720 } };
  const ctx = await b.newContext(ctxOpts);
  const p = await ctx.newPage();
  await p.addInitScript(() => { let n = 0, t = performance.now(); window.__fps = 0; const f = () => { n++; const q = performance.now(); if (q - t > 2000) { window.__fps = n * 1000 / (q - t); n = 0; t = q; } requestAnimationFrame(f); }; requestAnimationFrame(f); });
  const cdp = eng === 'chromium' ? await ctx.newCDPSession(p) : null;
  const touchEv = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts.map((q, i) => ({ x: q[0], y: q[1], id: i })) });
  const xy = (v) => v.split(',').map(Number);
  const logs = []; const T00 = Date.now();
  p.on('console', (m) => { logs.push('[' + m.type() + '] ' + m.text()); if (process.env.LIVE) { console.log(((Date.now() - T00) / 1000).toFixed(1) + ' ' + m.text().slice(0, 300)); } });
  p.on('crash', () => console.log('SEITE ABGESTUERZT'));
  p.on('pageerror', (e) => logs.push('[pageerror] ' + e.message));
  await p.goto(url, { waitUntil: 'load', timeout: 60000 });
  const t0 = Date.now();
  let started = false;
  for (let i = 0; i < 240; i++) {
    await p.waitForTimeout(500);
    const txt = await p.evaluate(() => { const g = document.getElementById('go'); return g ? g.textContent : 'GONE'; }).catch(() => 'NAV');
    if (txt === 'GONE') { started = true; break; }
    if (txt.startsWith('Klicken')) { await p.mouse.click(640, 400).catch(() => {}); }
    if (txt.startsWith('Tippen')) { await p.touchscreen.tap(600, 400).catch(() => {}); }
    if (txt.startsWith('Das Spiel kann')) { break; }
  }
  console.log('mode=' + await p.evaluate(() => performance.getEntriesByType('resource').some((r) => r.name.includes('/nt/index.wasm')) ? 'nt' : 'mt') + ' viewport=' + JSON.stringify(p.viewportSize()));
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
        if (s.k === 'tap') { const [x, y] = xy(s.v); await p.touchscreen.tap(x, y); }
        if (s.k === 'tdown') { await touchEv('touchStart', [xy(s.v)]); }
        if (s.k === 'tup') { await touchEv('touchEnd', []); }
        if (s.k === 'drag') {   // Finger aufsetzen, ziehen, halten (ms), loslassen: drag:x1,y1,x2,y2,ms
          const [x1, y1, x2, y2, ms] = xy(s.v);
          await touchEv('touchStart', [[x1, y1]]);
          for (let i = 1; i <= 6; i++) { await touchEv('touchMove', [[x1 + (x2 - x1) * i / 6, y1 + (y2 - y1) * i / 6]]); await p.waitForTimeout(25); }
          await p.waitForTimeout(ms);
          await p.screenshot({ path: out + '_drag.png' });
          await touchEv('touchEnd', []);
        }
        if (s.k === 'duo') {   // zwei Finger: links Knueppel halten (wackelt leicht), rechts wischen: duo:jx,jy,x1,y1,x2,y2
          const [jx, jy, x1, y1, x2, y2] = xy(s.v);
          await touchEv('touchStart', [[jx, jy]]);
          await touchEv('touchMove', [[jx, jy - 90]]);
          await p.waitForTimeout(300);
          await touchEv('touchStart', [[jx, jy - 90], [x1, y1]]);
          for (let i = 1; i <= 24; i++) {
            const w = (i % 3 === 0) ? 3 : 0;   // der Laufdaumen bewegt sich nur manchmal ein wenig
            await touchEv('touchMove', [[jx + w, jy - 90], [x1 + (x2 - x1) * i / 24, y1 + (y2 - y1) * i / 24]]);
            await p.waitForTimeout(25);
          }
          await touchEv('touchEnd', [[jx, jy - 90]]);
          await p.waitForTimeout(100);
          await touchEv('touchEnd', []);
        }
        if (s.k === 'swipe') {
          const [x1, y1, x2, y2] = xy(s.v);
          await touchEv('touchStart', [[x1, y1]]);
          for (let i = 1; i <= 12; i++) { await touchEv('touchMove', [[x1 + (x2 - x1) * i / 12, y1 + (y2 - y1) * i / 12]]); await p.waitForTimeout(25); }
          await touchEv('touchEnd', []);
        }
        if (s.k === 'shot') { console.log('bild ' + s.v + ' bei ' + el.toFixed(1) + ' fps ' + (await p.evaluate(() => window.__fps)).toFixed(0)); await p.screenshot({ path: out + '_' + s.v + '.png', timeout: 90000 }).catch((e) => console.log('kein Bild ' + s.v)); }
      }
    }
    await p.waitForTimeout(100);
  }
  await p.screenshot({ path: out + '_end.png', timeout: 90000 }).catch(() => console.log('kein Endbild'));
  const seen = {};
  for (const l of logs) { const k = l.slice(0, 600); seen[k] = (seen[k] || 0) + 1; }
  Object.entries(seen).slice(0, 60).forEach(([k, c]) => console.log((c > 1 ? c + 'x ' : '') + k));
  await b.close();
})().catch((e) => { console.error('FAIL', e.message); process.exit(1); });
