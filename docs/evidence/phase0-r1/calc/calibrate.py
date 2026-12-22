"""Can sigma = s0*D(d)*T(timing)*C(contest) reach the 45 design targets? Inverts make%(sigma), then additive fit in log sigma.
Planning feasibility only: targets are never changed here. Bias of 'other' timing is folded into an equivalent sigma."""
import random,math
from multiprocessing import Pool
from geom import *
from targets import *
SG=(.02,.04,.06,.08,.10,.125,.15,.18,.22,.28,.36,.45,.55); N=5000   # 2.5*0.55 < 1.5 m: aim point stays in front of the shooter
def job(a):
    d,s,seed=a; r=random.Random(seed); return sum(shot(d,s,0,r.gauss(0,1),r.gauss(0,1),R_FIX)['score'] for _ in range(N//2))
def interp(x,X,Y):
    for (a,b),(p,q) in zip(zip(X,X[1:]),zip(Y,Y[1:])):
        if min(a,b)<=x<=max(a,b): return p+(q-p)*(x-a)/(b-a) if a!=b else p
    return Y[0] if abs(x-X[0])<abs(x-X[-1]) else Y[-1]
if __name__=='__main__':
    J=[(d,s,e) for d in (1.5,6.75) for s in SG for e in (301,302)]
    with Pool(8) as p: R=p.map(job,J,chunksize=1)
    M={}
    for i,d in enumerate((1.5,6.75)):
        v=[100*sum(R[2*(i*len(SG)+j):2*(i*len(SG)+j)+2])/N for j in range(len(SG))]
        print('d=%.2f'%d,' '.join('%.3f:%.1f'%x for x in zip(SG,v)))
        for j in range(1,len(v)): v[j]=min(v[j],v[j-1]-.01)
        M[d]=v
    ls=[math.log(s) for s in SG]; cur=lambda d:M[1.5] if d<2 else M[6.75]
    L={(c,t,j):interp(T[c,t][j],cur(d),ls) for c in CON for t in TIM for j,d in enumerate(DIST)}
    g=sum(L.values())/45; avg=lambda f:sum(v for k,v in L.items() if f(k))/sum(1 for k in L if f(k))-g
    D=[avg(lambda k:k[2]==j) for j in range(5)]; Ti={t:avg(lambda k:k[1]==t) for t in TIM}; C={c:avg(lambda k:k[0]==c) for c in CON}
    b=g+C[0.0]+Ti['good']+D[1]; print('fitted: sigma(4.6 m, good, open)=%.3f'%math.exp(b),'D',['%.2f'%math.exp(x-D[1]) for x in D],'T',{t:'%.2f'%math.exp(v-Ti['good']) for t,v in Ti.items()},'C',{c:'%.2f'%math.exp(v-C[0.0]) for c,v in C.items()})
    e={k:interp(g+D[k[2]]+Ti[k[1]]+C[k[0]],ls,cur(DIST[k[2]]))-T[k[0],k[1]][k[2]] for k in L}
    for c in CON: 
        for t in TIM: print('c=%.1f %-8s'%(c,t),' '.join('%+5.1f'%e[c,t,j] for j in range(5)))
    print('cells within 2 pp: %d of 45; worst %.1f pp; floor of make%% at sigma 0.55: %.1f'%(sum(abs(x)<=2 for x in e.values()),max(map(abs,e.values())),M[6.75][-1]))
