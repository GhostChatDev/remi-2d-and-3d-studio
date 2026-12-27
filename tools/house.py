import json
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'
def cells(d,n,w):
    a=json.load(open(S+d+'/'+n+'.json')); im=Image.open(S+d+'/'+n+'.png').convert('RGBA'); W,H=a['cell']
    return [im.crop((f%a['across']*W,f//a['across']*H,f%a['across']*W+W,f//a['across']*H+H)) for f in w(a['moves'])]
o=Image.new('RGB',(1500,1130),(0x6f,0x8f,0x92)); x=0
for c in cells('th2','old_house',lambda m:[m['live']['from']+3,m['turning']['from']+3]): c=c.resize((c.width*3,c.height*3),0); o.paste(c,(x,0),c); x+=c.width-40
x=0
for n,f in [('robot',lambda m:[0,m['walk']['from']+4]),('chest',lambda m:[0,m['open']['from']+6]),('barrel',lambda m:[0]),('chair',lambda m:[0]),('car',lambda m:[0])]:
    for c in cells('th',n,f): c=c.resize((c.width*3,c.height*3),0); o.paste(c,(x,1120-c.height),c); x+=c.width
tr=cells('th','tree',lambda m:[0])[0]; tr=tr.resize((tr.width*3,tr.height*3),0); o.paste(tr,(1500-tr.width,790-tr.height),tr)
o.save(S+'house.png')
