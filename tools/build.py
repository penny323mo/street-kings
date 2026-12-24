#!/usr/bin/env python3
"""Reproducible builds. usage: tools/build.py [web] [macos] [ios] [football]   Output goes to ../builds/, or to $SK_BUILDS: a preview must not overwrite the build of the stable game. football: with the football half switched on (ADR-017). Exit non-zero on any export problem.
Web layout (docs/19 §5): site/index.html, site/version.json, site/b/<digest16>/...  The pointer is written last."""
import hashlib, json, os, shutil, subprocess, sys, uuid, datetime
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.environ.get('GODOT', R + '/../tools/godot/Godot.app/Contents/MacOS/Godot'); B = os.path.abspath(os.environ.get('SK_BUILDS', R + '/../builds'))
VERSION = next(l.split('"')[1] for l in open(R + '/game/project.godot') if l.startswith('config/version'))
git = lambda *a: subprocess.check_output(['git', '-C', R, *a], text=True).strip()
def export(preset, out):
    os.makedirs(os.path.dirname(out), exist_ok=True); p = subprocess.run([G, '--headless', '--path', R + '/game', '--export-release', preset, out], capture_output=True, text=True); t = p.stdout + p.stderr
    bad = [l for l in t.splitlines() if 'ERROR' in l or 'Parse Error' in l]
    if p.returncode or bad: sys.exit(f'{preset} export failed\n' + '\n'.join(bad[:12] or t.splitlines()[-12:]))
def digest(d):
    f = [dict(path=n, size=os.path.getsize(f'{d}/{n}'), sha256=hashlib.sha256(open(f'{d}/{n}', 'rb').read()).hexdigest()) for n in sorted(os.listdir(d)) if n != 'manifest.json']
    return f, hashlib.sha256(''.join(f"{x['path']}\t{x['size']}\t{x['sha256']}\n" for x in f).encode()).hexdigest()
def web(info):
    tmp = B + '/web'; shutil.rmtree(tmp, ignore_errors=True); export('Web', tmp + '/index.html'); files, dg = digest(tmp); site = B + '/site'; dst = f'{site}/b/{dg[:16]}'
    json.dump(dict(files=files, artifact_digest=dg), open(tmp + '/manifest.json', 'w')); 
    if not os.path.isdir(dst): shutil.copytree(tmp, dst)
    assert digest(dst)[1] == dg, 'copy differs'
    for n in ('index.html', '404.html', 'vercel.json'): shutil.copy(f'{R}/web/{n}', f'{site}/{n}')
    keep = sorted(os.listdir(site + '/b'), key=lambda n: os.path.getmtime(f'{site}/b/{n}'))
    for n in keep[:-3]: shutil.rmtree(f'{site}/b/{n}')                    # old builds of this output folder only
    json.dump(dict(info, build_uid=str(uuid.uuid4()), built_at=datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds'), artifact_digest=dg, path=f'/b/{dg[:16]}/'), open(site + '/version.json', 'w'), indent=1); print('web', dg[:16], sum(x['size'] for x in files) // 10 ** 6, 'MB raw')
def main(what):
    dirty = bool(git('status', '--porcelain')); info = dict(version=VERSION, sha=git('rev-parse', 'HEAD') + ('-dirty' if dirty else ''), source_time=git('log', '-1', '--format=%cI'), **({'football': True} if 'football' in what else {})); json.dump(info, open(R + '/game/build_info.json', 'w'))
    if 'web' in what: web(info)
    if 'macos' in what: export('macOS', B + '/macos/StreetKings.zip'); print('macos', os.path.getsize(B + '/macos/StreetKings.zip') // 10 ** 6, 'MB')
    if 'ios' in what: export('iOS', B + '/ios/StreetKings.xcodeproj'); print('ios: Xcode project written, not compiled; choose the signing team in Xcode (the exported one is a placeholder)')
if __name__ == '__main__': main(sys.argv[1:] or ['web', 'macos'])
