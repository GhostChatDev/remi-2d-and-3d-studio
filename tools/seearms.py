import json
from PIL import Image
D='/tmp/claude-0/s/105609512597/scratchpad/wtArmory/starters/side-action/art/arms'; d=json.load(open(D+'.json')); im=Image.open(D+'.png').convert('RGBA'); o=Image.new('RGB',(1700,760),(150,158,146)); x=y=0; h=0
for n,a in d['arms'].items():
    q=a['at'][46]; c=im.crop((q[0],q[1],q[0]+q[2],q[1]+q[3])); c=c.resize((c.width*2,c.height*2),0)
    if x+c.width>1700: x,y,h=0,y+h+10,0
    o.paste(c,(x,y),c); x+=c.width+20; h=max(h,c.height)
o.save('/tmp/claude-0/s/105609512597/scratchpad/v.png')
