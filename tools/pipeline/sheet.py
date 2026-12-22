"""Contact sheet of stick figures: sheet.py out.png name[:start:end[:step]] ...  (one row per clip; heading-aligned 3/4 view)"""
import sys, numpy as np
from PIL import Image, ImageDraw
D='/Volumes/Ext/GameProjects/StreetKings/source-assets/derived/npz/'
L=[('hip','abdomen'),('abdomen','chest'),('chest','neck'),('neck','head'),('chest','lCollar'),('lCollar','lShldr'),('lShldr','lForeArm'),('lForeArm','lHand'),('chest','rCollar'),('rCollar','rShldr'),('rShldr','rForeArm'),('rForeArm','rHand'),('hip','lThigh'),('lThigh','lShin'),('lShin','lFoot'),('hip','rThigh'),('rThigh','rShin'),('rShin','rFoot')]
def load(n):
    z=np.load(D+n+'.npz'); nm=list(z['names']); H=z['H']; R=z['D']
    tip={}
    for b in ('lHand','rHand','lFoot','rFoot','head'):
        i=nm.index(b); v=(z['rest_tail'][i]-z['rest_head'][i]); v=v/np.linalg.norm(v)*(0.17 if 'Hand' in b else .2); tip[b]=H[:,i]+np.einsum('fij,j->fi',R[:,i],v)
    return nm,H,R,tip
def heading(nm,H):
    a=H[:,nm.index('lThigh')]-H[:,nm.index('rThigh')]; b=H[:,nm.index('lShldr')]-H[:,nm.index('rShldr')]; v=a+b
    f=np.stack([v[:,2]*-1,v[:,0]],1)           # forward = left x up ... (x,z)
    f=np.stack([-v[:,2],v[:,0]],1); return np.arctan2(f[:,0],f[:,1])
if __name__=='__main__':
    rows=sys.argv[2:]; W,Hh,N=92,150,17
    im=Image.new('RGB',(W*N+4,Hh*len(rows)),(24,26,34)); d=ImageDraw.Draw(im)
    for r,s in enumerate(rows):
        p=s.split(':'); nm,H,R,tip=load(p[0]); n=len(H); a=int(p[1]) if len(p)>1 else 0; b=int(p[2]) if len(p)>2 else n-1
        st=float(p[3]) if len(p)>3 else max(1,(b-a)/(N-1)); yaw=heading(nm,H); hip=H[:,0]
        for k in range(N):
            f=int(round(a+k*st))
            if f>b or f>=n: break
            y=yaw[f] if len(p)<=4 else yaw[a]
            c,sn=np.cos(-y+0.6),np.sin(-y+0.6)
            def P(q):
                q=q-np.array([hip[f,0],0,hip[f,2]]); x=c*q[0]+sn*q[2]; return (k*W+W/2+x*68, r*Hh+Hh-14-q[1]*66)
            for u,v in L:
                col=(90,200,255) if v[0]=='l' else (255,140,80) if v[0]=='r' else (230,230,230)
                d.line([P(H[f,nm.index(u)]),P(H[f,nm.index(v)])],fill=col,width=3)
            for t in tip: d.line([P(H[f,nm.index(t)]),P(tip[t][f])],fill=(255,255,120) if 'Hand' in t else (160,255,160),width=2)
            g=max(0,min(f,n-2)); sp=np.linalg.norm((hip[min(n-1,f+3)]-hip[max(0,f-3)])[[0,2]])/((min(n-1,f+3)-max(0,f-3))/30)
            d.text((k*W+3,r*Hh+2),f'{f}',fill=(255,255,255)); d.text((k*W+50,r*Hh+2),f'{sp:.1f}',fill=(150,150,150))
        d.text((3,r*Hh+14),p[0],fill=(255,220,0))
    im.save(sys.argv[1])
