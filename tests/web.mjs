// The exported site in a real Chrome: loads, plays a match with the keyboard and with touch, no console error; a mixed or cut build must refuse to start.
// usage: node tests/web.mjs [--shots dir]   (needs tools/build.py web first). Exit 1 on failure. Uses its own temporary browser profile.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import { spawn } from 'node:child_process';
const root = path.resolve(import.meta.dirname, '../../builds/site'), CH = process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const shots = process.argv.includes('--shots') ? process.argv[process.argv.indexOf('--shots') + 1] : null; const T = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm', json: 'application/json', png: 'image/png' };
let harm = null, sent = 0; const sleep = ms => new Promise(r => setTimeout(r, ms));
const srv = http.createServer((q, s) => { let u = new URL(q.url, 'http://x').pathname; if (u.endsWith('/')) u += 'index.html'; const f = path.join(root, path.normalize(u)); if (!f.startsWith(root) || !fs.existsSync(f)) { s.writeHead(404); return s.end(); }
  let b = fs.readFileSync(f); if (harm) b = harm(u, b); if (b === null) { s.writeHead(404); return s.end(); } sent += b.length; s.writeHead(200, { 'content-type': T[f.split('.').pop()] || 'application/octet-stream', 'cache-control': 'no-store' }); s.end(b); });
