S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/tryD; rm -f d??.png; timeout 110 xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --resolution 640x360 --fixed-fps 60 -s $S/shotD.gd 2>&1 | grep -E "^[0-9]+ |^end|SCRIPT"; python3 -c "
from PIL import Image,glob
" 2>/dev/null; python3 -c "
import glob
from PIL import Image,ImageDraw
f=sorted(glob.glob('d??.png'));c=5
w=Image.new('RGB',(400*c,225*((len(f)+c-1)//c)))
for i,p in enumerate(f):
  im=Image.open(p).convert('RGB').resize((400,225));ImageDraw.Draw(im).text((4,200),p[1:3],fill='white');w.paste(im,(400*(i%c),225*(i//c)))
w.save('$S/duel.png');print(w.size)"
