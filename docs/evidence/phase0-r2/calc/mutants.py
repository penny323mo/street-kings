"""Plants one defect at a time in a temporary copy and requires the matching verifier to EXIT NON-ZERO. Proves 'print FAIL, exit 0' cannot pass."""
import sys; sys.dont_write_bytecode=True
import os,shutil,subprocess,tempfile
from concurrent.futures import ThreadPoolExecutor
D=os.path.dirname(os.path.abspath(__file__)); E=os.path.dirname(os.path.dirname(D))      # .../docs/evidence
M=[('scoring judged at the step end again (the R1 defect)','geom.py','s.armed=ins and zz(u)>=H+ARM and not s.below','s.armed=ins and zz(h)>=H+ARM and not s.below','regress_scoring.py'),
('arm height loosened to 0.05 m','geom.py','ARM=0.12 ','ARM=0.05 ','regress_scoring.py'),
('from-below flag ignored','geom.py',' and not s.below; s.log','; s.log','regress_scoring.py'),
('latch ignored','geom.py','if s.armed and not s.latch:','if s.armed:','regress_scoring.py'),
('never scores','geom.py','s.score+=1','s.score+=0','cases.py'),
('rim centre line back to 0.225','geom.py','R_FIX=0.234 ','R_FIX=0.225 ','cases.py'),
('shot clock kills a clean swish','rules.py',"if air and mut!='r1-expiry'","if air and mut=='never'",'rules.py'),
('block skips BLOCKED','rules.py',"else: go('BLOCKED')","else: go('LOOSE')",'rules.py'),
('release at the horn counts','rules.py',"'GAME_CLOCK','SHOT_CLOCK','RELEASE'","'RELEASE','GAME_CLOCK','SHOT_CLOCK'",'rules.py'),
('corner run set 0.35 s earlier','ai_scenarios.py','(2.4, -6.9, 0.3, 0.0, 0.0)','(2.05, -6.9, 0.3, 0.0, 0.0)','ai_scenarios.py'),
('sharp turn ignored: velocity reversed at a knot','ai_scenarios.py','(1.3, 1.4, 4.4, 0.28, -4.69)','(1.3, 1.4, 4.4, 0.28, 4.69)','ai_scenarios.py'),
('speed cap raised to rescue R1','kinematics.py','ACC=9.0 ','ACC=20.0 ','ai_scenarios.py'),
('T21 loses T12','tasks.py',"['T11','T12','T13','T14']","['T11','T13','T14']",'tasks.py'),
('T21 loses T13','tasks.py',"['T11','T12','T13','T14']","['T11','T12','T14']",'tasks.py'),
('early frames cancel late ones','pacing.py','late=[x-m if net else max(0,x-m) for x in k]','late=[x-m for x in k]','pacing.py'),
('30 FPS judged with m=1','pacing.py','m=round(T/v)','m=1','pacing.py'),
('8-tick buffer eats the queued shot','input_queue.py',"mut=='expire-8' and ",'','input_queue.py'),
('manifest check skipped','build_identity.py',"def verify(v,files): return ","def verify(v,files): return True or ",'build_identity.py')]
def go(m):
    n,f,a,b,v=m
    with tempfile.TemporaryDirectory() as t:
        for r in('phase0-r1','phase0-r2'): shutil.copytree(os.path.join(E,r),os.path.join(t,r),ignore=shutil.ignore_patterns('__pycache__'))
        p=os.path.join(t,'phase0-r2/calc',f); s=open(p).read()
        if s.count(a)!=1: return n,'defect could not be planted (%d matches)'%s.count(a),0
        open(p,'w').write(s.replace(a,b)); r=subprocess.run([sys.executable,'-B',os.path.join(t,'phase0-r2/calc',v)],capture_output=True,text=True)
        why=[l for l in r.stdout.split('\n') if l.startswith('FAIL')]; return n,None if r.returncode and why else 'NOT rejected (exit %d)'%r.returncode,(why or [''])[0][:110]
if __name__=='__main__':
    with ThreadPoolExecutor(3) as p: R=list(p.map(go,M))
    base=sorted({m[4] for m in M})
    with ThreadPoolExecutor(3) as p: B=list(p.map(lambda v:(v,subprocess.run([sys.executable,'-B',os.path.join(D,v)],capture_output=True).returncode),base))
    for v,c in B: print(('FAIL ' if c else 'PASS ')+'baseline without any defect: '+v); R.append(('baseline '+v,'baseline is broken' if c else None,''))
    for n,b,w in R[:len(M)]: print(('FAIL ' if b else 'PASS ')+n,'->',b or 'rejected: '+w)
    bad=sum(bool(b) for _,b,_ in R); print('%d planted defects, %d not caught or broken baseline'%(len(M),bad)); print('SOME FAILED' if bad else 'ALL PASS'); sys.exit(bool(bad))
