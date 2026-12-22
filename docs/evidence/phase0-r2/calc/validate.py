"""R2-I3. Independent check of the calibrated sigma table with seeds 901-904, never used in calibrate.py. Pre-check only: P1-T11 / P2-T10 do the acceptance."""
import sys; sys.dont_write_bytecode=True
import json,os,random,math
from multiprocessing import Pool
from geom import *
from targets import *
from calibrate import bias,CAP,SEED
VAL=(901,902,903,904); assert not set(VAL)&set(SEED)
S=lambda r:(1.45-.0065*r)/(1.45-.0065*70)       # normalised: S(70)=1
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../out/')
def job(a):
    d,t,s,seed,n=a; r=random.Random(seed); m=0
    for _ in range(n): z1,z2=r.gauss(0,1),r.gauss(0,1); b=bias(r); m+=shot(d,s,b if t=='other' else 0,z1,z2,R_FIX)['score']
    return m
if __name__=='__main__':
    tab={(c,t,d):s for c,t,d,s in json.load(open(O+'sigma_table.json'))}; pr={tuple(k.split('|')):v for k,v in json.load(open(O+'sigma_product.json')).items()}
    K=[(c,t,d) for c in CON for t in TIM for d in DIST]; N=10000; NP=8000; J=[]
    for c,t,d in K: J+=[(d,t,tab[c,t,d] or CAP[d],e,N//4) for e in VAL]
    for c,t,d in K: J+=[(d,t,min(CAP[d],pr[str(c),t,str(d)]),e,NP//4) for e in VAL]
    X=[(6.9,'perfect',tab[0.,'perfect',6.9]*S(50)),(6.9,'good',tab[0.,'good',6.9]*S(85)),(6.9,'good',tab[0.,'good',6.9]*S(50)),(6.9,'good',tab[0.,'good',6.9]*S(99))]
    for d,t,s in X: J+=[(d,t,s,e,N//4) for e in VAL]
    with Pool(9) as p: R=p.map(job,J,chunksize=2)
    g=lambda i:sum(R[4*i:4*i+4]); print('validation seeds',VAL,'table: %d per cell (s.e. <= %.2f pp), product: %d'%(N,50/math.sqrt(N),NP)); w=[]
    for name,o,n in (('sigma table',0,N),('best product found',45,NP)):
        e=[100*g(o+i)/n-T[k[0],k[1]][DIST.index(k[2])] for i,k in enumerate(K)]; w.append(e); print('---',name,'make%% minus target'); 
        for i in range(9): print('c=%.1f %-8s'%K[5*i][:2],' '.join('%+5.1f'%x for x in e[5*i:5*i+5]))
        print('within 2 pp: %d of 45 (first 15: %d); worst %+.1f'%(sum(abs(x)<=2 for x in e),sum(abs(x)<=2 for x in e[:15]),max(e,key=abs)))
    q=[100*g(90+i)/N for i in range(4)]; print('ratings at 6.9 m, open: r50 perfect %.1f | r85 good %.1f | r50 good %.1f | r99 good %.1f'%tuple(q)); ok=q[0]>q[1]>q[2] and q[3]>q[1]
    print(('PASS ' if ok else 'FAIL ')+'timing beats rating (r50 perfect > r85 good) and ratings still order'); sys.exit(not ok)
