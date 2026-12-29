// A whole match by touch, from the main menu to the result page and once more into the rematch (V1.0 goal G1, G2; UI-003), in Playwright's WebKit at iPhone size.
// This is NOT an iPhone. The thumbs know nothing of the match: they run about, pass and shoot. usage: node tests/full_match.cjs URL basketball|football OUT_FOLDER [minutes]     exit 1 if a step is not reached or the console has an error
const [URL_, SPORT, OUT, MIN] = [process.argv[2], process.argv[3], process.argv[4], +(process.argv[5] || 9)]; const fs = require('fs'); fs.mkdirSync(OUT, { recursive: true });
const core = require('./silent.cjs').load('2388');          // no sound on this Mac
const W = 844, H = 390; const TAPS = { basketball: [[0.86, 0.93]], football: [[0.243, 0.064], [0.86, 0.93]] };
(async () => {
  if (!core) throw new Error('no matching WebKit');
  const b = await core.webkit.launch(); const c = await b.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }); const p = await c.newPage(); const errs = []; const t0 = Date.now(); let k = 0;
  p.on('console', m => { if (m.type() === 'error') errs.push(m.text().slice(0, 160)); }); p.on('pageerror', e => errs.push('PAGE ' + e.message));
  const say = s => console.log(((Date.now() - t0) / 1000).toFixed(0) + ' s', s); const shot = n => p.screenshot({ path: `${OUT}/${String(k++).padStart(2, '0')}_${n}.jpg`, type: 'jpeg', quality: 82, scale: 'css' });
  const page = () => p.evaluate(() => document.documentElement.dataset.page || ''); const until = async (ok, ms, what) => { const e = Date.now() + ms; while (Date.now() < e) { const n = await page(); if (ok(n)) { say(what + ': ' + (n || 'court')); return n; } await p.waitForTimeout(250); } throw new Error('not reached: ' + what + ', page is ' + await page()); };
  const ev = (type, l, ch) => p.evaluate(([type, l, ch]) => { const c = document.getElementById('canvas'); const mk = ([x, y, id]) => ({ identifier: id, target: c, clientX: x, clientY: y, pageX: x, pageY: y }); const e = new Event(type, { bubbles: true, cancelable: true }); for (const [k, v] of [['touches', l], ['targetTouches', l], ['changedTouches', ch]]) Object.defineProperty(e, k, { value: v.map(mk) }); c.dispatchEvent(e); }, [type, l, ch]);
  const at = { skill: [.84, .70], shoot: [.912, .845], pass: [.80, .90] }; let id = 300; let r = 0;
  const thumbs = async () => {          // one breath of play: run, press one thing, shoot
    const a = [[20, -40], [-30, -30], [40, 0], [0, -45], [-40, 10]][r % 5]; const st = [95, H - 90, 159]; const m = [st[0] + a[0], st[1] + a[1], 159]; await ev('touchstart', [st], [st]); await ev('touchmove', [m], [m]); await p.waitForTimeout(800);
    for (const [n, ms] of [[['skill', 'pass', 'shoot'][r % 3], 70], ['shoot', 420]]) { if (await page() !== 'none') break; const q = [at[n][0] * W, at[n][1] * H, id++]; await ev('touchstart', [m, q], [q]); await p.waitForTimeout(ms); await ev('touchend', [m], [q]); await p.waitForTimeout(400); }
    await ev('touchend', [], [m]); await p.waitForTimeout(200); r++; };
  const play = async (end, what) => { let last = 0; while (Date.now() < end) { const n = await page(); if (n !== 'none') return n; await thumbs(); if (Date.now() - last > 25000) { last = Date.now(); await shot(what); } } return 'none'; };
  await p.goto(URL_); await p.waitForFunction(() => { const c = document.getElementById('cover'); return location.pathname.includes('/b/') && c && getComputedStyle(c).display === 'none'; }, null, { timeout: 120000 }); say('loaded ' + p.url()); await p.waitForTimeout(2500); await shot('first'); await p.touchscreen.tap(W / 2, H / 2); await p.waitForTimeout(2000);
  if (await page() !== 'menu') { say('page ' + await page()); } await shot('menu');
  for (const [x, y] of TAPS[SPORT]) { await p.touchscreen.tap(x * W, y * H); await p.waitForTimeout(2500); }
  await until(n => n === 'none', 30000, 'the match has begun'); await p.waitForTimeout(6000); await shot('begun');
  let n = await play(Date.now() + MIN * 60000, 'play'); if (n.includes('clip')) { say('the last basket once more'); n = await until(x => x.includes('results'), 60000, 'after it'); }          // a match won with its last basket shows it first (CR-029 B3): it has to end by itself
  if (!n.includes('results')) throw new Error('no result page after ' + MIN + ' minutes, page is ' + n); say('settled: ' + n); await p.waitForTimeout(2500); await shot('results');
  const again = (process.env.AGAIN || '0.86,0.93').split(',').map(Number); await p.touchscreen.tap(again[0] * W, again[1] * H); await until(n => n === 'none', 20000, 'the rematch has begun'); await p.waitForTimeout(6000); await play(Date.now() + 8000, 'rematch'); await shot('rematch');
  await b.close(); say('errors ' + errs.length + ' ' + errs.slice(0, 3).join(' | ')); if (errs.length) process.exitCode = 1; else console.log('PASS full match ' + SPORT);
})().catch(e => { console.log('FAIL', e.message.slice(0, 300)); process.exit(1); });
