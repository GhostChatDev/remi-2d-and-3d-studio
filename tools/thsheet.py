import json,sys
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/th/'; k=3
o=Image.new("RGB",(1500,2600),(0x6f,0x8f,0x92)); y=0; rowh=0; x=0
for n in sys.argv[1:]:
    a=json.load(open(S+n+'.json')); im=Image.open(S+n+'.png').convert('RGBA'); w,h=a['cell']
    fr=[]
    for m,b in a['moves'].items():
        if m=='still': fr.append(b['from'])
        elif m=='turning': fr+= [b['from']+1,b['from']+2,b['from']+4,b["from"]+6]
        else: fr+=[b['from']+int((b['frames']-1)*q) for q in (0.3,0.62,1)]
    W=len(fr)*w*k
    if x+W>1500: x=0; y+=rowh; rowh=0
    for f in fr:
        c=im.crop((f%a['across']*w,f//a['across']*h,f%a['across']*w+w,f//a['across']*h+h)).resize((w*k,h*k),0); o.paste(c,(x,y),c); x+=w*k
    rowh=max(rowh,h*k); x+=12
o=o.crop((0,0,1500,y+rowh)); o.save(S+"sheet.png"); print(o.size)
