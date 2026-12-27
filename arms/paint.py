import json,math,sys
import numpy as np
from PIL import Image, ImageDraw
D=json.load(open('/tmp/claude-0/s/105609512597/scratchpad/arms/arms.json')); LINE=(16,20,42)
hexc=lambda h:tuple(int(h[i:i+2],16) for i in (1,3,5))
R={k:[hexc(c) for c in v] for k,v in D['ramps'].items()}
SS=8
def edt(mask):      # how deep inside, in steps, up to 11: layer by layer, now over the sides, now over the corners too
    d=np.zeros(mask.shape); m=np.pad(mask,1)
    for k in range(11):
        d+=m[1:-1,1:-1]
        n=m.copy(); n[1:]&=m[:-1]; n[:-1]&=m[1:]; n[:,1:]&=m[:,:-1]; n[:,:-1]&=m[:,1:]
        if k%2: n[1:,1:]&=m[:-1,:-1]; n[:-1,:-1]&=m[1:,1:]; n[1:,:-1]&=m[:-1,1:]; n[:-1,1:]&=m[1:,:-1]
        m=n
    return d
def paint(name,angle=0.0,size=96,scale=0.25,flip=False,origin=None):
    """RGBA picture size x size with the fist in the middle."""
    ca,sa=math.cos(math.radians(angle)),math.sin(math.radians(angle)); o=origin or (size/2,size/2)
    tr=lambda p:((p[0]*ca-p[1]*sa)*scale+o[0],(p[0]*sa+p[1]*ca)*scale+o[1])
    tone=np.full((size,size),-1); mat=np.full((size,size),'',dtype=object); part=np.full((size,size),-1)
    for n,q in enumerate(D['arms'][name]['parts']):
        im=Image.new('L',(size*SS,size*SS)); pts=[tuple(v*SS for v in tr(p)) for p in q['p']]; ImageDraw.Draw(im).polygon(pts,fill=255)
        hi=np.array(im)>0; cov=hi.reshape(size,SS,size,SS).mean((1,3)); on=cov>=0.45
        if q['r']=='hole': 
            tone[on]=-1; part[on]=-1; continue
        lo=np.array(im.resize((size*3,size*3),0))>0; d=edt(lo); d=d[1::3,1::3]/3.0
        gy,gx=np.gradient(np.where(on,np.minimum(d,3.2),0)); lit=(-gx*0.45-gy*0.9)*(1 if q['r'] in ('steel','leaf','thorn') and name in ('saber','twins','twin2','spear','scythe') else -1)
        t=2+np.round(lit*1.9+np.where(d>2.6,0.0,0)).astype(int); t=np.clip(t,1,4)
        tone=np.where(on,t,tone); mat=np.where(on,q['r'],mat); part=np.where(on,n,part)
        for l in q['line']:
            m=Image.new('L',(size*SS,size*SS)); ImageDraw.Draw(m).line([tuple(v*SS for v in tr(p)) for p in l],fill=255,width=int(SS*0.8)); c=(np.array(m)>0).reshape(size,SS,size,SS).mean((1,3))>0.42
            tone=np.where(c&on,np.maximum(tone-1,0) if q['r'] not in ('steel','leaf','thorn') else 4,tone)
    out=np.zeros((size,size,4),np.uint8); solid=part>=0
    for dy,dx in ((1,0),(0,1)):      # where a part lies on another: its lower edge is dark
        here=(slice(0,size-dy),slice(0,size-dx)); there=(slice(dy,size),slice(dx,size)); low=np.zeros((size,size),bool)
        low[here]=solid[here]&solid[there]&(part[there]<part[here])&(mat[there]!=mat[here]); tone=np.where(low,np.minimum(tone,1),tone)
    for k,v in R.items():
        on=solid&(mat==k)
        if on.any(): out[on,:3]=np.array(v)[np.clip(tone[on],0,len(v)-1)]; out[on,3]=255
    ring=np.zeros((size,size),bool); ring[1:]|=solid[:-1]; ring[:-1]|=solid[1:]; ring[:,1:]|=solid[:,:-1]; ring[:,:-1]|=solid[:,1:]; ring&=~solid; out[ring]=(*LINE,255)
    return Image.fromarray(out)
if __name__=='__main__':
    from PIL import ImageFont
    names=list(D['arms']); line=Image.open('line_only.png').convert('RGB'); K=3; cw,chh=150,66
    W=2*760; rows=(len(names)+1)//2; o=Image.new('RGB',(W,110+rows*250),(255,250,240)); d=ImageDraw.Draw(o)
    f=lambda s:ImageFont.load_default(size=s)
    d.text((36,28),'The armory: first the line, then the pixels',font=f(34),fill=(23,53,47))
    for i,n in enumerate(names):
        x,y=(i%2)*760+20,104+(i//2)*250
        d.rounded_rectangle((x+345,y+6,x+725,y+226),18,fill=(58,92,112))
        c=line.crop(((i%2)*400,(i//2)*230,(i%2)*400+400,(i//2)*230+230)).resize((330,190),3); o.paste(c,(x,y+36))
        p=paint(n,-14,190,0.255); b=p.getbbox(); p=p.crop(b); k=min(3,360//p.width,206//p.height); p=p.resize((p.width*k,p.height*k),0); o.paste(p,(x+535-p.width//2,y+116-p.height//2),p)
        d.text((x+8,y+2),D['arms'][n]['name'],font=f(23),fill=(23,53,47)); d.text((x+8,y+30),D['arms'][n]['who'],font=f(17),fill=(86,105,95))
    o.save('both.png'); print(o.size)
