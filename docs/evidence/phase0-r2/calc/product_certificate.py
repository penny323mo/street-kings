"""R2-I3. Can ANY product sigma = s0*D(distance)*T(timing)*C(contest) keep these four cells within 2 pp of target?
For a product, sigma(P)*sigma(Q) = sigma(X)*sigma(Y) whatever D, T, C are, when P,Q and X,Y use the same factors.
P=(0.4,perfect,1.5 m) 86%   Q=(0.8,other,8.0 m) 6%   X=(0.4,other,1.5 m) 45%   Y=(0.8,perfect,8.0 m) 29%
make% falls as sigma grows. If make at sP is above 88 and at sQ above 8, the allowed sigmas are larger than sP, sQ; if make at sX is
below 43 and at sY below 27, they are smaller than sX, sY. So sP*sQ >= sX*sY proves that no product exists.
Scope: r=70, the 'other' bias mu as written in docs/07, 2.5 sigma truncation, this launch and rim model. Seeds 701-720, used nowhere else.
The four test points were fixed before the run. 'undecided' is a valid scientific outcome, not a failed check, so it exits 0; it must be reported as undecided."""
import sys; sys.dont_write_bytecode=True
import random,math
from multiprocessing import Pool
from geom import *
from calibrate import bias
PT=[('P',1.5,'perfect',.0855,'>',88,10),('Q',8.0,'other',.575,'>',8,20),('X',1.5,'other',.226,'<',43,10),('Y',8.0,'perfect',.215,'<',27,10)]; B=10000
def job(a):
    d,t,s,seed=a; r=random.Random(seed); m=0
    for _ in range(B): z1,z2=r.gauss(0,1),r.gauss(0,1); b=bias(r); m+=shot(d,s,b if t=='other' else 0,z1,z2,R_FIX)['score']
    return m
if __name__=='__main__':
    J=[(p[1],p[2],p[3],701+i) for p in PT for i in range(p[6])]
    with Pool(9) as q: R=q.map(job,J,chunksize=1)
    ok=True; k=0
    for n,d,t,s,c,lim,b in PT:
        N=b*B; m=sum(R[k:k+b])/N; k+=b; z=(100*m-lim)/(100*math.sqrt(m*(1-m)/N)); g=z>3 if c=='>' else z<-3; ok&=g
        print('%s d=%.1f %-7s sigma=%.4f make=%.3f%% %s %d by %.1f s.e. -> %s'%(n,d,t,s,100*m,c,lim,abs(z),'established' if g else 'NOT established'))
    a,b=PT[0][3]*PT[1][3],PT[2][3]*PT[3][3]; print('sP*sQ=%.5f, sX*sY=%.5f'%(a,b)); ok&=a>=b
    print('RESULT:','no product model can hold all 45 cells within 2 pp, under the stated scope' if ok else 'undecided')
