"""Deterministic positive and negative scoring / collision cases."""
import sys; sys.dont_write_bytecode=True
import math,random
from geom import *
def show(n,ok,x=''): print(('PASS ' if ok else 'FAIL ')+n,x); return ok
ok=True
print('geometry: inner radius %.4f, max non-overlap centre offset %.4f'%(R_FIX-TUBE,R_FIX-TUBE-R))
print('v0.1 geometry really gives inner radius %.4f, max offset %.4f'%(R_V01-TUBE,R_V01-TUBE-R))
ok&=show('inner radius is 0.225 m and centre line is inner radius + tube',abs(R_FIX-TUBE-.225)<1e-12)
for o,w in ((.108,set()),(.111,{'rim'})):
    q=fly((-o,0,H+.3),[0,0,-3.0],R_FIX); ok&=show('straight drop %.3f m off centre: %s'%(o,'clean' if not w else 'must touch the rim'),q['touch']==w,sorted(q['touch']))
for n,d,h,x in (('close 2',1.5,2.3,4),('mid 2',4.6,2.3,4),('long 2',6.0,2.3,4),('three',6.9,2.3,4),('deep three',8.0,2.3,4),('layup front',1.0,2.75,8),('layup close',0.7,2.8,10)):
    v,th,s=launch(d,h,x,0,0); r=fly((-d,0,h),v,R_FIX); ok&=show('zero-error '+n,r['score']==1 and r['pen']<1e-4 and not r['bad'],'v=%.2f T=%.2f touch=%s'%(s,r['t'],sorted(r['touch'])))
# bank shot: aim at mirrored hoop (restitution-corrected depth)
r=None
for off in [i*0.005 for i in range(0,160)]:
    v,_,_=launch(3.0,2.3,6,0.30+off,0); q=fly((-3.0,0,2.3),v,R_FIX)
    if q['score'] and q['touch']=={'board'}: r=q; break
ok&=show('clean bank shot exists and scores',r is not None,'aim depth +%.3f'%(0.30+off))
for o in (0.0,0.05,0.08,0.10,0.1095,0.12):
    p=(-o,0,3.19); d0=rim(p,R_FIX)[0]
    q=fly(p,[0,0,-6.0],R_FIX)
    # dunk ball has already crossed over the tube in the hand: arm explicitly by starting outside
    res=fly((-(R_FIX+0.02),0,3.19),[ (R_FIX+0.02-o)/0.02,0,0.0981],R_FIX,hz=240,tmax=0.02)
    clear=R_FIX-TUBE-R-o
    print('  dunk offset %.4f: radial clearance %+.4f m -> %s; free drop pen %.1e touched %s'%(o,clear,'clean' if clear>=0 else 'OVERLAP',q['pen'],sorted(q['touch'])))
for off,vh,vz in ((0.08,0.4,5.0),(0.08,0.4,7.0),(0.12,0.0,6.0)):
    tm=(2*(R+TUBE))/vz; print('  dunk drift: offset %.3f + %.1f m/s x %.3f s = %.4f (limit 0.1095)'%(off,vh,tm,off+vh*tm))
r=fly((0,0,2.0),[0,0,6.0],R_FIX); ok&=show('from below through hoop, falls back: no score',r['score']==0)
r=fly((-0.30,0,2.85),[0.4,0,1.0],R_FIX); ok&=show('from below, never over tube: no score',r['score']==0)
for s in (12.6,25.0,40.0):
    for hz in (60,240):
        r=fly((-2,0,H+0.02),[s,0,0.2],R_FIX,hz=hz); ok&=show('direct rim hit %.1f m/s %d Hz CA'%(s,hz),r['pen']<1e-4 and 'rim' in r['touch'],'pen=%.1e'%r['pen'])
        q=fly((-2,0,H+0.02),[s,0,0.2],R_FIX,hz=hz,ca=False); print('     discrete same case: max penetration %.1f mm, touched %s'%(q['pen']*1000,sorted(q['touch'])))
# simultaneous board+rim wedge: board front to tube centre gap at the back
y=0; gap=BX-R_FIX; print('  back gap board-to-tube-centre %.3f m'%gap)
x=BX-R; z=H+math.sqrt((R+TUBE)**2-(x-R_FIX)**2) if abs(x-R_FIX)<R+TUBE else None
r=fly((x-0.0,0,z+0.5),[0,0,-3.0],R_FIX); ok&=show('drop into board+rim wedge',r['pen']<1e-4 and {'rim','board'}<=r['touch'],'touch=%s pen=%.1e t=%.2f'%(sorted(r['touch']),r['pen'],r['t']))
r=fly((-0.6,0,3.55),[5.0,0,0.5],R_FIX); ok&=show('board first, then rim',r['pen']<1e-4 and {'rim','board'}<=r['touch'],'touch=%s'%sorted(r['touch']))
rng=random.Random(9); bad=0; mp=0
for i in range(4000):
    a=rng.uniform(0,2*math.pi); d=rng.uniform(.5,1.2); p=(d*math.cos(a)*(-1),d*math.sin(a),H+rng.uniform(-.3,.9))
    if p[0]>0.2: p=(-p[0],p[1],p[2])
    tgt=(rng.uniform(-.3,.3),rng.uniform(-.3,.3),H+rng.uniform(-.1,.2)); s=rng.uniform(1,25); L=math.dist(p,tgt)
    r=fly(p,[s*(tgt[i]-p[i])/L for i in range(3)],R_FIX,tmax=1.5); bad+=r['bad']; mp=max(mp,r['pen'])
ok&=show('4000 random near-rim trajectories up to 25 m/s',mp<1e-4 and bad==0,'max pen %.1e m, illegal crossings %d'%(mp,bad))
# dunk releases: ball centre already inside, armed by BallAuthority on a legal over-rim carry
lim=R_FIX-TUBE-R; good=badn=0
for i in range(2000):
    o=rng.uniform(0,.08); a=rng.uniform(0,2*math.pi); b=rng.uniform(0,2*math.pi); vh=rng.uniform(0,.4); vz=rng.uniform(5,7)
    r=fly((o*math.cos(a),o*math.sin(a),H+rng.uniform(.02,.14)),[vh*math.cos(b),vh*math.sin(b),-vz],R_FIX,armed0=True); good+=r['score']==1 and not r['touch']
ok&=show('2000 legal dunk releases (offset<=0.08, vh<=0.4, vz 5-7): clean score',good==2000,good)
def value(x,y): # feet at take-off; line itself counts as inside
    return 3 if (abs(x)>6.60 if y<1.4168 else math.hypot(x,y)>6.75) else 2
vc=[((0,6.74),2),((0,6.76),3),((-6.3,0.3),2),((-6.9,0.3),3),((-5.2,4.6),3),((0,1.0),2),((6.75,0),3),((6.60,0.5),2)]
ok&=show('shot value 2/3 by take-off feet',all(value(*p)==w for p,w in vc),[(p,value(*p)) for p,_ in vc])
print('ALL PASS' if ok else 'SOME FAILED'); sys.exit(not ok)
