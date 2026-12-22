"""Frame pacing metric on synthetic series. V=display refresh period, m=expected refreshes per frame."""
import random
def metric(series,V,m,q=0.0):
    act=[(d,s) for d,s in series if not s]; T=sum(d for d,_ in act)/1000
    k=[max(1,round((round(d/q)*q if q else d)/V)) for d,_ in act]; late=[max(0,x-m) for x in k]
    n=sorted(k); P=lambda p:n[min(len(n)-1,int(p*len(n)))]
    return dict(old33_per_min=round(sum(d>33 for d,_ in act)/T*60,1),late_per_min=round(sum(x>0 for x in late)/T*60,2),hitch_ms_s=round(sum(late)*V/T,2),p95=P(.95),p99=P(.99),stall=sum(d>250 for d,_ in act),suspended=len(series)-len(act))
def ser(n,base,j,seed=1):
    r=random.Random(seed); return [[base+r.uniform(-j,j),0] for _ in range(n)]
V=1000/60
def put(s,i,d,sus=0): s[i]=[d,sus]; return s
C=[('stable 60',ser(3600,V,.4),V,1),('stable 30',ser(1800,2*V,.4),V,2),('60 with 1 drop/min',put(ser(3600,V,.4),900,2*V),V,1),
('60 with 40 drops/min',[[2*V if i%90==0 else d,0] for i,(d,_) in enumerate(ser(3600,V,.4))],V,1),
('30 with 3 late/min',[[3*V if i in(300,900,1500) else d,0] for i,(d,_) in enumerate(ser(1800,2*V,.4))],V,2),
('30 with 400 ms stall',put(ser(1800,2*V,.4),700,400),V,2),('30, 20 s background (event logged)',put(ser(1800,2*V,.4),700,20000,1),V,2),
('30, 20 s gap, NO lifecycle event',put(ser(1800,2*V,.4),700,20000,0),V,2),('uneven 20/40 "30fps"',[[V if i%2 else 3*V,0] for i in range(1800)],V,2),
('stable 60 on 120 Hz',ser(3600,V,.4),V/2,2),('stable 30, 1 ms clock',ser(1800,2*V,.4),V,2)]
for n,s,v,m in C: print('%-36s'%n,metric(s,v,m,1.0 if 'clock' in n else 0))
