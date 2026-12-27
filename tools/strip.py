# strip.py scene from to step [cols] [crop x0 y0 x1 y1 in 640x360]
import sys
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/105609512597/scratchpad/'
a=sys.argv; sc=a[1]; fr,to,st=map(int,a[2:5]); cols=int(a[5]) if len(a)>5 else 5
box=tuple(map(int,a[6:10])) if len(a)>9 else (120,60,520,330)
ims=[]
for i in range(fr,to,st):
    im=Image.open(S+'fr_%s/%04d.png'%(sc,i)).convert('RGB').crop(box); ImageDraw.Draw(im).text((4,2),str(i),fill='white'); ims.append(im)
w,h=ims[0].size; k=min(1,1960/(cols*w)); tw,th=int(w*k),int(h*k)
o=Image.new('RGB',(cols*tw,((len(ims)+cols-1)//cols)*th))
for n,im in enumerate(ims): o.paste(im.resize((tw,th),Image.LANCZOS),((n%cols)*tw,(n//cols)*th))
o.save(S+'strip.png'); print(o.size)
