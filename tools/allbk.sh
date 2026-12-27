# bash allbk.sh part clipsHero clipsFoe : one or few pictures of everybody -> bk/all.png, bk/heads.png
S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade; P=$1; N=${P%/*}; export P S H=$2 F=$3
for w in ${W:-wanderer mira bram ysa tin nettle raider rival}; do echo $w; done | xargs -P 4 -I{} sh -c 'B=sa_hero; C=$H; [ {} = raider ] && B=sa_foe C=$F; mv $S/bk/{}_*.pkl $S/bk/old/ 2>/dev/null; timeout 70 python3.13 -B bake.py {} $S/hb/$B.json $S/bk part=$P clips=$C 2>&1 | grep -E "rror|part" | cut -c1-300 | sed "s/^/{} /"'
python3 - $N ${W:-wanderer mira bram ysa tin nettle raider rival} <<'P'
import pickle,sys
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/bk/'; w=sys.argv[2:]; o=Image.new('RGB',(1500,((len(w)+1)//2)*300),(150,158,146))
for j,n in enumerate(w):
    D=pickle.load(open(S+'%s_%s.pkl'%(n,sys.argv[1]),'rb')); k=sorted(D)[:3]
    for i,q in enumerate(k): a=Image.fromarray(D[q]['im']).crop((40,10,290,300)); o.paste(a,(j%2*750+i*250,j//2*300+5),a)
o.save(S+'all.png')
P
