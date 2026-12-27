# bash cast.sh who... : four at a time, then one sheet
S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade
echo "$@" | tr ' ' '\n' | xargs -P 4 -I{} sh -c 'timeout 100 python3.13 -B cast.py {} '$S'/cast 2>&1 | grep -vE "Saved|Fra|Time" | tail -4'
python3 -I - "$@" <<'P'
import sys,os
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/cast/'; n=[w for w in sys.argv[1:] if os.path.exists(S+w+'.png')]; k=3 if len(n)<=4 else 2; o=Image.new('RGB',(310*k*min(len(n),4),250*k*((len(n)+3)//4)),(236,232,220))
for i,w in enumerate(n): a=Image.open(S+w+'.png').convert('RGBA'); a=a.resize((a.width*k,a.height*k),0); o.paste(a,(i%4*310*k,i//4*250*k),a)
if o.width>2240: o=o.resize((o.width*2//3,o.height*2//3),0)
o.save(S+'sheet.png'); print(o.size)
P
