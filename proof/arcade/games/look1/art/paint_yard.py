"""Paints the pictures of the yard: earth, its relief, brick. All by code."""
import sys, numpy as np
from PIL import Image
rng=np.random.default_rng(7)
def noise(n, cells, seed):
    """soft noise that repeats, 0..1"""
    r=np.random.default_rng(seed).random((cells,cells)).astype(np.float32)
    x=np.arange(n)/n*cells; i=x.astype(int); f=(x-i).astype(np.float32); f=f*f*(3-2*f); j=(i+1)%cells
    a=r[i][:,i]*(1-f)[None]+r[i][:,j]*f[None]; b=r[j][:,i]*(1-f)[None]+r[j][:,j]*f[None]
    return a*(1-f)[:,None]+b*f[:,None]
def fbm(n,cells,seed,octs=5,gain=.5):
    out=0; amp=1; tot=0
    for k in range(octs):
        out=out+amp*noise(n,cells*2**k,seed+k); tot+=amp; amp*=gain
    return out/tot
def blur(a,r):
    for ax in (0,1):
        s=sum(np.roll(a,k,ax)*np.exp(-(k/r*1.6)**2) for k in range(-r,r+1)); a=s/sum(np.exp(-(k/r*1.6)**2) for k in range(-r,r+1))
    return a
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
N=1024
def earth(out):
    big=fbm(N,4,1); mid=fbm(N,16,20); fine=fbm(N,96,40,3)
    h=0.45*big+0.3*mid+0.12*fine
    # stones
    stones=np.zeros((N,N),np.float32); tone=np.zeros((N,N),np.float32)
    yy,xx=np.mgrid[0:N,0:N]
    for k in range(2600):
        r=rng.uniform(1.2,3.2) if rng.random()<.92 else rng.uniform(4,9)
        cx,cy=rng.integers(0,N,2); R=int(r*2)+2
        ys=np.arange(cy-R,cy+R+1); xs=np.arange(cx-R,cx+R+1)
        a=rng.uniform(0,3.14); q=rng.uniform(.6,1)
        dx,dy=np.meshgrid(xs-cx,ys-cy); u=(dx*np.cos(a)+dy*np.sin(a))/r; v=(-dx*np.sin(a)+dy*np.cos(a))/(r*q)
        b=np.sqrt(np.clip(1-u*u-v*v,0,1)); ix=np.ix_(ys%N,xs%N)
        new=b*min(r,6)/6*.35; m=new>stones[ix]
        s=stones[ix]; s[m]=new[m]; stones[ix]=s; t=tone[ix]; t[m]=rng.uniform(.5,1.2); tone[ix]=t
    # scuffs: soles that slid
    scuff=np.zeros((N,N),np.float32)
    for k in range(46):
        cx,cy=rng.integers(0,N,2); a=rng.uniform(0,6.28); L=rng.uniform(30,95); w=rng.uniform(9,17)
        R=int(L)+20; ys=np.arange(cy-R,cy+R+1); xs=np.arange(cx-R,cx+R+1); dx,dy=np.meshgrid(xs-cx,ys-cy)
        u=(dx*np.cos(a)+dy*np.sin(a))/L; v=(-dx*np.sin(a)+dy*np.cos(a))/w
        d=np.exp(-(u*2)**2-(v*1.2)**2)*(1+.25*np.sin(v*7)); ed=np.exp(-(np.abs(v)-1.25)**2*9)*np.exp(-(u*2)**4)
        ix=np.ix_(ys%N,xs%N); scuff[ix]+= -d*.16+ed*.10
    h=h+scuff*.8
    cr=np.abs(fbm(N,10,70,4)-.5); crack=st(.012,.0,cr)*st(.50,.72,fbm(N,7,80,3))*.55
    h=h-crack*.12+stones*.55
    damp=st(.46,.74,fbm(N,3,90,4))*st(.66,.36,h)
    c=np.array([.300,.205,.140])[None,None]*(0.62+.75*h[...,None])
    c=c*(1+ .25*(fbm(N,40,55,3)[...,None]-.5)); c=c+np.array([.05,.045,.04])*st(.5,.75,fbm(N,7,33,4))[...,None]
    m=(stones>.02)[...,None]; c=np.where(m,np.array([.33,.29,.25])*tone[...,None]*(.6+stones[...,None]*1.6),c)
    c=c*(1-.45*crack[...,None])
    Image.fromarray((np.clip(c,0,1)**(1/1.6)*255*.92).astype(np.uint8)).save(out+'/earth.webp',quality=88)
    hh=np.clip((h-h.min())/(h.max()-h.min()),0,1); d8=(np.random.default_rng(1).random((N,N))-.5)/255
    Image.fromarray((np.clip(np.stack([hh+d8,damp,stones],-1),0,1)*255).astype(np.uint8)).save(out+'/relief.png')
def brick(out):
    W,H=1024,1024                       # 2.4 m x 2.4 m
    rows=32; cols=9
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    wob=fbm(W,12,5,3)-.5
    y=(yy+wob*7)/H*rows; r=np.floor(y).astype(int)%rows; x=((xx+wob*9)/W*cols+.5*(r%2))%cols; c=np.floor(x).astype(int)
    fy=y%1; fx=x%1
    R=np.random.default_rng(11); tone=R.uniform(.62,1.2,(rows,cols)); hue=R.uniform(0,1,(rows,cols)); up=R.uniform(-.5,.5,(rows,cols)); gone=R.random((rows,cols))<.035
    ex=np.minimum(fx,1-fx)*W/cols; ey=np.minimum(fy,1-fy)*H/rows
    n1=fbm(W,40,60,4); edge=np.minimum(ex,ey)+ (n1-.5)*7
    b=st(2.2,5.5,edge); b=np.where(gone[r,c],0,b)
    chip=st(.62,.72,fbm(W,26,77,3)); 
    h=b*(.72+.16*up[r,c])-(chip*b)*.18+.10*n1
    base=np.array([.36,.155,.095]); dark=np.array([.16,.085,.07]); pale=np.array([.46,.27,.17])
    k=hue[r,c][...,None]; col=np.where(k<.25,base*.4+dark*.6,np.where(k>.85,base*.4+pale*.6,base))*tone[r,c][...,None]
    col=col*(.75+.5*n1[...,None]); mort=np.array([.27,.235,.20])*(.6+.6*n1[...,None])
    col=mort*(1-b[...,None])+col*b[...,None]
    soot=st(.45,.75,fbm(W,3,30,4)); col=col*(1-.55*soot[...,None]); salt=st(.62,.8,fbm(W,5,40,5)); col=col+salt[...,None]*np.array([.10,.095,.085])*.7
    Image.fromarray((np.clip(col,0,1)**(1/2.0)*255).astype(np.uint8)).save(out+'/brick.webp',quality=86)
    Image.fromarray((np.clip(h,0,1)*255).astype(np.uint8)).save(out+'/brick_h.png')
earth(sys.argv[1]); brick(sys.argv[1])
