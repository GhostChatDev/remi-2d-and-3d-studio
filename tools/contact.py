# every frame of a sheet, small, in rows by clip: python3 contact.py <ab name> <k> <from row> <rows>
import json,sys
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/105609512597/scratchpad/ab/'; n=sys.argv[1]; every=int(sys.argv[2]); d=json.load(open(S+n+'.json')); im=Image.open(S+n+'.png').convert('RGBA'); L=[(c,p,i,f) for c,ph in d['clips'].items() for p,fs in ph.items() for i,f in enumerate(fs)][::every]
a,b=(int(v) for v in sys.argv[3:5]); L=L[a:b]; cols=12; W,H=165,185; o=Image.new('RGB',(cols*W,((len(L)+cols-1)//cols)*H),(58,84,104)); g=ImageDraw.Draw(o)
for k,(c,p,i,f) in enumerate(L):
    q=im.crop((f[0],f[1],f[0]+f[2],f[1]+f[3])); x,y=k%cols*W,k//cols*H; s=min(1,160/f[2],165/f[3]); q=q if s==1 else q.resize((int(f[2]*s),int(f[3]*s)),0); o.paste(q,(x+(W-q.width)//2,y+H-q.height-3),q); g.text((x+2,y+1),f'{c} {p[:2]}{i}',fill=(230,230,210))
o.save(S+'contact.png'); print(len(L),o.size)
