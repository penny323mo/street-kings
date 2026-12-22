"""Shot timing judgement error when the release time is taken from frame-quantised receipt."""
import random,math
g=lambda t:0 if abs(t)<=25 else 1 if abs(t)<=66 else 2
def run(fps,mode,n=100000):
    r=random.Random(7); F=1000/fps; bad=0; e=[]
    for _ in range(n):
        t=r.uniform(-100,100); ph=r.uniform(0,F); rec=math.ceil((t+ph)/F)*F-ph
        x={'receipt':rec,'receipt-half':rec-F/2,'stamp +-1ms':t+r.uniform(-1,1),'stamp exact':t}[mode]
        bad+=g(x)!=g(t); e.append(abs(x-t))
    e.sort(); return 100*bad/n,e[int(.95*n)]
for m in ('receipt','receipt-half','stamp +-1ms','stamp exact'): print('%-13s'%m,' '.join('%d FPS: misjudged %4.1f%%, P95 err %4.1f ms |'%((f,)+run(f,m)) for f in (30,60,120)))
