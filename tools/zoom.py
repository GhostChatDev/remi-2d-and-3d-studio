import pickle,sys,glob
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/105609512597/scratchpad/'; w=sys.argv[1]; z=int(sys.argv[2]); a0=int(sys.argv[3]) if len(sys.argv)>3 else 0; n=int(sys.argv[4]) if len(sys.argv)>4 else 8; D={}
for f in glob.glob(S+'bk/%s_*.pkl'%w): D.update(pickle.load(open(f,'rb')))
k=sorted(D)[a0:a0+n]; C=[]
for q in k: a=Image.fromarray(D[q]['im']); a=a.crop(a.getbbox()); C.append((q,a.resize((a.width*z,a.height*z),0)))
cols=4; cw=max(a.width for _,a in C)+12; rows=[C[i:i+cols] for i in range(0,len(C),cols)]; hs=[max(a.height for _,a in r)+26 for r in rows]
o=Image.new('RGB',(cw*cols,sum(hs)),(150,158,146)); d=ImageDraw.Draw(o); y=0
for r,h in zip(rows,hs):
    for i,(q,a) in enumerate(r): o.paste(a,(i*cw+(cw-a.width)//2,y+h-a.height-4),a); d.text((i*cw+6,y+4),' '.join(map(str,q)),fill=(20,20,20))
    y+=h
o.save(S+'bk/zoom.png'); print(o.size)
