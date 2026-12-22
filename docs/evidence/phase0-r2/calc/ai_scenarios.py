"""R2-B3. The three worked AI scenarios with start / stop speeds, braking and direction changes checked (kinematics.py).
Knots: (t, x, z, vx, vz), metres and seconds, hoop at (0,0). PASS means the motion is possible, not that the AI can do it."""
import sys; sys.dont_write_bytecode=True
from kinematics import *
D=math.dist; ok=True
def chk(n,c,x=''):
    global ok; ok&=bool(c); print(('PASS ' if c else 'FAIL ')+n,x)
def line(p,a,b):
    L=D(a,b); f=max(0,min(1,sum((p[i]-a[i])*(b[i]-a[i]) for i in(0,1))/L/L)); q=[a[i]+f*(b[i]-a[i]) for i in(0,1)]; return D(p,q),f*L
three=lambda p:abs(p[0])>6.6 if p[1]<1.4168 else math.hypot(*p)>6.75
ep=lambda make,pts,oreb=.22,nxt=.9:make*pts+(1-make)*oreb*nxt
S1=dict(
 U=[(0, 0, 7.2, 0.0, 0.0), (0.4, 0.1, 7.0, 1.05, -0.9), (1.3, 1.4, 4.4, 0.28, -4.69), (2.1, 1.1, 2.5, 0.0, 0.0), (3.1, 1.1, 2.5, 0.0, 0.0)],
 A=[(0, -5.2, 4.6, 0.0, 0.0), (0.7, -5.2, 4.6, 0.0, 0.0), (1.2, -5.6, 3.6, -1.58, -4.01), (1.8, -6.6, 1.3, -1.08, -2.75), (2.4, -6.9, 0.3, 0.0, 0.0), (3.1, -6.9, 0.3, 0.0, 0.0)],
 B=[(0, 2.2, 0.8, 0.0, 0.0), (0.6, 2.4, 0.8, 1.21, -0.16), (1.5, 3.4, 0.6, 0.0, 0.0), (3.1, 3.4, 0.6, 0.0, 0.0)],
 d1=[(0, 0, 6.1, 0.0, 0.0), (0.4, -0.2, 6.05, -0.11, -0.26), (1.3, 1.0, 5.3, 1.08, -2.23), (1.8, 1.15, 3.9, -0.19, -2.64), (2.4, 1.1, 3.2, 0.0, 0.0)],
 d2=[(0, -4.3, 3.9, 0.0, 0.0), (0.9, -2.35, 3.65, 5.0, -0.4), (1.8, 0.2, 3.52, 0.0, 0.0)],
 d3=[(0, 1.7, 1.4, 0.0, 0.0), (1.2, 1.5, 1.6, -1.12, -0.38), (1.8, 1.1, 1.4, 0.0, 0.0)]
)
S2=dict(
 U=[(0, 1, 7.4, 0.0, 0.0), (2.0, 1, 7.4, 0.0, 0.0), (2.45, 0.45, 7.1, -1.96, -1.42), (3.0, -0.9, 6.4, -3.65, -1.83), (3.8, -2.6, 5.4, 0.0, 0.0), (4.7, -2.6, 5.4, 0.0, 0.0)],
 B=[(0, 3.2, 2.6, 0.0, 0.0), (0.2, 3.2, 2.6, 0.0, 0.0), (0.9, 2.05, 4.05, -3.7, 3.67), (1.5, 0.55, 5.5, -0.78, 2.24), (2.1, 0.25, 6.4, 0.0, 0.0), (2.45, 0.25, 6.4, 0.0, 0.0), (3.05, 0.4, 5.25, -0.19, -3.64), (3.8, 0.6, 2.9, 0.14, -2.1), (4.5, 0.6, 2.2, 0.0, 0.0), (4.7, 0.6, 2.2, 0.0, 0.0)],
 d1=[(0, 0.8, 6.35, 0.0, 0.0), (2.45, 0.8, 6.35, 0.0, 0.0), (3.05, 1.0, 5.0, 0.66, -4.5), (3.65, 1.05, 2.5, -1.12, -3.69), (4.2, 0.75, 1.5, 0.0, 0.0), (4.7, 0.75, 1.5, 0.0, 0.0)],
 d3=[(0, 2.6, 2.0, 0.0, 0.0), (0.8, 1.9, 3.1, -2.46, 3.2), (1.8, 0.1, 5.1, 0.0, 0.0), (2.45, -0.2, 5.2, -1.08, -0.08), (3.1, -1.3, 5.0, -1.41, -0.52), (3.8, -2.1, 4.5, 0.0, 0.0), (4.7, -2.1, 4.5, 0.0, 0.0)],
 A=[(0, -5.2, 4.6, 0.0, 0.0), (0.9, -6.1, 2.4, -1.84, -4.49), (1.8, -6.9, 0.3, 0.0, 0.0), (4.7, -6.9, 0.3, 0.0, 0.0)],
 d2=[(0, -4.3, 3.6, 0.0, 0.0), (1.5, -3.2, 1.4, 0.0, 0.0), (4.1, -3.0, 1.4, 0.0, 0.0)]
)
S3=dict(
 U=[(0, 0.5, 5.8, 0.0, 0.0), (0.4, 0.5, 5.8, 0.0, 0.0), (1.6, 0.3, 6.8, 0.0, 0.0), (2.6, 0.3, 6.8, 0.0, 0.0)],
 B=[(0, 2.2, 1.0, 0.0, 0.0), (0.2, 2.2, 1.0, 0.0, 0.0), (1.05, 1.2, 1.15, 0.0, 0.0), (1.4, 1.2, 1.15, 0.0, 0.0), (2.0, 1.5, 1.65, 0.5, 0.83)],
 d3=[(0, 1.5, 1.2, 0.0, 0.0), (0.6, 1.75, 1.6, 0.0, 0.0), (1.4, 1.75, 1.6, 0.0, 0.0), (2.0, 2.0, 1.95, 0.42, 0.58)],
 A=[(0, -5.2, 4.6, 0.0, 0.0), (0.9, -5.0, 4.4, 0.0, 0.0), (2.2, -3.5, 4.2, 0.0, 0.0)],
 d1=[(0, 0.4, 4.8, 0.0, 0.0), (1.4, 0.7, 4.2, 0.0, 0.0), (2.1, 1.3, 3.5, 1.72, -2.0)],
 d2=[(0, -4.2, 3.7, 0.0, 0.0), (1.4, -2.8, 2.7, 0.0, 0.0), (2.2, -1.8, 2.6, 2.58, -0.31)]
)

