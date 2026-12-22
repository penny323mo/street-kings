"""R2: sigma -> make% with crossing-time scoring. Same seeds as R1. Cross-check at 240 Hz without the shortcut."""
import sys; sys.dont_write_bytecode=True
import random,math
from multiprocessing import Pool
from geom import *
N=20000
def job(a):
    kind,d,s,rc,seed,n=a; rng=random.Random(seed); m=0; pen=0
    for _ in range(n):
        a1,a2=rng.gauss(0,1),rng.gauss(0,1)
        r=shot(d,s,0,a1,a2,rc) if kind=='ca' else shot(d,s,0,a1,a2,rc,hz=240,shortcut=False); m+=r['score']; pen=max(pen,r['pen'])
    return m,pen
def run(cells):
    J=[c+(sd,N//4) for c in cells for sd in (101,102,103,104)]
    with Pool(5) as p: R=p.map(job,J,chunksize=1)
    return [(sum(m for m,_ in R[4*i:4*i+4])/N,max(q for _,q in R[4*i:4*i+4])) for i in range(len(cells))]
if __name__=='__main__':
    print('seeds 101-104, 5,000 each; same normals for every cell; SE at p=.65 is %.2f pp'%(100*math.sqrt(.65*.35/N)))
    X=[('ca',6.75,.09,R_V01),('ca',6.75,.09,R_FIX),('240',6.75,.09,R_FIX)]
    for c,(m,p) in zip(X,run(X)): print('%-4s d=%.2f sigma=%.3f Rc=%.3f make=%.3f%% maxpen=%.1e'%(c+(100*m,p)))
    sg=[.03,.045,.06,.075,.09,.105,.12,.14,.16,.20,.25,.32]
    X=[('ca',d,s,R_FIX) for d in (4.6,6.75) for s in sg]; Q=run(X)
    print('sigma  '+' '.join('%6.3f'%s for s in sg))
    for i,d in enumerate((4.6,6.75)): print('d=%.2f '%d+' '.join('%6.1f'%(100*m) for m,_ in Q[i*len(sg):(i+1)*len(sg)]))
    print('max penetration %.1e m'%max(p for _,p in Q))
