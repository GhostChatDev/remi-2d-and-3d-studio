from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'
T=[(1,0,0,116,120),(2,0,0,116,120),(3,1,0,116,120),(4,0,0,116,120),(4,0,1,116,120),(5,1,0,116,120)]
o=Image.new('RGB',(6*340,460),(0x8f,0x85,0x80))
for n,(f,cx,cy,w,h) in enumerate(T):
    a=Image.open(S+'sf_%d.png'%f).convert('RGB').crop((cx*w*3,cy*h*3,(cx+1)*w*3,(cy+1)*h*3)).resize((w,h),0)
    px=a.load(); pts=[(x,y) for x in range(w) for y in range(h) if px[x,y]==(0x1c,0x10,0x28)]
    x0=min(p[0] for p in pts);y0=min(p[1] for p in pts)
    x0=sorted(p[0] for p in pts)[len(pts)//2]; y0=sorted(p[1] for p in pts)[len(pts)//2]
    c=a.crop((x0-17,y0-24,x0+17,y0+22)).resize((340,460),0); o.paste(c,(n*340,0))
o.save(S+'strip.png')
