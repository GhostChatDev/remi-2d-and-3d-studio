from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'; import sys
B={'rook':[(82,120,126,164),(142,108,186,152)],'vesper':[(108,120,152,164),(160,110,204,154)]}
o=Image.new('RGB',(4*440,880),(236,232,220))
for i,n in enumerate(('rook','vesper')):
    a=Image.open(S+'cast/%s.png'%n).convert('RGBA'); print(a.size)
    for j,b in enumerate(B[n]): c=a.crop(b).resize((440,440),0); o.paste(c,((i*2+j)*440,0),c)
    c=a.crop((60,90,210,170)).resize((825,440),0); o.paste(c,(i*880,440),c)
o.save(S+'v.png')
