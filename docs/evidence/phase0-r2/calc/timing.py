"""R2-I1. OFFLINE MODEL of shot-timing misjudgement: true error uniform in +-100 ms, frame phase uniform. Not a device measurement.
Second part: how much of the 4 ms budget the touch digitiser alone can use."""
import sys; sys.dont_write_bytecode=True
import random,math
g=lambda t:0 if abs(t)<=25 else 1 if abs(t)<=66 else 2
def p95(e): e=sorted(e); return e[int(.95*len(e))]
def run(fps,mode,n=100000,dist='uniform'):
    r=random.Random(7); F=1000/fps; bad=0; e=[]
    for _ in range(n):
        t=r.uniform(-100,100) if dist=='uniform' else r.gauss(0,dist); ph=r.uniform(0,F); rec=math.ceil((t+ph)/F)*F-ph
        x={'receipt':rec,'receipt-half':rec-F/2,'stamp +-1ms':t+r.uniform(-1,1),'stamp exact':t}[mode]; bad+=g(x)!=g(t); e.append(abs(x-t))
    return 100*bad/n,p95(e)
if __name__=='__main__':
    for m in ('receipt','receipt-half','stamp +-1ms','stamp exact'): print('%-13s'%m,' '.join('%d FPS: misjudged %4.1f%%, P95 err %4.1f ms |'%((f,)+run(f,m)) for f in (30,60,120)))
    print('sensitivity, receipt time, normal timing error sd 27 / 44 / 75 ms:',' '.join('%d FPS %s'%(f,'/'.join('%.1f%%'%run(f,'receipt',dist=s)[0] for s in (27,44,75))) for f in (30,60,120)))
    r=random.Random(11); n=200000
    for hz in (60,120,240):
        F=1000/hz; d=[r.uniform(0,F)-F/2 for _ in range(n)]
        for name,sd in (('digitiser sampling only',0),('+ 1 ms (sd) instrument',1.0),('+ 240 fps camera (4.17 ms frames, both ends)',None)):
            e=[abs(x+(r.gauss(0,sd) if sd is not None else r.uniform(-2.083,2.083)+r.uniform(-2.083,2.083))) for x in d]; print('  touch sampling %3d Hz %-46s P95 %.2f ms after removing the constant offset'%(hz,name,p95(e)))
    a,b=run(60,'stamp exact'),run(30,'stamp exact'); ok=a[0]==b[0]==0; print('PASS' if ok else 'FAIL','exact event time is judged identically at any FPS'); sys.exit(not ok)