N_=None
# --- R1 legs that the Reviewer proved impossible. They must stay FAIL. A stated stop has speed 0; an unstated speed is None (best case).
BAD={'S1 A to the corner, set at 1.95':('A',[(1.6,-6.6,1.1,N_,N_),(1.95,-6.9,.3,0,0)]),
 'S2 B sprint to the screen, set at 1.6':('B',[(.2,3.2,2.6,0,0),(1.6,.25,6.4,0,0)]),
 'S2 U from standstill around the screen':('U',[(1.7,1,7.4,0,0),(2.3,-.9,6.4,N_,N_)])}
# complete R1 tracks: speed is 0 where R1 kept the player on one spot, otherwise unknown
R1=dict(S1=dict(U=[(0,(0,7.2)),(.4,(.1,7.0)),(1.1,(1.4,4.3)),(1.6,(1.1,2.4)),(2.45,(1.0,2.9))],
 A=[(0,(-5.2,4.6)),(.7,(-5.2,4.6)),(1.1,(-5.6,3.5)),(1.6,(-6.6,1.1)),(1.95,(-6.9,.3)),(2.95,(-6.9,.3))],
 B=[(0,(2.2,.8)),(.6,(2.4,.8)),(1.2,(3.4,.6)),(2.5,(3.4,.6))],
 d1=[(0,(0,6.1)),(.4,(-.25,6.0)),(1.1,(1.0,5.2)),(1.6,(1.1,3.5))],
 d2=[(0,(-4.3,3.9)),(.5,(-3.7,3.7)),(1.1,(-2.0,3.3)),(1.6,(.2,3.25))],
 d3=[(0,(1.7,1.4)),(1.1,(1.5,1.6)),(1.6,(1.1,1.5))]),
S2=dict(U=[(0,(1,7.4)),(1.7,(1,7.4)),(2.3,(-.9,6.4)),(3.1,(-2.6,5.4))],B=[(0,(3.2,2.6)),(.2,(3.2,2.6)),(.6,(2.7,3.3)),(1.25,(.75,5.7)),(1.6,(.25,6.4)),(1.85,(.25,6.4)),(2.4,(.35,5.5)),(3.1,(.6,2.9)),(4.0,(.6,2.2))],
 d1=[(0,(.8,6.35)),(1.7,(.8,6.35)),(2.3,(.6,5.3)),(3.1,(.7,1.5))],d3=[(0,(2.6,2.0)),(.6,(2.2,2.6)),(1.4,(.3,5.3)),(1.8,(-.1,5.3)),(2.3,(-1.3,5.0)),(3.1,(-2.1,4.5))],
 A=[(0,(-5.2,4.6)),(1.5,(-6.9,.3))],d2=[(0,(-4.3,3.6)),(1.5,(-3.2,1.4)),(3.4,(-3.0,1.4))]),
S3=dict(U=[(0,(.5,5.8)),(.4,(.5,5.8)),(1.6,(.3,6.8)),(2.6,(.3,6.8))],B=[(0,(2.2,1.0)),(.3,(2.2,1.0)),(.9,(1.2,1.1)),(1.5,(1.2,1.2)),(2.05,(1.7,1.8))],d3=[(0,(1.5,1.2)),(.5,(1.7,1.5)),(1.5,(1.6,1.5)),(2.05,(2.0,2.0))],
 A=[(0,(-5.2,4.6)),(.9,(-5.0,4.4)),(2.2,(-3.5,4.2))],d1=[(0,(.4,4.8)),(1.5,(.7,4.2)),(2.1,(1.4,3.4))],d2=[(0,(-4.2,3.7)),(1.4,(-2.8,2.7)),(2.2,(-1.8,2.6))]))
