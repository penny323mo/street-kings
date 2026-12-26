#!/usr/bin/env python3
"""Current repository rules: every Phase 0 consistency rule, except the two that Amendment 002 replaced:
"no game files" (now: no raw source assets, no workflows) and the 1 MB file limit (now 3 MB). The Phase 0 script itself stays unchanged as evidence. Exit 1 on any problem."""
import os, re, subprocess, sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
o = subprocess.run([sys.executable, 'docs/evidence/phase0-r2/check_docs.py'], capture_output=True, text=True); lines = o.stdout.splitlines()
bad = [l for l in lines if l.startswith('FAIL') and not l.startswith(('FAIL forbidden file', 'FAIL large'))]
if o.stderr.strip() or not any(l.startswith('files ') for l in lines): bad.append('checker did not finish: ' + o.stderr[-300:])
files = subprocess.run(['git', 'ls-files', '-co', '--exclude-standard'], capture_output=True, text=True).stdout.split('\n')[:-1]
for f in files:
    if not os.path.exists(f): continue
    if f == '.github/workflows/pages.yml':      # the one workflow the Owner approved (2026-12-22): by hand only, released files only, no stored secret
        w = open(f).read(); on = re.search(r'^on:\n((?:[ #].*\n)+)', w, re.M)
        if not on or re.findall(r'^  (\w+):', on[1], re.M) != ['workflow_dispatch'] or 'secrets.' in w or 'sha256sum -c' not in w or re.search(r'uses: (?!\S+@[0-9a-f]{40}\b)', w): bad.append('pages.yml: must start by hand only, check the checksum, pin actions and use no secret')
        continue
    if re.search(r'\.(glb|fbx|blend\d?|psd|zip|pck|wasm|p12|mobileprovision|pem|key)$|^\.github/workflows/|(^|/)\.env', f): bad.append('not allowed in the repository: ' + f)
    if os.path.getsize(f) > 3e6: bad.append('over 3 MB: ' + f)
    if f.endswith(('.md', '.gd', '.py', '.sh', '.json', '.cfg', '.godot', '.gdshader', '.html', '.yml')) and re.search(rb'^(<{7}|>{7}) ', open(f, 'rb').read(), re.M): bad.append('a merge was not finished: ' + f)
print(*bad, sep='\n'); print(f'docs: {len(files)} files, {len(bad)} problems'); sys.exit(1 if bad else 0)
