"""Feasibility check of the three worked AI scenarios (court coords x,z in metres; hoop at 0,0)."""
import math
D=math.dist; ok=True
VM=dict(U=6.6,A=6.4,B=5.8,d1=6.6,d2=6.4,d3=5.8); AMAX=9.0
def chk(n,c,x=''):
    global ok; ok&=bool(c); print(('PASS ' if c else 'FAIL ')+n,x)
def tracks(name,T):
    good=True
    for p,w in T.items():
        v0=0; tp=w[0][0]
        for (t0,a),(t1,b) in zip(w,w[1:]):
            v=D(a,b)/(t1-t0); a_need=abs(v-v0)/((t1-tp)/2) if t1>tp else 0
            if v>VM[p]:
                chk('%s %s %.1f-%.1f speed'%(name,p,t0,t1),False,'%.1f m/s'%v); good=False
            if a_need>AMAX:
                chk('%s %s %.1f-%.1f accel'%(name,p,t0,t1),False,'%.1f m/s2'%a_need); good=False
            v0=v; tp=t0
    chk(name+' all legs within speed/acceleration caps',good)
def at(w,t):
    for (t0,a),(t1,b) in zip(w,w[1:]):
        if t0<=t<=t1: f=(t-t0)/(t1-t0); return tuple(a[i]+f*(b[i]-a[i]) for i in(0,1))
    return w[-1][1]
def line(p,a,b):
    L=D(a,b); f=max(0,min(1,sum((p[i]-a[i])*(b[i]-a[i]) for i in(0,1))/L/L)); q=[a[i]+f*(b[i]-a[i]) for i in(0,1)]; return D(p,q),f*L
three=lambda p:abs(p[0])>6.6 if p[1]<1.4168 else math.hypot(*p)>6.75
ep=lambda make,pts,oreb=.22,nxt=.9:make*pts+(1-make)*oreb*nxt
print('v0.1 scenario 1: |UA| at 1.3 s = %.3f m but d2 legs sum 6.7 m; A leg 0.9-1.3 s needs %.1f m/s; (-6.3,0.3) is three? %s'%(D((1.1,2.3),(-6.3,.3)),D((-5.2,4.6),(-6.3,.3))/.4,three((-6.3,.3))))
print('v0.1 scenario 3 L4 +-20%% floor %.0f ms, L5 floor %.0f ms'%(240*.8,200*.8))
print('--- S1 drive, help, corner')
S1=dict(U=[(0,(0,7.2)),(.4,(.1,7.0)),(1.1,(1.4,4.3)),(1.6,(1.1,2.4)),(2.45,(1.0,2.9))],
 A=[(0,(-5.2,4.6)),(.7,(-5.2,4.6)),(1.1,(-5.6,3.5)),(1.6,(-6.6,1.1)),(1.95,(-6.9,.3)),(2.95,(-6.9,.3))],
 B=[(0,(2.2,.8)),(.6,(2.4,.8)),(1.2,(3.4,.6)),(2.5,(3.4,.6))],
 d1=[(0,(0,6.1)),(.4,(-.25,6.0)),(1.1,(1.0,5.2)),(1.6,(1.1,3.5))],
 d2=[(0,(-4.3,3.9)),(.5,(-3.7,3.7)),(1.1,(-2.0,3.3)),(1.6,(.2,3.25))],
 d3=[(0,(1.7,1.4)),(1.1,(1.5,1.6)),(1.6,(1.1,1.5))])
