"""v0.1 sigma formula vs design targets, 45 cells x 20,000. Does NOT feed results back into targets."""
import sys; sys.dont_write_bytecode=True
import random
from multiprocessing import Pool
from geom import *
from targets import *
N=20000
def sig(d,r,c,t): return .075*(1+.06*max(0,d-4.6))*(1.45-.0065*r)*(1+c)*{'perfect':.5,'good':1.0,'other':1.25}[t]
def job(a):
    d,r,c,t,seed=a; rng=random.Random(seed); m=0; s=sig(d,r,c,t)
    for _ in range(N//4):
        z1,z2,u,w=rng.gauss(0,1),rng.gauss(0,1),rng.random(),rng.random()
        mu=0 if t!='other' else (1 if w<.5 else -1)*.0012*54*u        # |tau| uniform 66-120 ms
        m+=shot(d,s,mu,z1,z2,R_FIX)['score']
    return m
if __name__=='__main__':
    C=[(d,70,c,t) for c in CON for t in TIM for d in DIST]+[(6.9,50,0.,'perfect'),(6.9,85,0.,'good')]
    J=[c+(s,) for c in C for s in (201,202,203,204)]
    with Pool(5) as p: R=p.map(job,J,chunksize=1)
    M=[100*sum(R[4*i:4*i+4])/N for i in range(len(C))]; k=0; bad=0
    print('cell            '+''.join('%16.1f m'%d for d in DIST)+'   (target / v0.1 formula / gap pp)')
    for c in CON:
        for t in TIM:
            row=''
            for j,d in enumerate(DIST):
                g=M[k]-T[c,t][j]; bad+=abs(g)>2; row+='  %3d/%5.1f/%+5.1f'%(T[c,t][j],M[k],g); k+=1
            print('c=%.1f %-8s'%(c,t),row)
    print('cells outside +-2 pp:',bad,'of 45'); print('P-4 check at 6.9 m: r50 perfect %.1f vs r85 good %.1f'%(M[-2],M[-1]))
