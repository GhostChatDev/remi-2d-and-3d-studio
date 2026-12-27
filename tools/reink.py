# the frog's sheets were painted with a brighter apron: the same picture with the new tones. python3 reink.py <sheet without ending>
import sys,numpy as np
from PIL import Image
o=['#3a1408','#74280c','#b04a14','#e07628','#ffa850','#ffdc9c'];n=['#2e0e06','#54200c','#8a3a10','#bc5a18','#e07c28','#f49c44']
h=lambda c:tuple(int(c[i:i+2],16) for i in (1,3,5)); f=sys.argv[1]+'.png'; a=np.array(Image.open(f).convert('RGBA')); b=a.copy()
for x,y in zip(o,n): b[(a[...,:3]==h(x)).all(-1)&(a[...,3]>0),:3]=h(y)
Image.fromarray(b).quantize(255,Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).save(f,optimize=True); print('changed',int((a!=b).any(-1).sum()))
