# bash key.sh who book at,at,... : these pictures beside each other -> v.png
S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade; rm -f $S/bk/key/*.pkl; mkdir -p $S/bk/key
for i in 0 1 2; do (timeout 110 python3.13 -B bake.py $1 $S/hb/$2.json $S/bk/key part=$i/3 at=$3 $4 2>&1 | grep -E "rror") & done; wait
python3 - $3 <<'P'
import pickle,sys,glob
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/105609512597/scratchpad/'; D={}
for f in glob.glob(S+'bk/key/*.pkl'): D.update(pickle.load(open(f,'rb')))
k=[(a,b,int(c)) for a,b,c in (q.split(':') for q in sys.argv[1].split(','))]; cols=6; o=Image.new('RGB',(cols*320,((len(k)+cols-1)//cols)*300),(58,84,104)); g=ImageDraw.Draw(o)
for i,q in enumerate(k):
    im=Image.fromarray(D[q]['im']); f=D[q]['feet']; c=im.crop((f[0]-110,f[1]-185,f[0]+130,f[1]+20)); c=c.resize((320,273),0) if False else c.resize((c.width*4//3,c.height*4//3),0); o.paste(c,(i%cols*320,i//cols*300+20),c); g.text((i%cols*320+6,i//cols*300+4),' '.join(map(str,q)),fill=(240,240,220))
o.save(S+'v.png')
P
