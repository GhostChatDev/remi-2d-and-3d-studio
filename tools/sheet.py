from PIL import Image
import json,sys
S='/tmp/claude-0/s/105609512597/scratchpad/wtK/starters/'
rows=[('run-shoot','boiler','ko',230,220),('run-shoot','boiler','throw_item',230,220),('run-shoot','flyer','ko',150,130),('run-shoot','stove','rush',150,120),('run-shoot','foe','projectile',150,120)]
W=1610;H=sum(r[4] for r in rows);o=Image.new('RGB',(W,H),(0x24,0x38,0x58));y=0
for k,n,c,w,h in rows:
    j=json.load(open(S+k+'/art/'+n+'.json'));im=Image.open(S+k+'/art/'+n+'.png').convert('RGBA')
    fr=[f for ph in j['clips'][c].values() for f in ph]; step=max(1,len(fr)*w//W+ (1 if len(fr)*w%W else 0))
    for i,f in enumerate(fr[::step]):
        a=im.crop((f[0],f[1],f[0]+f[2],f[1]+f[3])); o.paste(a,(i*w+w//2-f[4],y+h-28-f[5]),a)
    y+=h
o.save('/tmp/claude-0/s/105609512597/scratchpad/strip.png')
