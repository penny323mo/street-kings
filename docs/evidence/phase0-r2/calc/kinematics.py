"""R2-B3. Two independent tests for a player track of knots (t, x, z, vx, vz); velocity None = not stated.
1. impossible(): NECESSARY condition. Straight-line distance between any two knots must not exceed the bang-coast-bang maximum.
2. feasible(): SUFFICIENT condition. The cubic Hermite path through the knots keeps speed, speeding-up, braking and total vector
   acceleration (so also every change of direction) inside the caps. Acceleration is linear in time on a cubic, |a| peaks at knots.
A track passes only when 1 finds nothing and 2 holds. "Neither" is reported as UNPROVEN and counts as a failure."""
import sys; sys.dont_write_bytecode=True
import math
VM=dict(U=6.6,A=6.4,B=5.8,d1=6.6,d2=6.4,d3=5.8)
ACC=9.0   # speeding up, m/s^2
DEC=9.0   # braking, m/s^2. The 0.45 s hard stop of docs/06 needs 11.1 and a dedicated plant clip; it is not used to rescue a scenario.
def maxdist(T,v0,v1,V):
    """largest distance in time T; v0 / v1 None = free"""
    a=V if v0 is None else v0; b=V if v1 is None else v1
    if a+ACC*T<b or b+DEC*T<a:                # end speed cannot be met: bound by what one phase allows
        return .5*(a+min(V,a+ACC*T))*T if a<b else .5*(b+min(V,b+DEC*T))*T
    p=min(V,(ACC*DEC*T+DEC*a+ACC*b)/(ACC+DEC)); t1=(p-a)/ACC; t3=(p-b)/DEC
    return (a+p)/2*t1+p*(T-t1-t3)+(p+b)/2*t3
def mintime(D,V,v0=0.0,v1=None):
    lo,hi=0.0,20.0
    for _ in range(60):
        m=(lo+hi)/2; lo,hi=(lo,m) if maxdist(m,v0,v1,V)>=D else (m,hi)
    return hi
def rest(k): return [None if q[3] is None else math.hypot(q[3],q[4]) for q in k]
def impossible(k,V):
    s=rest(k); out=[]
    for i in range(len(k)):
        for j in range(i+1,len(k)):
            D=math.dist(k[i][1:3],k[j][1:3]); M=maxdist(k[j][0]-k[i][0],s[i],s[j],V)
            if D>M+1e-9: out.append('%.2f-%.2f s needs %.4f m, at most %.4f m'%(k[i][0],k[j][0],D,M))
    return out
def at(k,t):
    if t<=k[0][0]: return k[0][1:3],(0.,0.),(0.,0.)
    for a,b in zip(k,k[1:]):
        if t<=b[0]:
            T=b[0]-a[0]; u=(t-a[0])/T; P=[];V=[];A=[]
            for i in(0,1):
                p,q,m,n=a[1+i],b[1+i],a[3+i]*T,b[3+i]*T; c3=2*p-2*q+m+n; c2=-3*p+3*q-2*m-n
                P.append(p+m*u+c2*u*u+c3*u**3); V.append((m+2*c2*u+3*c3*u*u)/T); A.append((2*c2+6*c3*u)/T/T)
            return tuple(P),tuple(V),tuple(A)
    return k[-1][1:3],(0.,0.),(0.,0.)
def loads(k,V):
    """worst ratio to each cap: speed, speeding up, braking, vector"""
    r=[0,0,0,0]
    for a,b in zip(k,k[1:]):
        for n in range(41):
            t=a[0]+(b[0]-a[0])*min(1,max(1e-9,n/40)); _,v,c=at([a,b],t); s=math.hypot(*v); m=math.hypot(*c); al=(v[0]*c[0]+v[1]*c[1])/s if s>1e-6 else m
            r=[max(r[0],s/V),max(r[1],al/ACC),max(r[2],-al/DEC),max(r[3],m/max(ACC,DEC))]
    return r
def feasible(k,V): return all(q[3] is not None for q in k) and max(loads(k,V))<=1+1e-9
def judge(k,V):
    bad=impossible(k,V)
    return ('FAIL',bad) if bad else ('PASS',['%.2f'%x for x in loads(k,V)]) if feasible(k,V) else ('UNPROVEN',['%.2f'%x for x in loads(k,V)] if all(q[3] is not None for q in k) else [])
