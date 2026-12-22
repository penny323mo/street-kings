"""Phase 0 R2 offline verification model. NOT game code. Python stdlib only.

Frame: hoop centre is the origin of x,y; z is height above floor. Shooter at -x.
Every collider is a signed distance function (SDF). An SDF is 1-Lipschitz, so
conservative advancement (CA) can never step past a first contact.
R2: all scoring goes through Gate, which finds the true crossing instants inside each path segment.
`hz` is only the macro-step of this planning model. It is neither the 240 Hz ball substep of docs/07 nor the display FPS."""
import math
G=9.81; R=0.1155; TUBE=0.009; H=3.05
R_V01=0.225          # v0.1 bug: tube CENTRELINE placed at the inner radius
R_FIX=0.234          # inner radius 0.225 + tube 0.009
BX,BW,BZ0,BZ1,BT=0.375,0.90,2.90,3.95,0.03   # board front plane, half width, bottom, top, thickness
E_RIM,E_BD=0.55,0.65
ARM=0.12              # unchanged from R1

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

class Gate:
    """Only owner of armed / latch. Every piece of ball path must be passed to seg(), in time order."""
    def __init__(s,p,rc,armed=False):
        s.rc=rc; s.armed=armed; s.below=False; s.latch=False; s.score=0; s.bad=0; s.log=[]
        s.inside=math.hypot(p[0],p[1])<rc; s.above=p[2]>=H
    def dead_ball(s): s.armed=s.below=s.latch=False
    def seg(s,p,v,g,h,t0=0.0):
        """parabola p+v*u-g*u^2/2 for u in [0,h]; g=0 gives a chord (sliding contact)"""
        x,y,z=p; a=v[0]**2+v[1]**2; b=x*v[0]+y*v[1]; c=x*x+y*y-s.rc**2; cut=[]
        if a>0 and b*b-a*c>0: q=math.sqrt(b*b-a*c); cut+=[(-b-q)/a,(-b+q)/a]
        if g>0:
            k=v[2]**2+2*g*(z-H)
            if k>0: q=math.sqrt(k); cut+=[(v[2]-q)/g,(v[2]+q)/g]
        elif v[2]: cut.append((H-z)/v[2])
        cut=[0.0]+sorted(u for u in cut if 0<u<h)+[h]; rr=lambda u:math.hypot(x+v[0]*u,y+v[1]*u); zz=lambda u:z+v[2]*u-.5*g*u*u
        for u,w in zip(cut,cut[1:]):            # side test at midpoints: no double count, tangents ignored
            if w<=u: continue
            m=(u+w)/2; ins=rr(m)<s.rc; ab=zz(m)>=H
            if ins!=s.inside:
                s.inside=ins; s.armed=ins and zz(u)>=H+ARM and not s.below; s.log.append(('IN' if ins else 'OUT',t0+u,zz(u)-H))
            if ab!=s.above:
                s.above=ab
                if ins:
                    s.log.append(('UP' if ab else 'DOWN',t0+u,rr(u)))
                    if ab: s.below=True; s.armed=False
                    else:
                        if rr(u)>s.rc-TUBE-R+1e-3: s.bad=1
                        if s.armed and not s.latch: s.score+=1; s.latch=True
                        s.armed=False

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

def fly(p,v,rc,hz=240,ca=True,tmax=4.0,zstop=1.5,armed0=False,stop=True):
    """armed0 models a legal dunk release event. stop=False keeps flying after a score (latch test)."""
    p=list(p); v=list(v); dt=1/hz; t=0; gate=Gate(p,rc,armed0); touch=set(); pen=0.0
    for _ in range(int(tmax*hz)):
        left=dt; it=0
        while left>1e-9:
            it+=1; step=left; hit=None
            if ca:                       # SDF clearance decides; no distance window that a fast ball can jump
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
            gate.seg(p,v,G,step,t)
            p=[p[0]+v[0]*step,p[1]+v[1]*step,p[2]+v[2]*step-0.5*G*step*step]; v[2]-=G*step; left-=step; t+=step
            if ca:
                dr=rim(p,rc)[0]; db=board(p)[0]; pen=max(pen,-dr,-db)
                if hit:
                    if bounce(v,hit[1],E_RIM if hit[2]=='rim' else E_BD): touch.add(hit[2]); gate.log.append((hit[2],t,0))
                    if hit[3]:
                        for d,n,e,nm in ((*rim(p,rc),E_RIM,'rim'),(*board(p),E_BD,'board')):
                            if bounce(v,n,e): touch.add(nm)
                    if it>40:            # sustained contact: slide on the surface, no artificial damping
                        while left>1e-9:
                            sp=math.sqrt(v[0]**2+v[1]**2+v[2]**2); h=min(left,0.001/max(sp,1e-3)); v[2]-=G*h
                            for d,n in (rim(p,rc),board(p)):
                                if d<2e-5: bounce(v,n,0)
                            o=p; p=[p[i]+v[i]*h for i in range(3)]
                            for d,n in (rim(p,rc),board(p)):
                                if d<0: p=[p[i]-d*n[i] for i in range(3)]
                            gate.seg(o,[(p[i]-o[i])/h for i in range(3)],0.0,h,t); left-=h; t+=h
                    for d,n in (rim(p,rc),board(p)):      # position-only drift correction
                        if d<0: p=[p[i]-d*n[i] for i in range(3)]
            else:
                for d,n,e,nm in ((*board(p),E_BD,'board'),(*rim(p,rc),E_RIM,'rim')):
                    if d<0:
                        pen=max(pen,-d); p=[p[i]-d*n[i] for i in range(3)]
                        if bounce(v,n,e): touch.add(nm)
            if stop and gate.score or p[2]<zstop and v[2]<0: return dict(score=gate.score,touch=touch,pen=pen,bad=gate.bad,t=t,p=p,v=v,log=gate.log,gate=gate)
    return dict(score=gate.score,touch=touch,pen=pen,bad=gate.bad,t=t,p=p,v=v,log=gate.log,gate=gate)
def shot(d,sig,mu,z1,z2,rc,h0=2.3,extra=4,hz=60,shortcut=True,**k):
    z1=max(-2.5,min(2.5,z1)); z2=max(-2.5,min(2.5,z2))
    v,_,_=launch(d,h0,extra,mu+sig*z1,0.6*sig*z2)
    p=[-d,0,h0]; t=max(0,(d-0.8)/math.hypot(v[0],v[1]))      # exact parabola up to 0.8 m from the hoop
    p=[p[0]+v[0]*t,p[1]+v[1]*t,p[2]+v[2]*t-0.5*G*t*t]; v[2]-=G*t
    # Conservative clean-shot shortcut: SDF is 1-Lipschitz, so clearance > half the inter-sample travel proves no contact.
    q=0.0; dt=1/300; worst=9.0
    while shortcut:
        x=[p[0]+v[0]*q,p[1]+v[1]*q,p[2]+v[2]*q-0.5*G*q*q]
        worst=min(worst,rim(x,rc)[0],board(x)[0])
        if worst<0.02: break                        # 0.5*12 m/s/300 = 0.02
        if x[2]<H-0.3 and v[2]-G*q<0:
            g=Gate(p,rc); g.seg(p,v,G,q,t)               # same scoring rule as the full solver
            return dict(score=g.score,touch=set(),pen=0.0,bad=g.bad,t=t+q,p=x,v=v,log=g.log,gate=g)
        q+=dt
    return fly(p,v,rc,hz=hz,**k)