tracks('S1',S1); P=lambda k,t:at(S1[k],t); tr=1.7; U,A=P('U',tr),(-6.9,.3); L=D(U,A); tf=L/11
print('1.6 s: |UA|=%.2f d2-U=%.2f d2-A=%.2f'%(D(P('U',1.6),P('A',1.6)),D(P('d2',1.6),P('U',1.6)),D(P('d2',1.6),P('A',1.6))))
chk('S1 triangle inequality',D(P('d2',1.6),P('U',1.6))+D(P('d2',1.6),P('A',1.6))>=D(P('U',1.6),P('A',1.6)))
chk('S1 A is behind the arc',three(A)); chk('S1 A set before the ball arrives',1.95<=tr+tf,'pass %.2f m at 11 m/s = %.2f s, arrives %.2f'%(L,tf,tr+tf))
off,al=line(P('d2',1.6),U,A); react=.30; reach=.95
chk('S1 lane open: d2 cannot reach the lane in time',off-reach>max(0,al/11-react)*5,'lane offset %.2f m, ball passes after %.2f s'%(off,al/11))
rel=tr+tf+.5; cov=max(0,rel-(tr+react))-.25; left=D(P('d2',1.6),A)-6.0*cov
chk('S1 closeout late: gap at A release > 1.8 m (c=0)',left>1.8,'gap %.2f m at %.2f s'%(left,rel))
lay,corner,b=ep(.42,2,.28),ep(.48,3),ep(.60,2); print('EP layup %.2f | pass A %.2f | pass B %.2f'%(lay,.93*corner-.07,.90*b-.10)); chk('S1 best = pass to A',.93*corner-.07>max(lay,.9*b-.1))
print('--- S2 ball screen, switch, post lob')
S2=dict(U=[(0,(1,7.4)),(1.7,(1,7.4)),(2.3,(-.9,6.4)),(3.1,(-2.6,5.4))],B=[(0,(3.2,2.6)),(.2,(3.2,2.6)),(.6,(2.7,3.3)),(1.25,(.75,5.7)),(1.6,(.25,6.4)),(1.85,(.25,6.4)),(2.4,(.35,5.5)),(3.1,(.6,2.9)),(4.0,(.6,2.2))],
 d1=[(0,(.8,6.35)),(1.7,(.8,6.35)),(2.3,(.6,5.3)),(3.1,(.7,1.5))],d3=[(0,(2.6,2.0)),(.6,(2.2,2.6)),(1.4,(.3,5.3)),(1.8,(-.1,5.3)),(2.3,(-1.3,5.0)),(3.1,(-2.1,4.5))],
 A=[(0,(-5.2,4.6)),(1.5,(-6.9,.3))],d2=[(0,(-4.3,3.6)),(1.5,(-3.2,1.4)),(3.4,(-3.0,1.4))])
tracks('S2',S2); chk('S2 screen legal: 12 ticks set before contact',1.6+.2<=1.85)
Q=lambda k,t:at(S2[k],t); tr=3.1; U,B=Q('U',tr),Q('B',4.0); L=D(U,B); h0,h1=2.1,2.6; T=.9; vz=(h1-h0+.5*9.81*T*T)/T; ap=h0+vz*vz/19.62
off,al=line(Q('d3',tr),U,B); tt=al/(L/T); hh=h0+vz*tt-4.905*tt*tt
print('lob %.2f m, T=%.2f s, apex %.2f m, passes nearest d3 (%.2f m off) at height %.2f m; v0.1 table allowed 0.6 s'%(L,T,ap,off,hh))
chk('S2 lob clears d3 standing reach 2.75 m',hh>2.75 or off>1.0); need=D(Q('d2',tr),B)-.95; mv=max(0,T-.30)*5-.5
chk('S2 d2 cannot intercept at the catch',need>mv,'needs %.2f m, covers %.2f m'%(need,mv)); print('A left open, B->A kick-out %.2f m = %.2f s'%(D(B,(-6.9,.3)),D(B,(-6.9,.3))/11))
print('EP U iso %.2f | B post via lob %.2f | A corner now %.2f (d2 still attached)'%(ep(.44,2),.88*ep(.60,2)-.12,.6*ep(.40,3)-.4))
print('--- S3 miss, rebound (landing from rebound.py: x=1.84 z=1.90 t=2.13 at 2.6 m)')
land=(1.84,1.90); tl=2.13; touch=1.25
S3=dict(U=[(0,(.5,5.8)),(.4,(.5,5.8)),(1.6,(.3,6.8)),(2.6,(.3,6.8))],B=[(0,(2.2,1.0)),(.3,(2.2,1.0)),(.9,(1.2,1.1)),(1.5,(1.2,1.2)),(2.05,(1.7,1.8))],d3=[(0,(1.5,1.2)),(.5,(1.7,1.5)),(1.5,(1.6,1.5)),(2.05,(2.0,2.0))],
 A=[(0,(-5.2,4.6)),(.9,(-5.0,4.4)),(2.2,(-3.5,4.2))],d1=[(0,(.4,4.8)),(1.5,(.7,4.2)),(2.1,(1.4,3.4))],d2=[(0,(-4.2,3.7)),(1.4,(-2.8,2.7)),(2.2,(-1.8,2.6))])
tracks('S3',S3)
for k in ('B','d3'): chk('S3 %s within 0.95 m reach of ball'%k,D(S3[k][-1][1],land)<.95,'%.2f m'%D(S3[k][-1][1],land))
loose=(1.6,3.0); t0=2.25
for k in ('d1','U','d2','A'): p=at(S3[k],t0); print('  %s to loose ball %.2f m -> earliest %.2f s'%(k,D(p,loose),.15+math.sqrt(2*D(p,loose)/7)))
chk('S3 first information about the bounce is after rim contact',touch+.20<1.5)
print('ALL PASS' if ok else 'SOME FAILED')
