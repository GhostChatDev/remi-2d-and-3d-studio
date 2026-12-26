from PIL import Image, ImageFilter, ImageEnhance, ImageChops
import numpy as np
S='hose/'
K=4; W,H=480,270
INK=np.array([0x1b,0x11,0x16])
def down(name, ink_need=.36):
    a=np.asarray(Image.open(S+name).convert('RGBA')).astype(int)
    c=a.reshape(H,K,W,K,4).transpose(0,2,1,3,4).reshape(H,W,K*K,4)
    solid=c[...,3]>128; cover=solid.mean(2)
    dark=(np.abs(c[...,:3]-INK).sum(-1)<70)&solid; ink=dark.mean(2)
    out=np.zeros((H,W,4),np.uint8)
    for y in range(H):
        for x in range(W):
            if cover[y,x]<.45: continue
            if ink[y,x]>=ink_need: out[y,x]=(*INK,255); continue
            q=[tuple(p[:3]) for p,s,d in zip(c[y,x],solid[y,x],dark[y,x]) if s and not d]
            if not q: out[y,x]=(*INK,255); continue
            out[y,x]=(*max(set(q),key=q.count),255)
    return Image.fromarray(out)
def pal(im,n): return im.convert('RGB').quantize(n,Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGB')
line=down('line.png',.34).convert('RGB'); line.save(S+'px_line.png')
act=down('actors.png'); 
rgb=pal(Image.merge('RGB',act.split()[:3]),40); act=Image.merge('RGBA',(*rgb.split(),act.split()[3])); act.save(S+'px_actors.png')
bg=Image.open(S+'bg.png').convert('RGB').resize((W,H),Image.BOX).filter(ImageFilter.MedianFilter(3))
bg=pal(ImageEnhance.Color(bg).enhance(1.12),44); bg.save(S+'px_bg.png')
fr=down('front.png',2); fr.save(S+'px_front.png')
yy,xx=np.mgrid[0:H,0:W]; d=((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2
k=np.where(d>1.72,.80,np.where(d>1.45,.90,1))[...,None]
def stage(a):
    f=bg.convert('RGBA'); f.alpha_composite(a); f.alpha_composite(fr)
    return Image.fromarray((np.asarray(f.convert('RGB'))*k).clip(0,255).astype(np.uint8))
full=stage(act); full.save(S+'px_full.png')
for n in ['px_line','px_full']: Image.open(S+n+'.png').convert('RGB').resize((W*4,H*4),0).save(S+n+'_x4.png')
import glob
from concurrent.futures import ProcessPoolExecutor
def one(f):
    stage(down(f.split('/')[-1])).resize((W*4,H*4),0).save(f.replace('an_','mv_'))
if __name__=='__main__':
    with ProcessPoolExecutor(4) as e: list(e.map(one,sorted(glob.glob(S+'an_*.png'))))
