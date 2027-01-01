"""Formula 2 on the photographs of the original: one list of colours (his own, from his character sheet), each dot the colour that covers most of its nine points, eyes count more, no lonely dots, a dark line in his own ink."""
import os
WORK = os.environ.get('WORK', '/tmp/figure') + '/'          # what is made on the way
FIGURE = os.environ.get('FIGURE', '../figure-project') + '/'      # the project of the original
import json,sys,glob,os
import numpy as np
from PIL import Image
S=WORK + ''
SHEET=json.load(open(FIGURE + 'sheets/remi.json'))
PAL=np.array([[int(h[i:i+2],16) for i in (1,3,5)] for h in SHEET['palette']],float)
def lab(c):
    c=c/255.; c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
    l=np.cbrt(c@np.array([.4122214708,.5363325363,.0514459929])); m=np.cbrt(c@np.array([.2119034982,.6806995451,.1073969566])); s=np.cbrt(c@np.array([.0883024619,.2817188376,.6299787005]))
    return np.stack([.2104542553*l+.793617785*m-.0040720468*s,1.9779984951*l-2.428592205*m+.4505937099*s,.0259040371*l+.7827717662*m-.808675766*s],-1)
PL=lab(PAL); LUM=PL[:,0]
G=np.stack(np.meshgrid(*[np.arange(0,256,4)+2]*3,indexing='ij'),-1).reshape(-1,3).astype(float); TAB=np.empty(len(G),np.uint8)
GL=lab(G)
for i in range(0,len(G),20000): TAB[i:i+20000]=((GL[i:i+20000,None]-PL[None])**2*np.array([1.,1.4,1.4])).sum(-1).argmin(1)
INK=int(LUM.argmin())
WEIGHT=np.ones(len(PAL)); 
for i,h in enumerate(SHEET['palette']):
    if h in ('#ffc747','#ffd76f','#fffff7','#171f27','#273737'): WEIGHT[i]=1.7      # the gold of his eyes, their glint, ink
def pix(im,feet):
    a=np.asarray(im); h,w=a.shape[0]//3*3,a.shape[1]//3*3; a=a[:h,:w]
    ix=TAB[(a[...,0]//4).astype(int)*4096+(a[...,1]//4).astype(int)*64+a[...,2]//4]; on=a[...,3]>110
    b=lambda q:q.reshape(h//3,3,w//3,3).swapaxes(1,2).reshape(h//3,w//3,9)
    I,O=b(ix),b(on); cnt=np.zeros((h//3,w//3,len(PAL)))
    for k in range(9): np.add.at(cnt,(np.arange(h//3)[:,None],np.arange(w//3)[None],I[...,k]),O[...,k]*WEIGHT[I[...,k]])
    solid=O.sum(-1)>=5; out=cnt.argmax(-1); out=np.where(solid,out,-1)
    # dots alone, all around of another colour, become the commonest neighbour (not in the eyes: gold and glints stay)
    p=np.pad(out,1,constant_values=-1); near=np.stack([p[:-2,1:-1],p[2:,1:-1],p[1:-1,:-2],p[1:-1,2:]],-1); alone=(near!=out[...,None]).all(-1)&solid&(WEIGHT[np.maximum(out,0)]==1)
    for y,x in zip(*np.where(alone)):
        v=near[y,x]; v=v[v>=0]
        if len(v): out[y,x]=np.bincount(v).argmax()
        else: out[y,x]=-1
    return out,(feet[0]//3,feet[1]//3)
def rgba(o):
    r=np.zeros(o.shape+(4,),np.uint8); m=o>=0; r[m,:3]=PAL[o[m]]; r[m,3]=255; return Image.fromarray(r)
if __name__=='__main__':
    kind=sys.argv[1]; clips=sys.argv[2].split(','); rows=[]
    F={}; [F.update(json.load(open(f))) for f in glob.glob(S+'rb/%s/facts*.json'%kind)]
    for c in clips:
        L=[r for ph in ('startup','active','recovery','loop','stun') for r in F[c].get(ph,[])]; strip=Image.new('RGBA',(260*12,210*2 if 0 else 210),(70,95,115,255))
        for i,r in enumerate(L[:12]):
            o,f=pix(Image.open(S+'rb/%s/%s.png'%(kind,r['file'])).convert('RGBA'),r['feet']); im=rgba(o); strip.paste(im,(i*260+110-f[0],200-f[1]),im)
        rows.append(strip)
    o=Image.new('RGB',(rows[0].width,210*len(rows))); [o.paste(r.convert('RGB'),(0,i*210)) for i,r in enumerate(rows)]; o=o.crop((0,0,260*8,o.height)); o.save(S+'zz.png'); print(o.size)
