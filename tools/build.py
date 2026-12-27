#!/usr/bin/env python3
"""Reproducible builds. usage: tools/build.py [web] [macos] [ios] [football]   Output goes to ../builds/, or to $SK_BUILDS: a preview must not overwrite the build of the stable game. football: with the football half switched on (ADR-017). Exit non-zero on any export problem.
Web layout (docs/19 §5): site/index.html, site/version.json, site/b/<digest16>/...  The pointer is written last."""
import hashlib, json, os, shutil, subprocess, sys, uuid, datetime, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import packs
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.environ.get('GODOT', R + '/../tools/godot/Godot.app/Contents/MacOS/Godot'); B = os.path.abspath(os.environ.get('SK_BUILDS') or R + '/../builds')
VERSION = next(l.split('"')[1] for l in open(R + '/game/project.godot') if l.startswith('config/version'))
git = lambda *a: subprocess.check_output(['git', '-C', R, *a], text=True).strip()
def export(preset, out):
    os.makedirs(os.path.dirname(out), exist_ok=True); p = subprocess.run([G, '--headless', '--path', R + '/game', '--export-release', preset, out], capture_output=True, text=True); t = p.stdout + p.stderr
    bad = [l for l in t.splitlines() if 'ERROR' in l or 'Parse Error' in l]
    if p.returncode or bad: sys.exit(f'{preset} export failed\n' + '\n'.join(bad[:12] or t.splitlines()[-12:]))
def digest(d):
    f = [dict(path=n, size=os.path.getsize(f'{d}/{n}'), sha256=hashlib.sha256(open(f'{d}/{n}', 'rb').read()).hexdigest()) for n in sorted(os.listdir(d)) if n != 'manifest.json']
    return f, hashlib.sha256(''.join(f"{x['path']}\t{x['size']}\t{x['sha256']}\n" for x in f).encode()).hexdigest()
GEAR = [int.from_bytes(hashlib.sha256(b'street kings %d' % i).digest()[:4], 'big') for i in range(256)]
def cut(b, lo=1 << 18, hi=1 << 21):
    """where a file is cut: the bytes themselves decide (about every 750 KB), so that a change in one place leaves the other parts as they were"""
    at, n, out, T = 0, len(b), [], GEAR
    while at < n:
        end = min(at + hi, n); h = 0; stop = end
        for i, c in enumerate(b[at + lo:end], at + lo + 1):
            h = (h << 1) + T[c] & 0xffffffff
            if h < 8192: stop = i; break
        out.append((at, stop)); at = stop
    return out
def parts(d):
    """CR-054: the two big files once more in small packed parts named after their content. A phone on a poor connection takes them one by one, keeps what it has, and takes only what is new of the next version."""
    keep = B + '/partcache'; os.makedirs(keep, exist_ok=True); idx = {}
    for n in ('index.wasm', 'index.pck') + tuple(c + '.pck' for c in packs.LATER):
        b = open(f'{d}/{n}', 'rb').read(); s = hashlib.sha256(b).hexdigest(); memo = f'{keep}/{s}.json'
        at = json.load(open(memo)) if os.path.exists(memo) else cut(b); json.dump(at, open(memo, 'w')); assert at[0][0] == 0 and at[-1][1] == len(b) and all(x[1] == y[0] for x, y in zip(at, at[1:])); L = []
        for a, e in at:
            z = zlib.compressobj(9, zlib.DEFLATED, 31); g = z.compress(b[a:e]) + z.flush(); q = hashlib.sha256(g).hexdigest(); open(f'{d}/{q[:20]}.part', 'wb').write(g); L.append([q, len(g), e - a])
        idx[n] = dict(size=len(b), sha256=s, parts=L, **({'later': True} if n[:-4] in packs.LATER else {}))
    json.dump(idx, open(d + '/parts.json', 'w')); print('parts', {n: f"{len(x['parts'])}, {sum(p[1] for p in x['parts']) / 1e6:.1f} MB" for n, x in idx.items()})
def web(info):
    tmp = B + '/web'; shutil.rmtree(tmp, ignore_errors=True); export('Web', tmp + '/index.html'); h = open(tmp + '/index.html', encoding='utf8').read(); assert h.count('__VERSION__') == 1
    whole = open(tmp + '/index.pck', 'rb').read(); open(B + '/whole.pck', 'wb').write(whole)          # CR-064: tests/packs.py compares with it
    for n, x in packs.split(whole).items(): open(f'{tmp}/{n}.pck', 'wb').write(x)
    told = f'"index.pck":{len(whole)}'; assert h.count(told) == 1; h = h.replace(told, f'"index.pck":{os.path.getsize(tmp + "/index.pck")}')
    for n in ('cover_dunk.webp', 'cover_shot.webp'): shutil.copy(f'{R}/web/{n}', f'{tmp}/{n}')          # CR-087 FS-02: the figures of the loading page
    for n, i in (('apple-touch-icon', 180), ('icon', 48)): shutil.copy(f'{R}/web/icon-{i}.png', f'{tmp}/index.{n}.png')          # CR-151: the engine blows up its 128 px one, which is not sharp on a home screen
    open(tmp + '/index.html', 'w', encoding='utf8').write(h.replace('__VERSION__', VERSION)); parts(tmp); files, dg = digest(tmp); site = B + '/site'; dst = f'{site}/b/{dg[:16]}'
    json.dump(dict(files=files, artifact_digest=dg), open(tmp + '/manifest.json', 'w')); 
    if not os.path.isdir(dst): shutil.copytree(tmp, dst)
    assert digest(dst)[1] == dg, 'copy differs'
    for n in ('index.html', '404.html', 'vercel.json') + packs.HOME: shutil.copy(f'{R}/web/{n}', f'{site}/{n}')
    keep = sorted(os.listdir(site + '/b'), key=lambda n: os.path.getmtime(f'{site}/b/{n}'))
    for n in keep[:-3]: shutil.rmtree(f'{site}/b/{n}')                    # old builds of this output folder only
    json.dump(dict(info, build_uid=str(uuid.uuid4()), built_at=datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds'), artifact_digest=dg, path=f'/b/{dg[:16]}/'), open(site + '/version.json', 'w'), indent=1); print('web', dg[:16], sum(x['size'] for x in files) // 10 ** 6, 'MB raw')
def main(what):
    dirty = bool(git('status', '--porcelain')); info = dict(version=VERSION, sha=git('rev-parse', 'HEAD') + ('-dirty' if dirty else ''), source_time=git('log', '-1', '--format=%cI'), **({'football': True} if 'football' in what else {})); json.dump(info, open(R + '/game/build_info.json', 'w'))
    if 'web' in what: web(info)
    if 'macos' in what: export('macOS', B + '/macos/StreetKings.zip'); print('macos', os.path.getsize(B + '/macos/StreetKings.zip') // 10 ** 6, 'MB')
    if 'ios' in what: export('iOS', B + '/ios/StreetKings.xcodeproj'); print('ios: Xcode project written, not compiled; choose the signing team in Xcode (the exported one is a placeholder)')
if __name__ == '__main__': main(sys.argv[1:] or ['web', 'macos'])
