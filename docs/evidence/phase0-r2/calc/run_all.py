"""Runs every R2 verifier, checks its exit code AND its text, writes out/*.txt. Exit code 1 on any problem.
python3 run_all.py        fast set (about a minute)      python3 run_all.py full     adds the shot statistics (about 15 minutes)"""
import sys; sys.dont_write_bytecode=True
import subprocess,os,re
from concurrent.futures import ThreadPoolExecutor
D=os.path.dirname(os.path.abspath(__file__)); FAST=['regress_scoring','cases','rules','ai_scenarios','tasks','pacing','timing','input_queue','pilot','build_identity','rebound','dribble','effort','mutants']; SLOW=['shots','matrix','calibrate','validate','product_certificate']
def go(n):
    r=subprocess.run([sys.executable,'-B',n+'.py'],cwd=D,capture_output=True,text=True); open(os.path.join(D,'../out',n+'.txt'),'w').write(r.stdout)
    t=bool(re.search(r'^(FAIL|SOME FAILED)|Traceback',r.stdout+r.stderr,re.M)); return n,r.returncode,t,r.stderr[-300:]
if __name__=='__main__':
    with ThreadPoolExecutor(4) as p: R=list(p.map(go,FAST))
    if 'full' in sys.argv: R+=[go(n) for n in SLOW]
    bad=[r for r in R if r[1] or r[2]]
    for n,c,t,e in R: print('%-4s %-16s exit %d%s'%('FAIL' if c or t else 'PASS',n,c,'  text/exit mismatch' if bool(c)!=t else ''),e if c else '')
    print('%d verifiers, %d problems'%(len(R),len(bad))); sys.exit(bool(bad))
