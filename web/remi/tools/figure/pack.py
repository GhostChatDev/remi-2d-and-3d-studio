"""rb/<kind> -> web/remi/heroes/remi.<kind>.png/.json + remi.ramps.json"""
import os
WORK = os.environ.get('WORK', '/tmp/figure') + '/'          # what is made on the way
FIGURE = os.environ.get('FIGURE', '../figure-project') + '/'      # the project of the original
import json,sys,glob,math,os
import numpy as np
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
S=WORK + ''; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dots as pix
H='web/remi/heroes/'; REACH=54.2; WIDE=4096
hexes=pix.SHEET['palette']; order=lambda l:sorted(l,key=lambda h:pix.LUM[hexes.index(h)])
OWN={'skin':order(['#376757','#4f775f','#67876f','#3f8f67','#57af77','#779f77','#6fbf87','#8fb787']),'apron':order(['#7f4727','#97572f','#b7672f','#bf7f57','#d77f37','#e7972f','#efa767']),'scarf':order(['#c74f27','#df5f2f','#f76f37'])}
NUM={}; n=0
for z in OWN.values():
    for h in z: NUM[hexes.index(h)]=(10+6*n,254,1); n+=1
COL=np.array([NUM.get(i,tuple(int(c) for c in pix.PAL[i])) for i in range(len(hexes))],np.uint8)
def one(a):
    k,r=a; o,f=pix.pix(Image.open(S+'rb/%s/%s.png'%(k,r['file'])).convert('RGBA'),r['feet']); ys,xs=np.where(o>=0); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
    return o[y0:y1,x0:x1].astype(np.int8),(int(f[0]-x0),int(f[1]-y0))
def main(k):
    old=json.load(open(S+'old/remi.%s.json'%k)); F={}; [F.update(json.load(open(f))) for f in sorted(glob.glob(S+'rb/%s/facts*.json'%k))]
    L=[(c,p,i,r) for c,ph in old['clips'].items() for p in ph for i,r in enumerate(F[c][p])]
    with ProcessPoolExecutor(4) as e: P=list(e.map(one,[(k,r) for *_,r in L],chunksize=20))
    cells={}
    for (c,p,i,r),(o,f) in zip(L,P): cells.setdefault((o.shape,o.tobytes()),[o,[]])[1].append((c,p,i,f))
    clips={c:{p:[None]*len(v) for p,v in ph.items()} for c,ph in old['clips'].items()}; x=y=high=0; laid=[]
    for o,where in sorted(cells.values(),key=lambda q:(-q[0].shape[0],-q[0].shape[1])):
        h,w=o.shape
        if x+w+1>WIDE: x,y,high=0,y+high+1,0
        laid.append((o,x,y)); high=max(high,h)
        for c,p,i,f in where: clips[c][p][i]=[x,y,w,h,f[0],f[1]]
        x+=w+1
    tall=y+high; ix=np.full((tall,WIDE),len(hexes),np.uint8)
    for o,x,y in laid: q=ix[y:y+o.shape[0],x:x+o.shape[1]]; q[o>=0]=o[o>=0]
    im=Image.fromarray(ix,'P'); im.putpalette([int(v) for c in COL for v in c]+[0,0,0]); im.save(H+'remi.%s.png'%k,optimize=True,transparency=bytes([255]*len(hexes)+[0]))
    pts={}; r1=lambda v:[round(v[0],1),round(v[1],1)]
    for c,p,i,r in L:
        a=r['aim']; l=math.hypot(*a) or 1; d=(a[0]/l,a[1]/l); h=r['hand']      # the near hand holds every weapon; 'shaft' is where his own pencil turns (game/arm.gd)
        q={'base':r1((h[0]+4.6*d[0],h[1]+4.6*d[1])),'shaft':r['shaft'],'foot_l':r['foot_l'],'foot_r':r['foot_r'],'hand':h,'hand_l':r['hand_l'],'head':r['head'],'hip':r['hip'],'neck':r['neck'],'sash':r['neck'],'sash_end':r1((r['neck'][0]-20,r['neck'][1]+12)),'tails':r['hip'],'tip':r1((h[0]+REACH*d[0],h[1]+REACH*d[1])),'under':r['hip']}
        pts.setdefault(c,{}).setdefault(p,[]).append(q)
    def at(c,p,t):
        T=old['times'][c][p]; Q=pts[c][p]; t=max(T[0],min(t,T[-1])); j=max(i for i in range(len(T)) if T[i]<=t+1e-9); m=min(j+1,len(T)-1); u=0 if m==j else (t-T[j])/(T[m]-T[j]); A,B=Q[j],Q[m]
        ang=lambda q:math.atan2(q['tip'][1]-q['hand'][1],q['tip'][0]-q['hand'][0]); a0=ang(A); da=(ang(B)-a0+math.pi)%(2*math.pi)-math.pi; g=a0+da*u; hx=A['shaft'][0]+(B['shaft'][0]-A['shaft'][0])*u; hy=A['shaft'][1]+(B['shaft'][1]-A['shaft'][1])*u
        return [round(hx+REACH*math.cos(g),1),round(hy+REACH*math.sin(g),1),round(hx,1),round(hy,1)]
    ways={c:[[w[0]]+at(c,'startup' if w[0]<0 and 'startup' in pts[c] else 'active',1+w[0] if w[0]<0 else w[0]) for w in W] for c,W in old['ways'].items()}
    PARTS=("hand","hand_l","head","neck","hip","foot_r","foot_l"); posed={c:{p:[[v for g in PARTS for v in q[g]] for q in Q] for p,Q in ph.items()} for c,ph in pts.items()}
    st=dict(old['strides']); st={c:102.0 for c in st}
    new={**old,'clips':clips,'points':pts,'ways':ways,'posed':posed,'strides':st,'height_px':77}
    json.dump(new,open(H+'remi.%s.json'%k,'w'),separators=(',',':')); open(H+'remi.%s.json'%k,'a').write('\n')
    json.dump(OWN,open(H+'remi.ramps.json','w')); open(H+'remi.ramps.json','a').write('\n')
    print(k,WIDE,tall,len(cells),'pictures',os.path.getsize(H+'remi.%s.png'%k)//1024,'KB')
if __name__=='__main__': [main(k) for k in sys.argv[1:]]
