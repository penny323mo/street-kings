"""R2-B1. Keeps the R1 failure as a fixture and tests that scoring no longer depends on the step rate."""
import sys; sys.dont_write_bytecode=True
import math,random,importlib.util,os
import geom as g2
from multiprocessing import Pool
sp=importlib.util.spec_from_file_location('geom_r1',os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../phase0-r1/calc/geom.py')); g1=importlib.util.module_from_spec(sp); sp.loader.exec_module(g1)
RATES=(60,120,240,480); RC=g2.R_FIX; H=g2.H; ok=True
def chk(n,c,x=''):
    global ok; ok&=bool(c); print(('PASS ' if c else 'FAIL ')+n,x)
def near(d,s,z1,z2):
    z1,z2=(max(-2.5,min(2.5,z)) for z in (z1,z2)); v,_,_=g2.launch(d,2.3,4,s*z1,.6*s*z2); t=(d-.8)/math.hypot(v[0],v[1])
    return [-d+v[0]*t,v[1]*t,2.3+v[2]*t-.5*g2.G*t*t],[v[0],v[1],v[2]-g2.G*t]
def nth(seed,n):
    r=random.Random(seed)
    for _ in range(n): z=(r.gauss(0,1),r.gauss(0,1))
    return z
def agree(a):
    seed,n=a; r=random.Random(seed); out=[]
    for i in range(1,n+1):
        z=(r.gauss(0,1),r.gauss(0,1)); d=r.choice((4.6,6.75,8.0)); s=r.choice((.06,.09,.16,.3)); p,v=near(d,s,*z)
        out.append((tuple(g1.fly(p,v,RC,hz=h)['score'] for h in RATES),tuple(g2.fly(p,v,RC,hz=h)['score'] for h in RATES),g2.shot(d,s,0,*z,RC)['score'],(seed,i,d,s)))
    return out
if __name__=='__main__':
    print('--- fixture: 6.75 m, sigma .09, seed 101, shot 309'); z=nth(101,309); print('z1=%r z2=%r'%z); p,v=near(6.75,.09,*z)
    a=[g1.fly(p,v,RC,hz=h) for h in RATES]; b=[g2.fly(p,v,RC,hz=h) for h in RATES]
    print('R1 solver score at',RATES,[x['score'] for x in a]); print('R2 solver score at',RATES,[x['score'] for x in b])
    chk('R1 defect still reproduces (0,1,1,1)',[x['score'] for x in a]==[0,1,1,1]); chk('R2 counts it exactly once at every rate',all(x['score']==1 and x['touch']=={'rim'} for x in b))
    t,h=next((t,h) for k,t,h in b[0]['log'] if k=='IN'); print('inward crossing t=%.17g s, height above rim %.17g m'%(t,h))
    chk('crossing instant equals the closed-form root',abs(t-.10733173962614978)<1e-12 and abs(h-.1689975084537938)<1e-12)
    print('--- 4,000 random shots, identical input at four macro-step rates')
    with Pool(8) as P: X=sum(P.map(agree,[(s,500) for s in range(501,509)],chunksize=1),[])
    d1=[x for x in X if len(set(x[0]))>1]; d2=[x for x in X if len(set(x[1]))>1]; d3=[x for x in X if x[2]!=x[1][0]]
    print('rate-dependent shots: R1 %d, R2 %d'%(len(d1),len(d2)),[(x[1],x[3]) for x in d2][:8]); chk('R2 is rate independent (at most 1 in 1,000: chaotic edge contacts)',len(d2)<=4); chk('shortcut path agrees with full solver',not d3)
    print('--- negative and boundary cases, every rate')
    def every(n,p,v,want,**k):
        q=[g2.fly(p,v,RC,hz=h,**k) for h in RATES]; chk(n,all(x['score']==want and x['pen']<1e-4 and not x['bad'] for x in q),[(x['score'],'+'.join(sorted(x['touch']))) for x in q])
    every('up through the hoop, straight back down',(0,0,2.0),[0,0,6.0],0)
    every('up through the hoop, over the rim, off the board, back in',(0,0,2.6),[.75,0,4.6],0)
    r1=[g1.fly((0,0,2.6),[.75,0,4.6],RC,hz=h)['score'] for h in RATES]; lg=[e for e in g2.fly((0,0,2.6),[.75,0,4.6],RC)['log'] if e[0] in('IN','OUT','UP','DOWN')]; print('   R1 on the same input:',r1,'| R2 events:',[k for k,*_ in lg])
    chk('   the case is not vacuous (ball really re-enters and comes down inside)',[k for k,*_ in lg][-3:]==['OUT','IN','DOWN']); chk('   R1 wrongly counted it',r1==[1,1,1,1])
    every('from below, outside the net area',(-.30,0,2.85),[.4,0,1.0],0)
    every('grazes outer rim, falls outside',(-.60,0,3.35),[.9,0,0.0],0)
    every('flat line drive under the tube height',(-1.5,0,H-.02),[9,0,0],0)
    every('extreme 25 m/s downward through the centre',(-.45,0,H+2.0),[5.0,0,-24.4],1)
    every('extreme 40 m/s into the rim',(-2,0,H+.02),[40,0,.2],0)
    every('legal dunk release scores once, no latch repeat',(.05,0,H+.1),[.2,0,-6],1,armed0=True,stop=False)
    every('dunk without a legal release event',(.05,0,H+.1),[.2,0,-6],0)
    e=lambda z:(lambda q:(q.seg((-.5,0,H+z),[5,0,0],0,.1),q.armed)[1])(g2.Gate((-.5,0,H+z),RC))
    chk('arm height is still 0.12 m: 0.1201 arms, 0.1199 does not',e(.1201) and not e(.1199))
    q=g2.Gate((-.5,0,H+.3),RC)
    for a_,b_ in zip([(-.5,0,H+.3),(0,0,H+.3),(0,0,H-.3),(.6,0,H-.3),(.6,0,H+.3),(0,0,H+.3)],[(0,0,H+.3),(0,0,H-.3),(.6,0,H-.3),(.6,0,H+.3),(0,0,H+.3),(0,0,H-.3)]): q.seg(a_,[y-x for x,y in zip(a_,b_)],0,1)
    chk('two legal passes in one live ball: latched to 1',q.score==1 and [k for k,*_ in q.log].count('DOWN')==2); 
    n=1000
    for z0,want in ((.9,1),(.3,0)):
        c=g2.Gate((-.5,0,H+z0),RC); w=g2.Gate((-.5,0,H+z0),RC); dz=-(z0+.3); w.seg((-.5,0,H+z0),[.5,0,dz],0,1)
        for i in range(n): c.seg((-.5+.5*i/n,0,H+z0+dz*i/n),[.5,0,dz],0,1/n)
        chk('sliding chord path: 1,000 pieces = 1 piece, start +%.1f m'%z0,c.score==w.score==want,c.score)
    print('ALL PASS' if ok else 'SOME FAILED'); sys.exit(not ok)
