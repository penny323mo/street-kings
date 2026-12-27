// Every browser a script of this project opens is silent (Owner, 2026-12-27: the Mac stands in a home). Playwright is only loaded through here: tests/gate.py looks for that.
//   const { webkit } = require('<repo>/tests/silent.cjs').load('2388')      or, as the first line of a script that finds playwright-core itself:   require('<repo>/tests/silent.cjs')
// Chromium has a flag for it. WebKit has none, and a volume of 0 would still open the loudspeaker: the page finds no Web Audio at all, and Godot then takes its driver that plays nothing. The game that players get is not touched.
const Module = require('module'), fs = require('fs'), os = require('os');
const quiet = () => {
  for (const k of ['AudioContext', 'webkitAudioContext']) try { delete window[k]; Object.defineProperty(window, k, { value: undefined, configurable: true }); } catch {}
  for (const k of ['error', 'warn', 'log']) { const f = console[k].bind(console); console[k] = (...x) => { if (!/doesn't support sample playback|at: start_sample_playback/.test(String(x[0]))) f(...x); }; }          // the engine says so at every sound: it would hide the real errors
  const M = window.HTMLMediaElement; if (!M) return; const play = M.prototype.play; M.prototype.play = function () { this.muted = true; return play.call(this); };
  document.addEventListener('play', e => { e.target.muted = true; }, true);
};
const done = new WeakSet(), once = (o, f) => { if (o && !done.has(o)) { done.add(o); f(o); } return o; };
const context = async c => { if (c && !done.has(c)) { done.add(c); await c.addInitScript(quiet); } return c; };
const browser = b => once(b, () => { const nc = b.newContext.bind(b); b.newContext = async o => context(await nc(o)); b.newPage = async o => { const c = await b.newContext(o), p = await c.newPage(), end = p.close.bind(p); p.close = async x => { await end(x); await c.close(); }; return p; }; });
const type = (t, name) => once(t, () => {
  const mute = o => name === 'chromium' ? { ...o, args: [...((o || {}).args || []), '--mute-audio'] } : o;
  const l = t.launch.bind(t); t.launch = async o => browser(await l(mute(o)));
  const p = t.launchPersistentContext.bind(t); t.launchPersistentContext = async (d, o) => context(await p(d, mute(o)));
  for (const k of ['connect', 'connectOverCDP']) if (t[k]) { const f = t[k].bind(t); t[k] = async (...a) => browser(await f(...a)); }
});
const wrap = m => { for (const n of ['chromium', 'webkit', 'firefox']) if (m && m[n] && typeof m[n].launch === 'function') type(m[n], n); return m; };
const load = Module._load; Module._load = function (id, ...r) { const m = load.call(this, id, ...r); return /(^|\/)(playwright|playwright-core|@playwright\/test)(\/index\.js)?$/.test(String(id)) ? wrap(m) : m; };
/** The playwright-core of the npx cache that belongs to this revision of WebKit, silent; null when there is none. */
exports.load = rev => { const base = os.homedir() + '/.npm/_npx'; let core = null;
  for (const d of fs.readdirSync(base)) { const p = `${base}/${d}/node_modules/playwright-core`; try { if (JSON.parse(fs.readFileSync(p + '/browsers.json')).browsers.find(x => x.name === 'webkit').revision === rev) core = p; } catch {} }
  return core ? require(core) : null; };
exports.quiet = quiet;
