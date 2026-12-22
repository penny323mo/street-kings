#!/usr/bin/env python3
"""The one deployment path (docs/20): packs ../builds/site as a prebuilt Vercel output and, only with --deploy, uploads it as a protected preview. Nothing runs by itself and no token is stored here.
usage: tools/preview.py [--deploy]"""
import json, os, re, shutil, subprocess, sys, urllib.error, urllib.request
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); B = os.path.abspath(R + '/../builds'); S = B + '/site'; D = B + '/deploy'; SCOPE = 'penny323s-projects'; PROJECT = 'street-kings'
V = os.environ.get('VERCEL') or shutil.which('vercel') or os.path.expanduser('~/.npm/_npx/69f9afb961c37556/node_modules/.bin/vercel')
def vc(*a): return subprocess.run([V, *a, '--scope', SCOPE], cwd=D, capture_output=True, text=True)
v = json.load(open(S + '/version.json'))
if '-dirty' in v['sha']: sys.exit('preview: this build came from uncommitted files; commit, then run tools/build.py web')
shutil.rmtree(D, ignore_errors=True); out = D + '/.vercel/output'; os.makedirs(out + '/static/b'); os.makedirs(D + '/web')     # the CLI insists that the project's root directory, web/, exists
for n in ('index.html', 'version.json'): shutil.copy(f'{S}/{n}', out + '/static/')
shutil.copytree(S + v['path'].rstrip('/'), out + '/static' + v['path'].rstrip('/'))
heads = json.load(open(R + '/web/vercel.json'))['headers']
json.dump({'version': 3, 'routes': [{'src': '^' + h['source'].replace('/(.*)/(.*)', '/([^/]*)/(.*)') + '$', 'headers': {x['key']: x['value'] for x in h['headers']}, 'continue': True} for h in heads] + [{'handle': 'filesystem'}]}, open(out + '/config.json', 'w'), indent=1)
print('packed', v['version'], v['sha'][:7], v['artifact_digest'][:16], sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(out) for f in fs) // 10 ** 6, 'MB')
if '--deploy' not in sys.argv: sys.exit()
api = json.loads(vc('api', f'/v9/projects/{PROJECT}?slug={SCOPE}').stdout)
if not api.get('ssoProtection') or api['ssoProtection']['deploymentType'] not in ('all', 'all_except_custom_domains', 'prod_deployment_urls_and_all_previews', 'preview'): sys.exit('preview: Vercel Authentication is off; not uploading')
if not json.loads(vc('api', f"/v6/deployments?projectId={api['id']}&slug={SCOPE}&limit=1").stdout).get('deployments'): sys.exit('preview: Vercel makes the first deployment of a project a Production one, which the Owner has not authorised (KI-19); nothing uploaded')
json.dump({'projectId': api['id'], 'orgId': api['accountId']}, open(D + '/.vercel/project.json', 'w'))
r = vc('deploy', '--prebuilt', '--yes', '--environment', 'preview'); m = re.search(r'https://[\w.-]+\.vercel\.app', r.stdout)
if r.returncode or not m: sys.exit('preview: failed\n' + (r.stdout + r.stderr)[-900:])
class Stay(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a): return None
def code(u):
    try: return urllib.request.build_opener(Stay).open(u, timeout=20).status
    except urllib.error.HTTPError as e: return e.code
c = [code(m[0] + p) for p in ('/', '/version.json', v['path'] + 'index.pck')]; print('url', m[0], '| without signing in:', c)
if 200 in c: print('WARNING: reachable without signing in; removing it'); print(vc('remove', m[0], '--yes').stderr[-300:]); sys.exit(1)
