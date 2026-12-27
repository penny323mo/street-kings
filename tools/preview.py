#!/usr/bin/env python3
"""The one deployment path (docs/20): packs ../builds/site as a prebuilt Vercel output and, only with --deploy, uploads it as a protected preview. Nothing runs by itself and no token is stored here.
usage: tools/preview.py [--deploy] [--first]   --first: only while the project has no deployment, use the Production target that Vercel insists on (Owner's request of 2026-12-22, KI-19)"""
import json, os, re, shutil, subprocess, sys, urllib.error, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import packs
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); B = os.path.abspath(os.environ.get('SK_BUILDS', R + '/../builds')); S = B + '/site'; D = B + '/deploy'; SCOPE = 'penny323s-projects'; PROJECT = 'street-kings'
OPEN = True      # the Owner chose no sign-in for this project on 2026-12-22; False brings back every check that a sign-in is needed
V = os.environ.get('VERCEL') or shutil.which('vercel') or os.path.expanduser('~/.npm/_npx/69f9afb961c37556/node_modules/.bin/vercel')
def vc(*a): return subprocess.run([V, *a, '--scope', SCOPE], cwd=D, capture_output=True, text=True)
v = json.load(open(S + '/version.json'))
if '-dirty' in v['sha']: sys.exit('preview: this build came from uncommitted files; commit, then run tools/build.py web')
shutil.rmtree(D, ignore_errors=True); out = D + '/.vercel/output'; os.makedirs(out + '/static/b'); os.makedirs(D + '/web')     # the CLI insists that the project's root directory, web/, exists
for n in ('index.html', '404.html', 'version.json') + packs.HOME: shutil.copy(f'{S}/{n}', out + '/static/')
shutil.copytree(S + v['path'].rstrip('/'), out + '/static' + v['path'].rstrip('/'))
heads = json.load(open(R + '/web/vercel.json'))['headers']
json.dump({'version': 3, 'routes': [{'src': '^' + h['source'].replace('/(.*)/(.*)', '/([^/]*)/(.*)') + '$', 'headers': {x['key']: x['value'] for x in h['headers']}, 'continue': True} for h in heads] + [{'handle': 'filesystem'}, {'src': '/.*', 'dest': '/404.html', 'status': 404}]}, open(out + '/config.json', 'w'), indent=1)
print('packed', v['version'], v['sha'][:7], v['artifact_digest'][:16], sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(out) for f in fs) // 10 ** 6, 'MB')
if '--deploy' not in sys.argv: sys.exit()
api = json.loads(vc('api', f'/v9/projects/{PROJECT}?slug={SCOPE}').stdout)
if not OPEN and (not api.get('ssoProtection') or api['ssoProtection']['deploymentType'] not in ('all', 'all_except_custom_domains', 'prod_deployment_urls_and_all_previews', 'preview')): sys.exit('preview: Vercel Authentication is off; not uploading')
none = not json.loads(vc('api', f"/v6/deployments?projectId={api['id']}&slug={SCOPE}&limit=1").stdout)['deployments']; first = '--first' in sys.argv
if none != first: sys.exit('preview: ' + ('Vercel makes the first deployment a Production one; see --first' if none else '--first is only for a project without deployments') + '; nothing uploaded')
if first and not OPEN and api['ssoProtection']['deploymentType'] not in ('all', 'all_except_custom_domains'): sys.exit('preview: Production would not be protected; not uploading')
json.dump({'projectId': api['id'], 'orgId': api['accountId']}, open(D + '/.vercel/project.json', 'w'))
r = vc('deploy', '--prebuilt', '--yes', *(['--prod', '--skip-domain'] if first else ['--environment', 'preview'])); m = re.search(r'https://[\w.-]+\.vercel\.app', r.stdout)
if r.returncode or not m: sys.exit('preview: failed\n' + (r.stdout + r.stderr)[-900:])
class Stay(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a): return None
def code(u):
    try: return urllib.request.build_opener(Stay).open(u, timeout=20).status
    except urllib.error.HTTPError as e: return e.code
info = json.loads(vc('api', f"/v13/deployments/{m[0][8:]}?slug={SCOPE}").stdout); urls = sorted({m[0]} | {'https://' + a for a in info.get('alias') or []})
c = []
for u in urls: k = [code(u + p) for p in ('/', '/version.json', v['path'] + 'index.pck')]; c += k; print('url', u, '| without signing in:', k)
if 200 in c and not OPEN:      # removing a deployment or an address needs a person's approval, so say what is open instead of claiming it is gone
    sys.exit('WARNING: reachable without signing in. Still online until a person approves: vercel remove ' + m[0] + '   (or detach only the open address with: vercel alias rm <address>)')