await new Promise(r => srv.listen(0, '127.0.0.1', r)); const URL0 = `http://127.0.0.1:${srv.address().port}/`;
const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'sk-web-')); const ch = spawn(CH, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${prof}`, '--no-first-run', '--use-angle=metal', '--mute-audio', '--disable-background-networking', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
const ws0 = await new Promise((r, j) => { let t = ''; ch.stderr.on('data', d => { t += d; const m = t.match(/ws:\/\/\S+/); if (m) r(m[0]); }); setTimeout(() => j(new Error('Chrome did not start')), 20000); });
const ws = new WebSocket(ws0); await new Promise(r => ws.onopen = r); let id = 0; const wait = new Map(), errs = [];
ws.onmessage = e => { const m = JSON.parse(e.data); if (m.id) { const [r, j] = wait.get(m.id); wait.delete(m.id); m.error ? j(new Error(m.error.message)) : r(m.result); } else if (m.method === 'Runtime.exceptionThrown') errs.push(m.params.exceptionDetails.text); else if (m.method === 'Runtime.consoleAPICalled' && m.params.type === 'error') errs.push(m.params.args.map(a => a.value).join(' ')); };
const raw = (method, params = {}, sessionId) => new Promise((r, j) => { wait.set(++id, [r, j]); ws.send(JSON.stringify({ id, method, params, sessionId })); });
let fails = 0; const ok = (c, m, d = '') => { console.log(`${c ? 'PASS' : 'FAIL'} ${m} ${d}`); if (!c) fails++; };
async function page(w, h, touch) {
  const { targetId } = await raw('Target.createTarget', { url: 'about:blank' }); const { sessionId } = await raw('Target.attachToTarget', { targetId, flatten: true }); const c = (m, p) => raw(m, p, sessionId);
  await c('Runtime.enable'); await c('Page.enable'); await c('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: touch ? 3 : 1, mobile: touch }); if (touch) await c('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
  const ev = async x => (await c('Runtime.evaluate', { expression: x, awaitPromise: true, returnByValue: true })).result.value;
  const load = async () => { errs.length = 0; const t = Date.now(); await c('Page.navigate', { url: URL0 }); while (Date.now() - t < 40000) { await sleep(150); const s = await ev('window.__started?"ok":(window.__failed||"")').catch(() => ''); if (s) return [s, Date.now() - t]; } return ['timeout', 40000]; };
  const key = async (k, code, vk, ms = 60) => { const p = { key: k, code, windowsVirtualKeyCode: vk }; await c('Input.dispatchKeyEvent', { type: 'keyDown', ...p }); await sleep(ms); await c('Input.dispatchKeyEvent', { type: 'keyUp', ...p }); };
  const tt = (type, pts) => c('Input.dispatchTouchEvent', { type, touchPoints: pts.map(([x, y, i]) => ({ x, y, id: i })) }); const tap = async (x, y) => { await tt('touchStart', [[x, y, 1]]); await sleep(80); await tt('touchEnd', []); };
  const shot = async n => { if (shots) fs.writeFileSync(path.join(shots, n + '.png'), Buffer.from((await c('Page.captureScreenshot', { format: 'png' })).data, 'base64')); };
  const fps = () => ev('new Promise(r=>{const a=[];let t=performance.now();const f=n=>{a.push(n-t);t=n;a.length>300?r((a.sort((x,y)=>x-y),[a[150],a[285]])):requestAnimationFrame(f)};requestAnimationFrame(f)})');
  return { c, ev, load, key, tt, tap, shot, fps, close: () => raw('Target.closeTarget', { targetId }) };
}
try {
  const p = await page(1280, 640, false); let [s, ms] = await p.load(); ok(sent < 70e6, 'nothing is downloaded twice', `${(sent / 1e6).toFixed(0)} MB before compression`); ok(s === 'ok', 'the site starts', `${ms} ms, ${(sent / 1e6).toFixed(0)} MB uncompressed ${s}`); await sleep(1200);
  await p.key('Enter', 'Enter', 13); await sleep(700); for (let i = 0; i < 3; i++) { await p.key('ArrowDown', 'ArrowDown', 40); await sleep(120); } await p.key('Enter', 'Enter', 13); await sleep(700);
  await p.c('Input.dispatchMouseEvent', { type: 'mousePressed', x: 1200, y: 590, button: 'left', clickCount: 1 }); await p.c('Input.dispatchMouseEvent', { type: 'mouseReleased', x: 1200, y: 590, button: 'left', clickCount: 1 }); await sleep(2500);
  const f = p.fps(); for (let i = 0; i < 3; i++) { await p.key('d', 'KeyD', 68, 400); await p.key('ArrowLeft', 'ArrowLeft', 37); await p.key(' ', 'Space', 32, 420); await sleep(500); } const a = await f; await p.shot('desk');
  ok(a[1] < 34, 'keyboard match keeps moving', `frame p50 ${a[0].toFixed(1)} ms, p95 ${a[1].toFixed(1)} ms (this computer, not a phone)`); const mem = await p.ev('performance.memory.usedJSHeapSize/1e6'); ok(errs.length === 0, 'no console error on desktop', errs.slice(0, 3).join(' | ')); console.log(`     JS heap ${mem.toFixed(0)} MB`); await p.close();
  const m = await page(844, 390, true);[s, ms] = await m.load(); ok(s === 'ok', 'starts at phone size', s); await sleep(1200); await m.tap(400, 200); await sleep(800); await m.tap(120, 209); await sleep(800); await m.tap(760, 358); await sleep(2500);
  await m.tt('touchStart', [[110, 290, 1]]); await m.tt('touchMove', [[150, 290, 1]]); await sleep(300); await m.tt('touchStart', [[150, 290, 1], [798, 328, 2]]); await sleep(400); await m.shot('touch'); await m.tt('touchEnd', [[150, 290, 1]]); await sleep(400); await m.tt('touchEnd', []); await sleep(500); await m.shot('touch2');
  ok(errs.length === 0, 'no console error with two-finger touch', errs.slice(0, 3).join(' | ')); await m.close();
  for (const [n, h] of [['a changed PCK', (u, b) => { if (u.endsWith('.pck')) { b = Buffer.from(b); b[b.length >> 1] ^= 1; } return b; }], ['a cut WASM', (u, b) => u.endsWith('.wasm') ? b.subarray(0, b.length >> 1) : b], ['a missing PCK', (u, b) => u.endsWith('.pck') ? null : b], ['a changed manifest', (u, b) => u.endsWith('manifest.json') ? Buffer.from(b.toString().replace(/"size": (\d)/, (_, d) => `"size": ${(+d + 1) % 10}`)) : b]]) {
    harm = h; const x = await page(844, 390, false); const [t] = await x.load(); ok(t !== 'ok' && t !== 'timeout', `${n} is refused with a message`, t.slice(0, 40)); await x.close(); harm = null; }
} catch (e) { ok(false, 'test run', e.stack); }
ws.close(); const gone = new Promise(r => ch.on('exit', r)); ch.kill(); await gone; srv.close(); fs.rmSync(prof, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 }); console.log(`web: ${fails} failed`); process.exit(fails ? 1 : 0);
