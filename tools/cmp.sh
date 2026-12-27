S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade; mv $S/bk/*_3.pkl $S/bk/old/ 2>/dev/null
for w in $1; do (timeout 90 python3.13 -B bake.py $w $S/hb/sa_hero.json $S/bk part=3/15 clips=sword_3,run,idle 2>&1 | grep -E "rror") & done; wait
python3 - $1 <<'P'
import pickle,sys
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'; w=sys.argv[1:]; o=Image.new('RGB',(1920,520*len(w)),(30,48,72))
for j,n in enumerate(w):
    D=pickle.load(open(S+'bk/%s_3.pkl'%n,'rb'))
    for i,q in enumerate(sorted(D)[:4]): a=Image.fromarray(D[q]['im']).crop((40,40,280,300)); a=a.resize((480,520),0); o.paste(a,(i*480,j*520),a)
o.save(S+'v.png')
P
