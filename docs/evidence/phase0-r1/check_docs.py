"""Repository document consistency check. Run from repo root: python3 docs/evidence/phase0-r1/check_docs.py"""
import re,os,glob,sys,subprocess
sys.path.insert(0,'docs/evidence/phase0-r1/calc'); sys.dont_write_bytecode=True
import io,contextlib
with contextlib.redirect_stdout(io.StringIO()): from tasks import T
bad=0
def f(*a):
    global bad; bad+=1; print('FAIL',*a)
rd=lambda p:open(p,encoding='utf8').read(); md=sorted(glob.glob('**/*.md',recursive=True))
for p in md:
    s=rd(p); prev=None; code=False
    for l in re.findall(r'\]\(([^)\s]+)\)',s):
        if not l.startswith(('http','#')) and not os.path.exists(os.path.join(os.path.dirname(p),l.split('#')[0])): f('link',p,l)
    if s.count('```')%2: f('fence',p)
    if '@@' in s: f('placeholder',p)
    for i,l in enumerate(s.split('\n'),1):
        if l.startswith('```'): code=not code
        if not code and l.startswith('|'):
            n=len(re.sub(r'`[^`]*`','',l).split('|'))
            if prev and n!=prev: f('table',p,i,prev,n)
            prev=n
        else: prev=None
req=rd('docs/02-MASTER-REQUIREMENTS.md'); mx=rd('docs/15-TRACEABILITY-MATRIX.md'); plan=rd('docs/13-MASTER-IMPLEMENTATION-PLAN.md')
R=set(re.findall(r'### REQ-([A-Z]+-\d+)',req)); X=set(re.findall(r'\| REQ-([A-Z]+-\d+)',mx))
if R!=X: f('02 vs 15')
allt=''.join(rd(p) for p in md)
if set(re.findall(r'REQ-([A-Z]+-\d{3})',allt))-R: f('unknown REQ')
P=dict(re.findall(r'^\| \*\*(T\d\d)\*\* [^|]+\|[^|]*\|([^|]*)\|',plan,re.M))
if set(P)!=set(T): f('task ids',set(P)^set(T))
for t,(n,d,g) in T.items():
    doc=set(re.findall(r'T\d\d',re.sub(r'（[^）]*）','',P.get(t,''))))
    if doc!=set(d): f('deps',t,doc,d)
def expand(c):
    out=set(); area=None
    for a,b,e in re.findall(r'([A-Z]+-)?(\d{3})(?:–(\d{3}))?',c):
        area=a or area
        out|={'%s%03d'%(area,k) for k in range(int(b),int(e or b)+1)}
    return out
planreq={t:expand(c) for t,c in re.findall(r'^\| \*\*(T\d\d)\*\* [^|]+\|[^|]*\|[^|]*\|([^|]*)\|',plan,re.M)}
for row in re.findall(r'^\| REQ-.*$',mx,re.M):
    i=re.search(r'REQ-([A-Z]+-\d+)',row).group(1)
    for t in re.findall(r'P1-(T\d\d)',row):
        if t not in T: f('unknown task',i,t)
        elif i not in planreq[t]: f('docs/15 maps',i,'to',t,'but docs/13 does not')
mxt={re.search(r'REQ-([A-Z]+-\d+)',r).group(1):r for r in re.findall(r'^\| REQ-.*$',mx,re.M)}
for t,rs in planreq.items():
    if not rs: f('task without requirement',t)
    for i in rs:
        if 'P1-'+t not in mxt.get(i,''): f('docs/13 maps',i,'to',t,'but docs/15 does not')
dec=lambda s:[re.findall(r'OD-\d\d',m) for m in re.findall(r'P1 阻擋集合：([^\n]*)',s)]
S=dec(rd('docs/PROJECT_STREET_KINGS_MASTER_DEVELOPMENT_PLAN_v0.2.md'))+dec(rd('state/next-actions.md'))+dec(rd('state/decisions.md'))
if len(S)<4 or any(x!=S[0] for x in S): f('P1 decision sets',S)
M=rd('docs/PROJECT_STREET_KINGS_MASTER_DEVELOPMENT_PLAN_v0.2.md')
tab=[o for o,w in re.findall(r'^\| (OD-\d\d) \|[^|]*\|[^|]*\|([^|]*)\|',M,re.M) if '**P1 前**' in w]
if tab!=S[0]: f('decision table vs set',tab,S[0])
if set(re.findall(r'OD-\d\d',allt))-set(re.findall(r'^\| (OD-\d\d) ',M,re.M)): f('unknown OD')
for p,a in (('docs/07-PHYSICS-SPEC.md','0.234'),('docs/10-ASSET-REGISTRY.md','AN-03')):
    if a not in rd(p): f('missing',p,a)
for p in ('docs/07-PHYSICS-SPEC.md','docs/02-MASTER-REQUIREMENTS.md','docs/06-ANIMATION-SPEC.md'):
    if re.search(r'r̂·0\.225|最大 8 cm|瞬移 > 25|> 25 cm 骨盆',rd(p)): f('stale v0.1 rule',p)
files=subprocess.run(['git','ls-files','-co','--exclude-standard'],capture_output=True,text=True).stdout.split('\n')[:-1]
pat=re.compile(r'gh[pousr]_[A-Za-z0-9]{20,}|github_pat_\w{20,}|sk-[A-Za-z0-9]{20,}|BEGIN [A-Z ]*PRIVATE KEY-|AKIA[0-9A-Z]{16}|[\w.]+@gmail\.com')
for p in files:
    if not os.path.exists(p): continue
    if os.path.getsize(p)>1e6: f('large',p)
    if pat.search(open(p,encoding='utf8',errors='ignore').read()): f('secret-like',p)
    if re.search(r'project\.godot$|\.(gd|tscn|tres|gdshader|glb|fbx|blend|wav|ogg|png)$|^\.github/workflows/',p): f('forbidden file',p)
print('files',len(files),'md',len(md),'requirements',len(R),'P1 tasks',len(T),'problems',bad); sys.exit(bad>0)
