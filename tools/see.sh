# see.sh body clips out [columns]: painted rows only, 12 across
S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/tryD; timeout 110 godot --headless -s kit/draw/tools/draw.gd -- body=res://game/$1_body.gd look=shots/$3.png clips=$2 2>&1 | grep -E "rror|no move" | head -3
python3 - $3 <<'P'
import sys
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'
i=Image.open(S+'tryD/shots/%s.png'%sys.argv[1]).convert('RGB');w,h=i.size
cw,rh=486,372
cells=[]
for r in range(0,h//rh,2):
    for c in range(w//cw):
        b=i.crop((c*cw,r*rh,(c+1)*cw,(r+1)*rh))
        if len(b.getcolors(99999))>4: cells.append(b)
n=12;tw,th=162,124
out=Image.new('RGB',(n*tw,((len(cells)+n-1)//n)*th),(30,56,90))
for k,b in enumerate(cells): out.paste(b.resize((tw,th),Image.LANCZOS),((k%n)*tw,(k//n)*th))
out.save(S+'see_%s.png'%sys.argv[1]);print(len(cells),out.size)
P
