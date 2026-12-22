"""sigma -> make%% with common random numbers. usage: shots.py  (about a minute on 8 cores)"""
import random,math
from multiprocessing import Pool
from geom import *
N=20000
def v01(d,theta,tx,ty,rc,hz=480):
    """re-implementation of the discarded v0.1 script: discrete 480 Hz, push-out contact, no truncation"""
    L=math.hypot(d+tx,ty); dz=H-2.3; c=math.cos(theta); v=L*math.sqrt(G/(2*c*c*(L*math.tan(theta)-dz)))
    vx,vy,vz=v*c*(d+tx)/L,v*c*ty/L,v*math.sin(theta); x,y,z=-d,0.,2.3; dt=1/hz
    t=max(0,(d-.8)/vx); x+=vx*t;y+=vy*t;z+=vz*t-.5*G*t*t;vz-=G*t
    for _ in range(int(4*hz)):
        ox,oz=x,z; x+=vx*dt;y+=vy*dt;z+=vz*dt-.5*G*dt*dt;vz-=G*dt
        if x+R>BX and ox<BX and abs(y)<BW and BZ0<z<BZ1 and vx>0: x=BX-R;vx=-vx*E_BD
        r=math.hypot(x,y)
        if r>1e-6 and abs(z-H)<.2 and r<.5:
            px,py=x/r*rc,y/r*rc; n=(x-px,y-py,z-H); D=math.sqrt(sum(a*a for a in n))
            if 0<D<R+TUBE:
                n=[a/D for a in n]; vn=vx*n[0]+vy*n[1]+vz*n[2]; x=px+n[0]*(R+TUBE);y=py+n[1]*(R+TUBE);z=H+n[2]*(R+TUBE)
                if vn<0: k=(1+E_RIM)*vn; vx-=k*n[0];vy-=k*n[1];vz-=k*n[2]
        if oz>=H>z and math.hypot(x,y)<rc: return 1
        if z<1.5 and vz<0: return 0
    return 0
def job(a):
    kind,d,s,rc,seed,n=a; rng=random.Random(seed); m=0; pen=0
    for _ in range(n):
        a1,a2=rng.gauss(0,1),rng.gauss(0,1)
        if kind=='ca': r=shot(d,s,0,a1,a2,rc); m+=r['score']; pen=max(pen,r['pen'])
        else: m+=v01(d,math.radians(50 if d>6 else 52),s*a1,.6*s*a2,rc)
    return m,pen
def run(cells):
    J=[c+(sd,N//4) for c in cells for sd in (101,102,103,104)]
    with Pool(8) as p: R=p.map(job,J,chunksize=1)
    return [(sum(m for m,_ in R[4*i:4*i+4])/N,max(q for _,q in R[4*i:4*i+4])) for i in range(len(cells))]
if __name__=='__main__':
    print('seeds 101-104, 5,000 each; same normals for every cell; SE at p=.65 is %.2f pp'%(100*math.sqrt(.65*.35/N)))
    X=[('v01',6.75,.09,R_V01),('v01',6.75,.09,R_FIX),('ca',6.75,.09,R_V01),('ca',6.75,.09,R_FIX)]
    for c,(m,p) in zip(X,run(X)): print('%-4s d=%.2f sigma=%.3f Rc=%.3f make=%.3f%% maxpen=%.1e'%(c+(100*m,p)))
    sg=[.03,.045,.06,.075,.09,.105,.12,.14,.16,.20,.25,.32]
    X=[('ca',d,s,R_FIX) for d in (4.6,6.75) for s in sg]; Q=run(X)
    print('sigma  '+' '.join('%6.3f'%s for s in sg))
    for i,d in enumerate((4.6,6.75)): print('d=%.2f '%d+' '.join('%6.1f'%(100*m) for m,_ in Q[i*len(sg):(i+1)*len(sg)]))
    print('max penetration %.1e m'%max(p for _,p in Q))
