import glob,sys
from PIL import Image,ImageDraw
# aseen.py out who:act:from-to ... : 7 pictures of each act in a row
S='/tmp/claude-0/s/105609512597/scratchpad/'; R=sys.argv[2:]; N=7; o=Image.new('RGB',(N*300,len(R)*240)); d=ImageDraw.Draw(o)
for j,r in enumerate(R):
    w,a,z=(r.split(':')+['0-1'])[:3]; lo,hi=map(float,z.split('-')); f=sorted(glob.glob(S+'gp_%s/fr/*_%s.png'%(w,a)))
    for i in range(N):
        k=min(int(len(f)*(lo+(hi-lo)*i/(N-1))),len(f)-1); im=Image.open(f[k]).convert('RGB'); y={'wheel':130}.get(a,215); o.paste(im.crop((290,y,665,y+300)).resize((300,240),1),(i*300,j*240))
    d.text((4,j*240+4),w+' '+a,fill=(255,255,255))
o.save(sys.argv[1])
