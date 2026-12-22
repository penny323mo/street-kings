"""Model of build identity: same-SHA rebuild, mixed files, partial update, rollback. No engine involved."""
import sys; sys.dont_write_bytecode=True
import hashlib,json
OK=True
h=lambda b:hashlib.sha256(b).hexdigest()
def build(sha,run,utc,embed_clock):
    f={'index.js':b'js','index.wasm':b'wasm','index.pck':('game@'+sha+('|'+utc+'|'+run if embed_clock else '|src_epoch')).encode()}
    man={k:[len(v),h(v)] for k,v in sorted(f.items())}; dg=h(json.dumps(man,sort_keys=True).encode())
    return dict(sha=sha,build_uid=run,utc=utc,manifest=man,digest=dg,path='/b/'+dg[:16]+'/',files=f)
def verify(v,files): return h(json.dumps(v['manifest'],sort_keys=True).encode())==v['digest'] and all(k in files and [len(files[k]),h(files[k])]==m for k,m in v['manifest'].items())
def show(n,c):
    global OK; OK&=bool(c); print(('PASS ' if c else 'FAIL ')+n)
a=build('a1b2','101.1','08:00Z',True); b=build('a1b2','102.1','09:00Z',True)
show('same SHA, clock embedded: payload really differs',a['files']!=b['files']); show('  v0.1 path /b/<sha>/ would collide',a['sha']==b['sha']); show('  digest paths do not collide',a['path']!=b['path'])
c=build('a1b2','103.1','10:00Z',False); d=build('a1b2','104.1','11:00Z',False); show('same SHA, commit-epoch only: identical digest, safe to reuse',c['digest']==d['digest'] and c['build_uid']!=d['build_uid'])
mix=dict(a['files'],**{'index.pck':b['files']['index.pck']}); show('mixed build rejected',not verify(a,mix)); part=dict(a['files']); del part['index.wasm']; show('partial upload rejected',not verify(a,part))
cdn={}; ptr=None
for x in (a,b): cdn[x['path']]=x; assert verify(x,x['files']); ptr=x['path']
ptr=a['path']; show('rollback = pointer change only, old files intact',verify(cdn[ptr],cdn[ptr]['files']))
bad=dict(a,manifest=dict(a['manifest'],**{'index.pck':b['manifest']['index.pck']})); show('edited manifest rejected',not verify(bad,b['files']))
print('ALL PASS' if OK else 'SOME FAILED'); sys.exit(not OK)
