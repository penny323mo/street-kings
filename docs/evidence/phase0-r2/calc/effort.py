"""Phase 1 effort and MVP roll-up. All inputs are ESTIMATES; prints only arithmetic."""
import sys; sys.dont_write_bytecode=True
L=('optimistic','normal','conservative')
own={'T00':(2,4),'T01':(.5,.5),'T02':(1,1),'T03':(3,6),'T04':(1,1),'T05':(.5,.5),'T06':(.5,.5),'T07':(0,0),'T08':(1,1),'T09':(1,1),'T10':(2,3),'T11':(.5,.5),'T12':(1,1),'T13':(2,2),'T14':(3,5),'T15':(3,4),'T16':(2,3),'T17':(1,1),'T18':(1,1),'T19':(1,3),'T20':(.5,.5),'T21':(1.5,2),'T22':(.5,1),'T23':(1,2)}
lo=sum(a for a,_ in own.values()); hi=sum(b for _,b in own.values()); print('owner hands-on + review from task table: %.1f-%.1f h'%(lo,hi))
ops=(lo,(lo+hi)/2,hi); clean=(33,66,110); share=(.3,.5,1.0); rework=(.15,.30,.50)
P1=[]
for i,n in enumerate(L):
    c=clean[i]*share[i]; r=(ops[i]+c)*rework[i]; P1.append(ops[i]+c+r); print('%-12s ops/review %.0f + owner share of cleanup %.0f (of %d) + rework %.0f = %.0f h = %.1f weeks at 8 h'%(n,ops[i],c,clean[i],r,P1[i],P1[i]/8))
print('agent active output: 24 tasks x 30k-100k tokens x 7.25 s/1k = %.1f-%.1f h'%(24*30*7.25/3600,24*100*7.25/3600))
v1=dict(P2=(30,55,95),P3=(50,80,145),P4=(80,145,255),P5=(30,55,95)); extra=((70-22)*1.5*.3,((82-22)*3*.5),(95-22)*5*1.0)
for i,n in enumerate(L):
    b=P1[i]+sum(v[i] for v in v1.values()); print('%-12s MVP: new P1 + v0.1 P2-P5 = %.0f h (%.0f wk); plus un-budgeted cleanup of the other MVP clips up to %.0f h -> %.0f h (%.0f wk)'%(n,b,b/8,extra[i],b+extra[i],(b+extra[i])/8))
