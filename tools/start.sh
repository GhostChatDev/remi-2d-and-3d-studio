S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/five/duel; cp $S/start.gd .; rm -f st_*.png; timeout 90 xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --resolution 768x432 --fixed-fps 60 -s start.gd 2>&1 | grep SCRIPT -A2; python3 -c "
from PIL import Image;import glob
i=[Image.open(f) for f in sorted(glob.glob('st_*.png'))[:9]];w,h=i[0].size;o=Image.new('RGB',(w*3,h*3))
for n,a in enumerate(i):o.paste(a,(n%3*w,n//3*h))
o.save('$S/strip.png');print(o.size)"
