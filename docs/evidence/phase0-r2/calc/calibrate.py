"""R2-I3. One make%(sigma) curve per distance, with the real timing bias in the 'other' class. Seeds 301-304 only (calibration).
Outputs a sigma table (out/sigma_table.json) for validate.py, reachability at the sigma cap, and a test of the product model.
Planning evidence only. P1-T11 / P2-T10 must repeat this in the engine; targets are never changed here."""
import sys; sys.dont_write_bytecode=True
import random,math,json,os,itertools
from multiprocessing import Pool
from geom import *
from targets import *
N=4000; SEED=(301,302,303,304); G0=(.02,.04,.06,.08,.10,.125,.15,.18,.22,.28,.36,.45,.60,.80,1.0)
CAP={d:min(1.0,(d-.3)/2.5) for d in DIST}                        # truncated aim point must stay 0.3 m in front of the shooter
GR={d:tuple(s for s in G0 if s<CAP[d])+(CAP[d],) for d in DIST}
def bias(r): return (1 if r.random()<.5 else -1)*.0012*54*r.random()  # |tau| uniform 66-120 ms, early/late
def job(a):
    d,k,s,seed=a; r=random.Random(seed); m=0
    for _ in range(N//4): z1,z2=r.gauss(0,1),r.gauss(0,1); b=bias(r); m+=shot(d,s,b if k=='other' else 0,z1,z2,R_FIX)['score']
    return m
def inv(y,v,ls):          # sigma at which a decreasing curve reaches y; None when the cap is not enough
    if y<v[-1]: return None
    if y>=v[0]: return ls[0]
    for j in range(len(v)-1):
        if v[j]>=y>=v[j+1]: return ls[j] if v[j]==v[j+1] else ls[j]+(ls[j+1]-ls[j])*(v[j]-y)/(v[j]-v[j+1])
if __name__=='__main__':
    J=[(d,k,s,e) for d in DIST for k in ('good','other') for s in GR[d] for e in SEED]
    with Pool(8) as p: R=dict(zip(J,p.map(job,J,chunksize=2)))
    cur={}; print('calibration seeds',SEED,'| %d shots per point | reference shooter r=70, S(70)=1 by definition'%N)
    for d in DIST:
        for k in ('good','other'):
            v=[100*sum(R[d,k,s,e] for e in SEED)/N for s in GR[d]]; print('d=%.1f %-5s'%(d,k),' '.join('%.3f:%.1f'%x for x in zip(GR[d],v)))
            for j in range(1,len(v)): v[j]=min(v[j],v[j-1])
            cur[d,k]=(v,[math.log(s) for s in GR[d]])
    k_=lambda t:'other' if t=='other' else 'good'
    print('--- reachability: lowest make% at the sigma cap versus lowest target')
    for d,j in zip(DIST,range(5)):
        lo=cur[d,'other'][0][-1]; t=T[.8,'other'][j]; print('d=%.1f cap sigma %.2f: floor %.1f%%, target %d%% -> %s'%(d,CAP[d],lo,t,'reachable' if lo<=t else 'NOT reachable'))
    L={(c,t,j):inv(T[c,t][j],*cur[d,k_(t)]) for c in CON for t in TIM for j,d in enumerate(DIST)}
    miss=[k for k in L if L[k] is None]; print('cells whose exact target needs sigma above the cap:',miss)
    print('--- sigma table (reference shooter)'); print('                '+''.join('%8.1f m'%d for d in DIST))
    for c in CON:
        for t in TIM: print('c=%.1f %-8s   '%(c,t)+''.join('%10s'%('-' if L[c,t,j] is None else '%.3f'%math.exp(L[c,t,j])) for j in range(5)))
    json.dump([[c,t,DIST[j],None if v is None else round(math.exp(v),4)] for (c,t,j),v in L.items()],open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../out/sigma_table.json'),'w'))
    print('--- can ANY product sigma=s0*D(d)*T(timing)*C(contest) hold all 45 cells?')
    se=lambda y:100*math.sqrt(max(y,4)/100*(1-y/100)/N)
    for tol,lab in ((2,'+-2 pp exactly'),(None,'+-2 pp plus 3 s.e. of the calibration curve')):
        I={}
        for k in L:
            y=T[k[0],k[1]][k[2]]; w=tol or 2+3*se(y); v,ls=cur[DIST[k[2]],k_(k[1])]; a=inv(min(100,y+w),v,ls); b=inv(max(0,y-w),v,ls); I[k]=(a if a is not None else ls[-1],b if b is not None else ls[-1])
        # additive model => for any two rows/columns the 2x2 interaction is zero. Interval arithmetic gives a certificate when it cannot be.
        W=[]
        ax=[(CON,0),(TIM,1),(range(5),2)]
        for (A,i),(B,j) in itertools.combinations(ax,2):
            o=({0,1,2}-{i,j}).pop()
            for a,b in itertools.combinations(A,2):
                for c,d in itertools.combinations(B,2):
                    for e in ax[o][0]:
                        for f in ax[o][0]:      # the third factor may differ between the two rows: it cancels too
                            key=lambda x,y,z:tuple(q for _,q in sorted([(i,x),(j,y),(o,z)]))
                            P,Q,X,Y=key(a,c,e),key(b,d,f),key(a,d,e),key(b,c,f)
                            g=max(I[P][0]+I[Q][0]-I[X][1]-I[Y][1],I[X][0]+I[Y][0]-I[P][1]-I[Q][1]); W.append((g,P,Q,X,Y))
        w=max(W,key=lambda x:x[0]); print('%-46s %s'%(lab,'INFEASIBLE, certificate gap %.3f in ln(sigma): %s'%(w[0],w[1:]) if w[0]>1e-9 else 'no 2x2 certificate; largest margin %.3f. Not excluded.'%w[0]))
        tag=lambda k:(('c',k[0]),('t',k[1]),('d',k[2])); x={q:0. for k in I for q in tag(k)}; tot=lambda k:sum(x[q] for q in tag(k))
        for it in range(20000):
            worst=0
            for k,(a,b) in I.items():
                s=tot(k); e=a-s if s<a else b-s if s>b else 0; worst=max(worst,abs(e))
                for q in tag(k): x[q]+=e/3
            if worst<1e-6: break
        out=[k for k,(a,b) in I.items() if not a-1e-4<=tot(k)<=b+1e-4]; print('   projection search: %d of 45 cells satisfied'%(45-len(out)),'' if len(out)>8 else out)
        if tol is None: json.dump({'%s|%s|%s'%(k[0],k[1],DIST[k[2]]):round(math.exp(tot(k)),4) for k in I},open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../out/sigma_product.json'),'w'))