def r1track(w):
    n=len(w); st=[(i+1<n and w[i+1][1]==w[i][1]) or (i and w[i-1][1]==w[i][1]) for i in range(n)]
    return [(t,*p,0. if st[i] else N_,0. if st[i] else N_) for i,(t,p) in enumerate(w)]
def tracks(n,S):
    for p,k in S.items(): r,x=judge(k,VM[p]); chk('%s %s motion'%(n,p),r=='PASS','%s speed/speed-up/brake/vector use %s'%(r,x))
    T=max(k[-1][0] for k in S.values()); m=min((D(at(S[a],t/50)[0],at(S[b],t/50)[0]),a+'-'+b,t/50) for t in range(int(T*50)+1) for a in S for b in S if a<b)
    chk(n+' bodies do not overlap (centres >= 0.48 m)',m[0]>=.48,'closest %.2f m %s at %.2f s'%m)
if __name__=='__main__':
    print('caps: speed',VM,'| speeding up %.1f, braking %.1f m/s2, vector sum the same'%(ACC,DEC)); print('--- R1 failure fixtures')
    for n,(p,k) in BAD.items(): r,x=judge(k,VM[p]); chk('rejected: '+n,r=='FAIL',x)
    r1bad=[(s,p,x) for s,S in R1.items() for p,w in S.items() for x in impossible(r1track(w),VM[p])]
    print('all impossible legs in the R1 tracks:'); [print('  ',*x) for x in r1bad]; chk('R1 scenarios 1 and 2 are rejected as a whole',{'S1','S2'}<={x[0] for x in r1bad})
    print('--- S1 drive, help, corner'); tracks('S1',S1); P=lambda k,t:at(S1[k],t)[0]; tr=1.8; U,A=P('U',tr),(-6.9,.3); L=D(U,A); tf=L/11; tc=tr+tf
    print('at pass %.2f s: U=(%.2f,%.2f) |UA|=%.2f d2-U=%.2f d2-A target=%.2f d1-U=%.2f'%(tr,*U,L,D(P('d2',tr),U),D(P('d2',tr),A),D(P('d1',tr),U)))
    chk('S1 A is behind the arc',three(A)); chk('S1 A is set before the ball arrives',2.4<=tc,'pass %.2f m at 11 m/s = %.2f s, arrives %.2f'%(L,tf,tc))
    off,al=line(P('d2',tr),U,A); react=.30; chk('S1 lane: ball passes d2 before a 300 ms reaction and an arm (0.95 m) does not already cover it',al/11<react and off>.95,'offset %.2f m, passes after %.2f s'%(off,al/11))
    rel=tc+.5; cov=maxdist(rel-tr-react,0,None,VM['d2']); gap=D(P('d2',tr),A)-cov; chk('S1 closeout is late: gap at A release > 1.8 m (c=0)',gap>1.8,'d2 covers at most %.2f m by %.2f s, gap %.2f m'%(cov,rel,gap))
    lay,co,bb=ep(.42,2,.28),ep(.48,3),ep(.60,2); a,b=.93*co-.07,.90*bb-.10; print('EP layup %.2f | pass A %.2f | pass B %.2f'%(lay,a,b)); chk('S1 best = pass to A',a>max(lay,b))
    print('--- S2 ball screen, switch, post lob'); tracks('S2',S2); Q=lambda k,t:at(S2[k],t)[0]
    hit=next(t/100 for t in range(200,400) if D(Q('U',t/100),Q('B',t/100))<.75); chk('S2 screen legal: 12 ticks set before U uses it',2.1+.2<=hit,'set 2.10, legal 2.30, U within 0.75 m at %.2f'%hit)
    tr=3.8; T=.9; U,B=Q('U',tr),Q('B',tr+T); L=D(U,B); h0,h1=2.1,2.6; vz=(h1-h0+.5*9.81*T*T)/T; ap=h0+vz*vz/19.62; off,al=line(Q('d3',tr),U,B); tt=al/(L/T); hh=h0+vz*tt-4.905*tt*tt
    chk('S2 lob clears d3 standing reach 2.75 m',hh>2.75 or off>1.,'%.2f m, T=%.2f s, apex %.2f m, %.2f m from d3 at height %.2f m'%(L,T,ap,off,hh))
    chk('S2 B is standing at the catch point in time',S2['B'][-2][0]<=tr+T); need=D(Q('d2',tr),B)-.95; mv=maxdist(T-.30,0,None,VM['d2']); chk('S2 d2 cannot reach the catch point first',need>mv,'needs %.2f m, covers at most %.2f m'%(need,mv))
    chk('S2 d1 is on the hoop side of B at the catch',math.hypot(*Q('d1',tr+T))<math.hypot(*B),'%.2f m from B'%D(Q('d1',tr+T),B)); k=D(B,(-6.9,.3)); d2c=maxdist(k/11+.5-.3,0,None,VM['d2']); g=D(B,(-6.9,.3))-1.0-d2c
    print('if d2 has doubled B, kick-out to A %.2f m = %.2f s; d2 gap at A release about %.2f m'%(k,k/11,g)); e1,e2,e3=ep(.44,2),.88*ep(.60,2)-.12,.6*ep(.40,3)-.4
    print('EP U iso %.2f | B post via lob %.2f | A corner now %.2f (d2 still attached)'%(e1,e2,e3)); chk('S2 is reported as a near tie, below the 0.12 switching threshold',abs(e1-e2)<.12)
    print('--- S3 miss, rebound (landing from rebound.py: x=1.84 z=1.90 t=2.13 at 2.6 m)'); tracks('S3',S3); land=(1.84,1.90); touch=1.25; info=touch+.12
    for p in('B','d3'):
        k=S3[p]; i=[q[0] for q in k].index(1.4); chk('S3 %s: standing until rim information (%.2f s), then in reach'%(p,info),k[i][3:]==(0.,0.) and k[i][0]>=info and D(k[-1][1:3],land)<.95,'%.2f m from landing at %.2f s'%(D(k[-1][1:3],land),k[-1][0]))
    loose=(1.6,3.0); t0=2.25; e={p:.15+mintime(max(0,D(at(S3[p],t0)[0],loose)-.3),VM[p]) for p in('d1','U','d2','A')}; print('earliest at the loose ball (0.15 s + acceleration, 0.3 m reach):',{p:round(x,2) for p,x in e.items()}); chk('S3 only d1 should chase: next team-mate is > 0.25 s later',e['d2']-e['d1']>.25)
    print('ALL PASS' if ok else 'SOME FAILED'); sys.exit(not ok)
