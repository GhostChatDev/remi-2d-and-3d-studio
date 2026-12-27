S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtArmory
for n in $*; do ( python3 tools/pictures/people.py people/$n.json game=$S/pdraw solid=$S/pp_$n.thing.json clips=idle | grep -v "Now"; timeout 55 python3 $S/mk3.py $S/pp_$n.thing.json $S/${n}0 190 8 1 | grep '"no"\|Error' | cut -c1-300 ) & done; wait
python3 -I - $* <<'P'
import json,sys
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'; R=[]
for n in sys.argv[1:]:
    a=json.load(open(S+n+'0.json')); im=Image.open(S+n+'0.png'); W,H=a['cell']; T=a['moves']['turning']['from']; r=[]
    for k in (0,T+7,T+6,T+2):
        r.append(im.crop((k%a['across']*W,k//a['across']*H,k%a['across']*W+W,k//a['across']*H+H)))
    w=sum(c.width for c in r); o=Image.new('RGB',(w,H),(0x6f,0x8f,0x92)); x=0
    for c in r: o.paste(c,(x,0),c); x+=c.width
    R.append(o)
W=max(o.width for o in R); o=Image.new('RGB',(W,sum(q.height for q in R)),(0x6f,0x8f,0x92)); y=0
for q in R: o.paste(q,(0,y)); y+=q.height
o.save(S+'mira_s.png'); print(o.size)
P
