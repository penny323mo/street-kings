"""R2-I1. Frame pacing on synthetic series. V=display refresh interval, T=target frame interval, m=T/V.
late refreshes = max(0,k-m); hitch duration = max(0,k-m)*V. An early frame can never cancel a late one.
P95 / P99 pass when k is exactly m refreshes. This is a metric test on synthetic data, not a device measurement."""
import sys; sys.dont_write_bytecode=True
import random
def metric(series,V,m,net=False):
    act=[d for d,s in series if not s]; T=sum(act)/1000; k=[max(1,round(d/V)) for d in act]
    late=[x-m if net else max(0,x-m) for x in k]; n=sorted(k); P=lambda p:n[min(len(n)-1,int(p*len(n)))]
    return dict(late_per_min=round(sum(x>0 for x in late)/T*60,2),hitch_ms_s=round(max(0,sum(late))*V/T,2),early=sum(x<m for x in k),p95=P(.95),p99=P(.99),stall=sum(d>250 for d in act),suspended=len(series)-len(act))
LIM={60:(1,.3),30:(3,.9)}       # late/min, hitch ms/s: native 60 row and Safari stable-30 row of docs/12 (the latter still PENDING)
def verdict(r,m,fps): return r['late_per_min']<=LIM[fps][0] and r['hitch_ms_s']<=LIM[fps][1]+.005 and r['p95']==r['p99']==m and not r['stall']
def ser(n,base,j,seed=1): r=random.Random(seed); return [[base+r.uniform(-j,j),0] for _ in range(n)]
def put(s,at): 
    for i,d,x in at: s[i]=[d,x]
    return s
def vrr(presented,T,tol):       # variable refresh: no fixed grid, so use the lateness of each frame directly
    late=[max(0,d-T) if d-T>tol else 0 for d in presented]; t=sum(presented)/1000; return round(sum(x>0 for x in late)/t*60,2),round(sum(late)/t,2)
if __name__=='__main__':
    ok=True; H=1000/60; V={60:H,120:H/2}; J=.4
    print('m by mode:',{'%d FPS on %d Hz'%(f,h):(1000/f)/(1000/h) for f in (60,30) for h in (60,120)})
    C=[]
    for fps in (60,30):
        for hz in (60,120):
            T=1000/fps; v=V[hz]; m=round(T/v); n=fps*60; L='%d FPS on %d Hz: '%(fps,hz); q=LIM[fps][0]
            C+=[(L+'stable',ser(n,T,J),v,m,fps,True),(L+'one refresh late, %d/min'%q,put(ser(n,T,J),[(100+i*200,T+v,0) for i in range(q)]),v,m,fps,True),(L+'one refresh late, 40/min',put(ser(n,T,J),[(10+i*40,T+v,0) for i in range(40)]),v,m,fps,False),
                (L+'400 ms stall',put(ser(n,T,J),[(700,400,0)]),v,m,fps,False),(L+'20 s background with event',put(ser(n,T,J),[(700,20000,1)]),v,m,fps,True),(L+'20 s gap without event',put(ser(n,T,J),[(700,20000,0)]),v,m,fps,False)]
            if m>1: C.append((L+'alternating early/late (average is right)',[[T-v if i%2 else T+v,0] for i in range(n)],v,m,fps,False))
    for n,s,v,m,f,w in C:
        r=metric(s,v,m); g=verdict(r,m,f); ok&=g==w; print(('PASS ' if g==w else 'FAIL ')+'%-58s -> %s'%(n,'accepted' if g else 'rejected'),r)
    for n,s,v,m,f,w in C:
        if 'alternating' in n: h=metric(s,v,m)['hitch_ms_s']; e=abs(h-1000*v/(2*1000/f))<.5; ok&=e; print(('PASS ' if e else 'FAIL ')+'hitch time of '+n,h,'ms/s = half the frames x one refresh')
    bad=[n for n,s,v,m,f,w in C if (lambda r:(r['hitch_ms_s']<=LIM[f][1]+.005))(metric(s,v,m,net=True)) and not w and 'alternating' in n]
    ok&=len(bad)==3; print(('PASS ' if len(bad)==3 else 'FAIL ')+'mutant (early cancels late) would hide the hitch time of',bad)
    r=random.Random(3); T=1000/60; a=[T+r.uniform(-.3,.3) for _ in range(3600)]; b=a[:]; b[500]=T+4.2; b[501]=T-4.2; c=a[:]
    for i in range(0,3600,90): c[i]=T+4.2
    print('variable refresh, 60 target, tolerance 1 ms: stable %s | one frame 4.2 ms late then early %s | 40 such/min %s'%(vrr(a,T,1),vrr(b,T,1),vrr(c,T,1))); q=vrr(b,T,1); w=[metric([[d,0] for d in x],V[120],2) for x in (b,c)]
    e=q[1]>0 and vrr(a,T,1)==(0,0); ok&=e; print(('PASS ' if e else 'FAIL ')+'grid metric at 120 Hz rounds a 4.2 ms slip to',w[1]['late_per_min'],'late/min; raw lateness must be stored as well')
    print('ALL PASS' if ok else 'SOME FAILED'); sys.exit(not ok)
