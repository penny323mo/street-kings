#!/usr/bin/env python3
"""Draws the logo (CR-151): a basketball that wears a crown, a sticker on sprayed paint and a chain-link fence. Own artwork, plain shapes, no picture of anybody else's.
Output: game/assets/icon.png (512, engine), game/assets/icon_web.png (128, in the first download of the web version), web/icon-*.png (home screen and browser tab), ../source-assets/derived/icon_1024.png (stores)."""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
M=2048; INK=(20,26,42); CREAM=(250,247,238); GOLD=(255,204,51); GOLD_L=(255,234,140); GOLD_D=(214,138,20); TEAL=(31,181,166); ORANGE=(242,122,26); RED=(232,74,48)
def grow(m,r):
    while r>0: k=min(r,6); m=m.filter(ImageFilter.MaxFilter(2*k+1)).filter(ImageFilter.GaussianBlur(1.5)).point(lambda v:255 if v>127 else 0); r-=k
    return m
def ball(R,rot=(0.35,-0.5,0.25)):
    n=2*R+8; y,x=np.mgrid[0:n,0:n]; x=(x-n/2)/R; y=(y-n/2)/R; r2=x*x+y*y; inside=r2<=1; z=np.sqrt(np.clip(1-r2,0,1)); P=np.stack([x,-y,z],-1)
    a,b,c=rot; Rx=np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); Ry=np.array([[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]); Rz=np.array([[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]])
    T=Rz.dot(Ry).dot(Rx); Q=np.stack([P[...,0]*T[0,k]+P[...,1]*T[1,k]+P[...,2]*T[2,k] for k in range(3)],-1); L=np.array([-0.48,0.62,0.62]); L/=np.linalg.norm(L); d=P[...,0]*L[0]+P[...,1]*L[1]+P[...,2]*L[2]
    col=np.zeros((n,n,3)); tones=[(196,78,14),(236,112,22),(255,142,38),(255,176,84)]
    for lim,t in zip([-2,0.02,0.45,0.90],tones): col[d>lim]=t
    w=0.034; X,Y,Z=Q[...,0],Q[...,1],Q[...,2]; seam=(np.abs(X)<w)|(np.abs(Y)<w)|(np.abs(np.abs(X)-0.70+0.16*Y*Y)<w*0.95)
    col[seam]=INK; rim=(r2>0.86)&(d<-0.15)&(~seam); col[rim]=(255,150,70)
    im=np.zeros((n,n,4),np.uint8); im[...,:3]=col; im[...,3]=np.where(inside,255,0); return Image.fromarray(im)
def crown(w,h):
    """a crown that sits round something: the inside at the back, the points in front, a band with three stones"""
    pad=int(h*0.7); I=Image.new('RGBA',(w+2*pad,int(h*1.7)+2*pad),(0,0,0,0)); cx=I.width/2; base=pad+h*1.35; rx=w/2*0.82; ry=h*0.25; edge=int(h*0.085)
    at=lambda a,up,fl:(cx+math.cos(a)*rx*fl,base-up+math.sin(a)*ry*fl)
    def row(a0,a1,n,hi,lo):
        P=[]
        for i in range(n*2+1):
            t=i/(n*2); a=a0+(a1-a0)*t; tip=i%2==1; P.append(at(a,h*(hi+0.20*math.sin(math.pi*t)) if tip else h*lo,1.34 if tip else 1.12))
        return P
    def knob(p,r,c):
        d=ImageDraw.Draw(I); x,y=p; d.ellipse([x-r-edge*.6,y-r-edge*.6,x+r+edge*.6,y+r+edge*.6],fill=INK); d.ellipse([x-r,y-r,x+r,y+r],fill=c); d.ellipse([x-r*.55,y-r*.6,x-r*.05,y-r*.1],fill=(255,250,225))
    back=row(math.pi*1.03,math.pi*1.97,4,0.76,0.44); low=[at(math.pi*(1.97-0.94*k/30),h*0.10,1.0) for k in range(31)]; d=ImageDraw.Draw(I); d.polygon(back+low,fill=(196,122,20)); d.line(back,fill=INK,width=edge,joint='curve')
    for p in back[1::2]: knob(p,h*0.062,(222,150,30))
    fr=row(math.pi,0,5,0.98,0.50); low=[at(math.pi*k/40,0,1.0) for k in range(41)]; m=Image.new('L',I.size,0); ImageDraw.Draw(m).polygon(fr+low,fill=255); A=np.array(m); I.paste(GOLD,mask=m)
    def tint(poly,c): k=Image.new('L',I.size,0); ImageDraw.Draw(k).polygon(poly,fill=255); I.paste(c,mask=Image.fromarray(np.minimum(np.array(k),A)))
    for i in range(1,10,2):
        t,l,r=fr[i],fr[i-1],fr[i+1]; foot=at(math.pi*(1-i/10),h*0.27,1.05); tint([t,l,(l[0],foot[1]),foot],GOLD_L if i<7 else (255,216,92)); tint([t,r,(r[0],foot[1]),foot],GOLD if i<5 else (240,168,30))
    ring=[at(math.pi*(1-k/40),h*0.27,1.05) for k in range(41)]; tint(ring+low,(247,184,38)); tint([at(math.pi*(1-k/40),h*0.27,1.05) for k in range(17)]+[at(math.pi*(1-k/40),h*0.17,1.03) for k in range(16,-1,-1)],GOLD_L)
    d=ImageDraw.Draw(I); d.line(fr+low+[fr[0],fr[1]],fill=INK,width=edge,joint='curve'); d.line(ring,fill=INK,width=int(h*0.055),joint='curve')
    for u,c,k in ((0.5,TEAL,1.0),(0.25,RED,.78),(0.75,RED,.78)):
        x,y=at(math.pi*u,h*0.125,1.02); r=h*0.082*k; d.polygon([(x-r*1.7,y),(x,y-r),(x+r*1.7,y),(x,y+r)],fill=c,outline=INK); d.line([(x-r*1.7,y),(x,y-r),(x+r*1.7,y),(x,y+r),(x-r*1.7,y)],fill=INK,width=int(h*0.032),joint='curve')
    for i in range(1,10,2): knob(fr[i],h*0.088,GOLD_L if i<7 else GOLD)
    return I,(cx,base)
def fence(im,c,k):
    f=Image.new('L',(M,M),0); q=ImageDraw.Draw(f); step=292
    for x in range(-M,2*M,step): q.line([(x,0),(x+M,M)],fill=255,width=20); q.line([(x,M),(x+M,0)],fill=255,width=20)
    sh=f.transform((M,M),Image.AFFINE,(1,0,-10,0,1,-14)); im.paste((8,14,26),mask=sh.point(lambda v:int(v*.34))); im.paste(c,mask=f.point(lambda v:int(v*k)))
def spray(im,c,at,R,seed=3):
    """a round cloud from a can, with runs of paint and drops"""
    rnd=random.Random(seed); L=Image.new('L',(M,M),0); d=ImageDraw.Draw(L)
    for i in range(60): a=rnd.random()*math.tau; q=R*rnd.uniform(.86,1.0); r=R*rnd.uniform(.13,.25); x,y=at[0]+q*math.cos(a),at[1]+q*math.sin(a); d.ellipse([x-r,y-r,x+r,y+r],fill=255)
    d.ellipse([at[0]-R,at[1]-R,at[0]+R,at[1]+R],fill=255); mist=L.filter(ImageFilter.GaussianBlur(70)).point(lambda v:int(v*.8)); L=L.filter(ImageFilter.GaussianBlur(9)); d=ImageDraw.Draw(L)
    for u,l,w in ((-.80,.62,34),(-.55,.36,24),(.50,.50,28),(.78,.80,38),(.93,.44,22)):
        x=at[0]+u*R; y=at[1]+R*math.sqrt(max(0,1-u*u))*.9; e=y+l*R; d.line([(x,y),(x,e)],fill=255,width=w); d.ellipse([x-w*.8,e-w*.8,x+w*.8,e+w*.8],fill=255)
    for _ in range(420): a=rnd.random()*math.tau; q=R*(1.08+abs(rnd.gauss(0,.17))); s=rnd.choice((3,4,4,5,7,9,13,19)); x,y=at[0]+q*math.cos(a),at[1]+q*math.sin(a); d.ellipse([x-s,y-s,x+s,y+s],fill=255)
    im.paste(c,mask=mist); im.paste(c,mask=L.filter(ImageFilter.GaussianBlur(1.5)))
def wall(c0,c1):
    y,x=np.mgrid[0:M,0:M].astype(float); r=np.hypot(x-M*.42,y-M*.36)/M; t=np.clip((r-.10)/.80,0,1)[...,None]; return Image.fromarray((np.array(c0)*(1-t)+np.array(c1)*t).astype(np.uint8))
def sticker(im,h,e=30,r=20):
    a=h.split()[3].point(lambda v:255 if v>100 else 0); edge=grow(a,e); rim=grow(edge,r); im.paste((8,12,24),mask=rim.transform((M,M),Image.AFFINE,(1,0,-26,0,1,-40)).filter(ImageFilter.GaussianBlur(12)).point(lambda v:int(v*.5))); im.paste(INK,mask=rim); im.paste(CREAM,mask=edge); im.paste(h.convert('RGB'),mask=h.split()[3])
def logo(R=640,tilt=11):
    H=Image.new('RGBA',(M,M),(0,0,0,0)); b=ball(R); cx,cy=M//2,int(M*0.615); d=ImageDraw.Draw(H); d.ellipse([cx-R-16,cy-R-16,cx+R+16,cy+R+16],fill=INK); H.alpha_composite(b,(cx-b.width//2,cy-b.height//2))
    C,(bx,by)=crown(int(R*1.56),int(R*0.70)); L=Image.new('RGBA',(M,M),(0,0,0,0)); L.alpha_composite(C,(int(cx-bx),int(cy-R*0.69-by))); H.alpha_composite(L); return H.rotate(tilt,resample=Image.BICUBIC,center=(cx,cy))
def fit(h,share):
    """the drawing in the middle of the square, its longer side this share of it"""
    x0,y0,x1,y1=h.getbbox(); k=share*M/max(x1-x0,y1-y0); t=h.crop((x0,y0,x1,y1)).resize((round((x1-x0)*k),round((y1-y0)*k)),Image.LANCZOS); o=Image.new('RGBA',(M,M),(0,0,0,0)); o.alpha_composite(t,((M-t.width)//2,(M-t.height)//2)); return o
def draw(share):
    im=wall((52,206,190),(10,112,114)); fence(im,(190,250,240),.42); h=fit(logo(),share); x0,y0,x1,y1=h.getbbox(); spray(im,(20,30,52),(M*.5,y1-(x1-x0)*.5),(x1-x0)*.535); sticker(im,h); return im.convert('RGB')
def small(im,n,colours=256): return im.resize((n,n),Image.LANCZOS).quantize(colours,method=Image.MEDIANCUT,dither=Image.FLOYDSTEINBERG)
if __name__=='__main__':
    R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); im=draw(.86); safe=draw(.66)          # Android may cut a circle of 80 % out of the second one
    im.resize((1024,1024),Image.LANCZOS).save(R+'/../source-assets/derived/icon_1024.png'); im.resize((512,512),Image.LANCZOS).save(R+'/game/assets/icon.png',optimize=True); small(im,128,128).save(R+'/game/assets/icon_web.png',optimize=True)
    for n in (48,180,192,512): small(im,n).save(f'{R}/web/icon-{n}.png',optimize=True)
    small(safe,512).save(R+'/web/icon-maskable-512.png',optimize=True)
