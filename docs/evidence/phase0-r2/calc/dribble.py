"""Dribble airtime in 60 Hz ticks, and what a 16-tick hand change would really need."""
import sys; sys.dont_write_bytecode=True
import math
G=9.81;R=.1155
def air(h0,h1,e,vr):
    up=math.sqrt(vr*vr+2*G*(h1-R)); dn=up/e; v0=math.sqrt(max(0,dn*dn-2*G*(h0-R))); ok=dn*dn>=2*G*(h0-R)
    return ((dn-v0)/G+(up-vr)/G)*60,v0,ok
for e in (.76,.78):
    print('COR',e,[('h=%.2f'%h,'%.2f ticks'%air(h,h,e,.5)[0],'push %.2f m/s'%air(h,h,e,.5)[1]) for h in (.55,.75,.95)])
print('v0.1 slot: 4+8+4=16 ticks; at 0.88 playback = %.1f ticks'%(16/.88))
for h in (.55,.75,.95):
    for lim in (16,18.18,20):
        vr=.5
        while air(h,h,.78,vr)[0]>lim: vr+=.01
        print('  h=%.2f fits %.1f ticks only if caught at %.1f m/s upward, pushed at %.1f m/s'%(h,lim,vr,air(h,h,.78,vr)[1]))
print('proposed crossover release/catch heights (COR .78, catch 1.0 m/s):')
for n,a,b in (('hand change',.62,.62),('crossover',.55,.55),('behind back',.70,.70),('high walk',.95,.95)):
    t,v,_=air(a,b,.78,1.0); print('  %-12s air %.1f ticks push %.2f'%(n,t,v))
print('sprint pelvis travel per tick at 7.0 m/s: %.1f cm'%(700/60))
