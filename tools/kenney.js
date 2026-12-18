// Laedt Kenney-Pakete (CC0) mit einem echten Browser: Download-Knopf druecken, Datei abfangen.
const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.PW_EXE, args: ['--no-sandbox'] });
  const ctx = await b.newContext({ acceptDownloads: true });
  const p = await ctx.newPage();
  for (const a of process.argv.slice(2)) {
    try {
      await p.goto('https://kenney.nl/assets/' + a, { waitUntil: 'domcontentloaded', timeout: 45000 });
      await p.waitForTimeout(1500);
      const el = await p.$('[data-download-id]');
      const id = el ? await el.getAttribute('data-download-id') : null;
      const [dl] = await Promise.all([
        p.waitForEvent('download', { timeout: 60000 }),
        p.evaluate(() => { const e = document.querySelector('[data-download-id]'); if (e) e.click(); }),
      ]);
      const dest = 'dl/kenney/' + a + '.zip';
      await dl.saveAs(dest);
      console.log(a, 'ok', dest, id);
    } catch (e) { console.log(a, 'FEHLER', e.message.split('\n')[0]); }
  }
  await b.close();
})();
