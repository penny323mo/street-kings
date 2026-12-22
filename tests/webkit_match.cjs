// Plays a whole match by touch events in Playwright's desktop WebKit at iPhone size. This is NOT an iPhone and proves nothing about its speed.
// usage: node tests/webkit_match.cjs "145:208:1500" [out folder]   serve the site on http://localhost:8766 first (or set SITE). Look at g*.png for the result screen; exit 1 on a console error or if the game does not start.
const OUT = process.argv[3] || require('os').tmpdir();
const fs = require('fs'), path = require('path'), os = require('os');
const base = os.homedir() + '/.npm/_npx'; let core;
for (const d of fs.readdirSync(base)) { const p = `${base}/${d}/node_modules/playwright-core`; try { const b = JSON.parse(fs.readFileSync(p + '/browsers.json')).browsers.find(x => x.name === 'webkit'); console.log(d, 'webkit', b.revision); if (b.revision === '2388') core = p; } catch {} }
(async () => {
  if (!core) return console.log('no matching version');
  const { webkit } = require(core); const b = await webkit.launch(); const c = await b.newContext({ viewport: { width: 844, height: 390 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true });
  const p = await c.newPage(); const errs = []; p.on('console', m => { if (['error', 'warning'].includes(m.type())) errs.push(m.type() + ' ' + m.text().slice(0, 160)); }); p.on('pageerror', e => errs.push('PAGE ' + e.message));
  const t0 = Date.now(); await p.goto(process.env.SITE || 'http://localhost:8766/'); await p.waitForURL(/\/b\/[0-9a-f]{16}\//);
  try { await p.waitForFunction(() => getComputedStyle(document.getElementById('cover')).display === 'none', null, { timeout: 60000 }); } catch (e) { process.exitCode = 1; console.log('NOT STARTED', await p.locator('#msg').textContent()); }
  console.log('load', Date.now() - t0); await p.waitForTimeout(2500); await p.screenshot({ path: OUT + '/wk1.png' });
  const fps = () => p.evaluate(() => new Promise(r => { let n = 0; const s = performance.now(); const f = () => { n++; const d = performance.now() - s; d > 3000 ? r(+(n * 1000 / d).toFixed(1)) : requestAnimationFrame(f); }; requestAnimationFrame(f); }));
  await p.touchscreen.tap(422, 200); await p.waitForTimeout(1500); await p.screenshot({ path: OUT + '/wk2.png' }); console.log('fps', await fps());
  if (process.argv[2]) for (const s of process.argv[2].split(',')) { const [x, y, w] = s.split(':').map(Number); await p.touchscreen.tap(x, y); await p.waitForTimeout(w || 1200); }
  const T = (type, l, ch) => p.evaluate(([type, l, ch]) => { const c = document.getElementById('canvas'); const mk = ([id, x, y]) => ({ identifier: id, target: c, clientX: x, clientY: y, pageX: x, pageY: y }); const e = new Event(type, { bubbles: true, cancelable: true }); Object.defineProperty(e, 'touches', { value: l.map(mk) }); Object.defineProperty(e, 'targetTouches', { value: l.map(mk) }); Object.defineProperty(e, 'changedTouches', { value: ch.map(mk) }); c.dispatchEvent(e); }, [type, l, ch]);
  await p.touchscreen.tap(733, 361); await p.waitForTimeout(4200); await p.screenshot({ path: OUT + '/m0.png' });
  try {
    await T('touchstart', [[1, 120, 300]], [[1, 120, 300]]); await T('touchmove', [[1, 122, 262]], [[1, 122, 262]]); await p.waitForTimeout(900); await p.screenshot({ path: OUT + '/m1.png' });
    await T('touchstart', [[1, 122, 262], [2, 797, 327]], [[2, 797, 327]]); await p.waitForTimeout(430); await p.screenshot({ path: OUT + '/m2.png' }); await T('touchend', [[1, 122, 262]], [[2, 797, 327]]); await T('touchend', [], [[1, 122, 262]]); await p.waitForTimeout(350); await p.screenshot({ path: OUT + '/m3.png' });
    for (let k = 0; k < 64; k++) { const x = 90 + 60 * ((k * 7) % 10) / 10, y = 265 + 60 * ((k * 3) % 10) / 10; await T('touchstart', [[1, 120, 300]], [[1, 120, 300]]); await T('touchmove', [[1, x, y]], [[1, x, y]]); await p.waitForTimeout(2200); await T('touchstart', [[1, x, y], [2, 797, 327]], [[2, 797, 327]]); await p.waitForTimeout(500); await T('touchend', [[1, x, y]], [[2, 797, 327]]); await T('touchend', [], [[1, x, y]]); await p.waitForTimeout(1700); if (k % 8 === 7) await p.screenshot({ path: OUT + '/g' + (k >> 3) + '.png' }); }
    await p.screenshot({ path: OUT + '/g4.png' });
  } catch (e) { console.log('touch', e.message.slice(0, 200)); }
  await p.screenshot({ path: OUT + '/wk3.png' }); console.log('fps', await fps(), errs.slice(0, 8)); await b.close(); if (errs.some(e => !e.startsWith('warning'))) process.exitCode = 1;
})();
