"""Scenario 3: shot from left wing (-5.2,4.6) doc coords -> geom (-4.6,-5.2). Landing where ball first descends through 2.6 m after a miss."""
import sys; sys.dont_write_bytecode=True
import random
from geom import *
def go(z1,z2,s=.16):
    fx,fy=-4.6,-5.2; d=math.hypot(fx,fy); ux,uy=-fx/d,-fy/d
    v,_,_=launch(d,2.3,4,s*z1,.6*s*z2); vx=v[0]*ux-v[1]*uy; vy=v[0]*uy+v[1]*ux
    p=[fx,fy,2.3]; t=0; T0=(d-.8)/math.hypot(vx,vy)
    p=[fx+vx*T0,fy+vy*T0,2.3+v[2]*T0-.5*G*T0*T0]; r=fly(p,[vx,vy,v[2]-G*T0],R_FIX,hz=60,zstop=2.6)
    return r,T0+r['t'],d/math.hypot(vx,vy)
rng=random.Random(5); L=[]
for i in range(3000):
    a,b=rng.gauss(0,1),rng.gauss(0,1); r,t,tf=go(a,b)
    if not r['score'] and r['touch']: L.append((r['p'][1],-r['p'][0],t,a,b,sorted(r['touch'])))
q=lambda i,p:sorted(x[i] for x in L)[int(p*len(L))]
print('flight to hoop centre %.2f s; misses with contact %d of 3000'%(tf,len(L)))
for i,n in enumerate(('x','z','t')): print(n,'P10/50/90: %.2f %.2f %.2f'%(q(i,.1),q(i,.5),q(i,.9)))
print('right-side (x>0) share %.2f'%(sum(x[0]>0 for x in L)/len(L)))
for x in [y for y in L if y[0]>.8 and y[1]>.6][:6]: print('example x=%.2f z=%.2f t=%.2f z1=%.2f z2=%.2f %s'%x)
