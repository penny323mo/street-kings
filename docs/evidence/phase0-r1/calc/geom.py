"""Phase 0 r1 offline verification model. NOT game code. Python stdlib only.

Frame: hoop centre is the origin of x,y; z is height above floor. Shooter at -x.
Every collider is a signed distance function (SDF). An SDF is 1-Lipschitz, so
conservative advancement (CA) can never step past a first contact.
"""
import math
G=9.81; R=0.1155; TUBE=0.009; H=3.05
R_V01=0.225          # v0.1 bug: tube CENTRELINE placed at the inner radius
R_FIX=0.234          # inner radius 0.225 + tube 0.009
BX,BW,BZ0,BZ1,BT=0.375,0.90,2.90,3.95,0.03   # board front plane, half width, bottom, top, thickness
E_RIM,E_BD=0.55,0.65

def rim(p,rc):
    r=math.hypot(p[0],p[1]); d=math.hypot(r-rc,p[2]-H)
    ux,uy=(p[0]/r,p[1]/r) if r>1e-12 else (1.0,0.0)
    n=((r-rc)/d*ux,(r-rc)/d*uy,(p[2]-H)/d) if d>1e-12 else (0,0,1)
    return d-TUBE-R,n
def board(p):
    c=(BX+BT/2,0,(BZ0+BZ1)/2); h=(BT/2,BW,(BZ1-BZ0)/2)
    q=[p[i]-c[i] for i in range(3)]
    cl=[max(-h[i],min(h[i],q[i])) for i in range(3)]
    v=[q[i]-cl[i] for i in range(3)]; d=math.sqrt(sum(a*a for a in v))
    if d>1e-12: return d-R,tuple(a/d for a in v)
    return -R,(-1,0,0)

def launch(d,h0,extra,tx,ty):
    L=math.hypot(d+tx,ty); dz=H-h0
    th=math.pi/4+0.5*math.atan2(dz,L)+math.radians(extra)   # minimum-speed angle + extra
    c=math.cos(th); v=L*math.sqrt(G/(2*c*c*(L*math.tan(th)-dz)))
    return [v*c*(d+tx)/L,v*c*ty/L,v*math.sin(th)],th,v

def bounce(v,n,e):
    vn=v[0]*n[0]+v[1]*n[1]+v[2]*n[2]
    if vn>=0: return False
    k=(1+(e if vn<-0.25 else 0))*vn
    for i in range(3): v[i]-=k*n[i]
    return True

