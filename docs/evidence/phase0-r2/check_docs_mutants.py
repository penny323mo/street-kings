"""Plants defects in throw-away copies of the repository and requires check_docs.py to exit non-zero with the expected message.
Run from repo root: python3 docs/evidence/phase0-r2/check_docs_mutants.py   (exit 1 if a defect is not caught). The repository itself is not changed."""
import sys; sys.dont_write_bytecode=True
import subprocess,tempfile,shutil,os
from concurrent.futures import ThreadPoolExecutor
P='docs/13-MASTER-IMPLEMENTATION-PLAN.md'; M='docs/PROJECT_STREET_KINGS_MASTER_DEVELOPMENT_PLAN_v0.2.md'; B='docs/07-PHYSICS-SPEC.md'; K='docs/evidence/phase0-r2/calc/tasks.py'
def rep(p,a,b):
    def f(d):
        q=os.path.join(d,p); s=open(q,encoding='utf8').read(); assert a in s,(p,a); open(q,'w',encoding='utf8').write(s.replace(a,b,1))
    return f
def new(p,t):
    def f(d): q=os.path.join(d,p); os.makedirs(os.path.dirname(q),exist_ok=True); open(q,'w').write(t)
    return f
C=[('no defect',lambda d:None,None),
 ('T21 row loses T12',rep(P,'| T11、T12、T13、T14 |','| T11、T13、T14 |'),'T21'),
 ('one copy of the P1 set loses OD-11',rep('state/next-actions.md','OD-10、OD-11、OD-15','OD-10、OD-15'),'P1 decision sets'),
 ('T00 row no longer cites the P1 set',rep(P,'P1 批准及 P1 阻擋集合','P1 批准'),'T00'),
 ('tasks.py T00 gate loses OD-17',rep(K,"'OD-16','OD-17'","'OD-16'"),'FAIL'),
 ('dependency matrix cell changed',rep(P,'| **T21** | ○ |','| **T21** |  |'),'matrix'),
 ('OD-19 missing in Master',rep(M,'| OD-19 |','| OD-99 |'),'OD'),
 ('stale rule returns',rep(B,'### 必須成功的正例','未觸框即違例；\n\n### 必須成功的正例'),'stale'),
 ('unknown CR cited',rep(P,'## 8. 估算（ESTIMATE）','## 8. 估算（ESTIMATE）\nCR-099\n'),'unknown CR'),
 ('R1 evidence edited',rep('docs/evidence/phase0-r1/RESULTS.md','#','# x'),'R1 evidence'),
 ('__pycache__ left behind',new('docs/evidence/phase0-r2/calc/__pycache__/a.pyc','x'),'__pycache__'),
 ('broken link',rep('README.md','PHASE-0-R2-FINDING','PHASE-0-R9-FINDING'),'link'),
 ('verifier without exit code',new('docs/evidence/phase0-r2/calc/zz.py',"import sys; sys.dont_write_bytecode=True\nprint('FAIL x')\n"),'without exit code')]
def go(c):
    n,f,want=c
    with tempfile.TemporaryDirectory() as t:
        d=os.path.join(t,'r'); shutil.copytree('.',d,symlinks=True); f(d)
        r=subprocess.run([sys.executable,'-B','docs/evidence/phase0-r2/check_docs.py'],cwd=d,capture_output=True,text=True)
    F=[l for l in r.stdout.split('\n') if l.startswith('FAIL')]
    ok=(r.returncode==0 and not F) if want is None else (r.returncode==1 and any(want in l for l in F))
    return ok,n,r.returncode,(F or [r.stderr[-200:]])[0][:120].replace('CR-099','(planted CR id)')
if __name__=='__main__':
    with ThreadPoolExecutor(4) as p: R=list(p.map(go,C))
    for ok,n,c,l in R: print('PASS' if ok else 'FAIL',n,'-> exit',c,l)
    bad=sum(not r[0] for r in R); print('%d planted defects, %d problems'%(len(C)-1,bad)); sys.exit(bool(bad))
