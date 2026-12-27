import pickle,glob,sys
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/105609512597/scratchpad/'; D={}
for f in glob.glob(S+'bk/key/*.pkl'): D.update(pickle.load(open(f,'rb')))
o=Image.new('RGB',(6*320,4*250),(58,84,104)); g=ImageDraw.Draw(o)
for i,(k,d) in enumerate(sorted(D.items())[:12]):
    im=Image.fromarray(d['im'])
    for j,n in enumerate(('hand','hand_l')):
        x,y=(int(v) for v in d[n]); c=im.crop((x-13,y-20,x+13,y+20)).resize((156,240),0); o.paste(c,(i%6*320+j*160,i//6*500//2*1+(i//6)*250//1*0+5+(i//6)*0),c) if False else o.paste(c,(i%6*320+j*160,(i//6)*250+5),c)
    f=d['feet']; c=im.crop((f[0]-100,f[1]-190,f[0]+120,f[1]+10)); s=245/200; c=c.resize((int(220*s),245),0); o.paste(c,(i%6*320+20,(2+i//6)*250),c); g.text((i%6*320+4,(i//6)*250),k[0]+' '+k[1][:2]+str(k[2]),fill=(255,255,220))
o.save(S+'v.png')