def fly(p,v,rc,hz=240,ca=True,tmax=4.0,zstop=1.5,armed0=False):
    """Return dict(score, touch, maxpen, crossings, t). Scoring is purely geometric:
    armed only by moving inward over the tube at >= +0.12 m; disarmed by an upward crossing."""
    p=list(p); v=list(v); dt=1/hz; t=0; armed=armed0; touch=set(); pen=0.0; score=0; bad=0
    for _ in range(int(tmax*hz)):
        left=dt; it=0
        while left>1e-9:
            it+=1; step=left; hit=None
            near=abs(p[2]-H)<0.6 and math.hypot(p[0],p[1])<1.0 or abs(p[0]-BX)<0.5 and abs(p[1])<1.2 and 2.5<p[2]<4.3
            if ca and near:
                s=0.0
                for _k in range(64):
                    q=[p[0]+v[0]*s,p[1]+v[1]*s,p[2]+v[2]*s-0.5*G*s*s]
                    dr,nr=rim(q,rc); db,nb=board(q); d=min(dr,db)
                    if d<1e-6:
                        w=(v[0],v[1],v[2]-G*s); n=nr if dr<=db else nb
                        if w[0]*n[0]+w[1]*n[1]+w[2]*n[2]<0: hit=(s,n,'rim' if dr<=db else 'board',dr<1e-6 and db<1e-6); break
                        d=2e-6          # separating: creep forward
                    speed=math.sqrt(v[0]**2+v[1]**2+(abs(v[2])+G*left)**2)
                    s+=max(d,1e-6)/max(speed,1e-9)
                    if s>=left: break
                step=min(s,left) if hit is None else hit[0]
                if hit is None: step=left if s>=left else s
            z0=p[2]; r0=math.hypot(p[0],p[1]); o=list(p)
            p=[p[0]+v[0]*step,p[1]+v[1]*step,p[2]+v[2]*step-0.5*G*step*step]; v[2]-=G*step; left-=step; t+=step
            r1=math.hypot(p[0],p[1])
            if r0>=rc>r1 and p[2]>=H+0.12: armed=True
            if z0<H<=p[2] and r1<rc: armed=False
            if z0>=H>p[2]:
                f=(z0-H)/(z0-p[2]); rx=math.hypot(o[0]+f*(p[0]-o[0]),o[1]+f*(p[1]-o[1]))
                if rx<rc:
                    if rx>rc-TUBE-R+1e-3: bad=1
                    if armed: score=1
            if ca:
                dr=rim(p,rc)[0]; db=board(p)[0]; pen=max(pen,-dr,-db)
                if hit:
                    if bounce(v,hit[1],E_RIM if hit[2]=='rim' else E_BD): touch.add(hit[2])
                    if hit[3]:
                        for d,n,e,nm in ((*rim(p,rc),E_RIM,'rim'),(*board(p),E_BD,'board')):
                            if bounce(v,n,e): touch.add(nm)
                    if it>40:            # sustained contact: slide on the surface, no artificial damping
                        while left>1e-9:
                            sp=math.sqrt(v[0]**2+v[1]**2+v[2]**2); h=min(left,0.001/max(sp,1e-3)); v[2]-=G*h
                            for d,n in (rim(p,rc),board(p)):
                                if d<2e-5: bounce(v,n,0)
                            z0=p[2]; p=[p[i]+v[i]*h for i in range(3)]; left-=h; t+=h
                            for d,n in (rim(p,rc),board(p)):
                                if d<0: p=[p[i]-d*n[i] for i in range(3)]
                            r1=math.hypot(p[0],p[1])
                            if z0<H<=p[2] and r1<rc: armed=False
                            if z0>=H>p[2] and r1<rc and armed: score=1
                    for d,n in (rim(p,rc),board(p)):      # position-only drift correction
                        if d<0: p=[p[i]-d*n[i] for i in range(3)]
            else:
                for d,n,e,nm in ((*board(p),E_BD,'board'),(*rim(p,rc),E_RIM,'rim')):
                    if d<0:
                        pen=max(pen,-d); p=[p[i]-d*n[i] for i in range(3)]
                        if bounce(v,n,e): touch.add(nm)
            if score or p[2]<zstop and v[2]<0: return dict(score=score,touch=touch,pen=pen,bad=bad,t=t,p=p,v=v)
    return dict(score=score,touch=touch,pen=pen,bad=bad,t=t,p=p,v=v)
def shot(d,sig,mu,z1,z2,rc,h0=2.3,extra=4,**k):
    z1=max(-2.5,min(2.5,z1)); z2=max(-2.5,min(2.5,z2))
    v,_,_=launch(d,h0,extra,mu+sig*z1,0.6*sig*z2)
    p=[-d,0,h0]; t=max(0,(d-0.8)/math.hypot(v[0],v[1]))      # exact parabola up to 0.8 m from the hoop
    p=[p[0]+v[0]*t,p[1]+v[1]*t,p[2]+v[2]*t-0.5*G*t*t]; v[2]-=G*t
    # Conservative clean-shot shortcut: SDF is 1-Lipschitz, so clearance > half the inter-sample travel proves no contact.
    q=0.0; dt=1/300; worst=9.0
    while True:
        x=[p[0]+v[0]*q,p[1]+v[1]*q,p[2]+v[2]*q-0.5*G*q*q]
        worst=min(worst,rim(x,rc)[0],board(x)[0])
        if worst<0.02: break                        # 0.5*12 m/s/300 = 0.02
        if x[2]<H-0.3 and v[2]-G*q<0:
            tc=(v[2]+math.sqrt(v[2]**2+2*G*(p[2]-H)))/G
            inside=math.hypot(p[0]+v[0]*tc,p[1]+v[1]*tc)<rc
            return dict(score=int(inside),touch=set(),pen=0.0,bad=0,t=t+q,p=x,v=v)
        q+=dt
    return fly(p,v,rc,hz=60,armed0=False,**k)
