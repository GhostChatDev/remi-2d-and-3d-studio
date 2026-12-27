from PIL import Image,ImageDraw,ImageFont
import glob
S='/tmp/claude-0/s/105609512597/scratchpad/arcade/'; L=lambda n:Image.open(S+n+'.png').convert('RGBA'); W,H=2000,1500; bg=(236,232,220); o=Image.new('RGB',(W,H),bg); d=ImageDraw.Draw(o)
F=lambda s,b=True:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s); ink=(26,22,32); red=(178,34,46)
def put(im,x,y,k,f=0): im=im.resize((round(im.width*k),round(im.height*k)),f); o.paste(im,(int(x),int(y)),im); return im.size
def shadow(x,y,w): d.ellipse((x-w/2,y-14,x+w/2,y+14),fill=(206,200,186))
d.text((56,40),'WANDERER',font=F(58),fill=ink); d.text((58,108),'redesign, sample 1',font=F(24,False),fill=red); d.line((56,150,860,150),fill=ink,width=3)
hero=L('s_night'); shadow(500,1432,620); put(hero,10,1438-hero.height*5.6,5.6)
x0=1010
def head(t,x,y): d.text((x,y),t,font=F(24),fill=ink); d.line((x,y+36,x+90,y+36),fill=red,width=4)
head('HOW HE IS MADE',x0,44)
for i,(n,t) in enumerate((('s_body','1  Body sculpted'),('s_clay','2  Dressed, 117 parts'),('s_night','3  Light, then pixels'))):
    a=L(n); k=380/a.height; x=x0+i*325; put(a,x-20,96,k,0 if n=='s_night' and False else (Image.LANCZOS if n!='s_night' else Image.NEAREST)); d.text((x+18,484),t,font=F(19,False),fill=ink)
head('FACE, SET BY HAND',x0,540); c=hero.crop((68,14,118,54)); r=c.resize((c.width*9,c.height*9),0); q=Image.new('RGBA',r.size,(214,208,194,255)); q.alpha_composite(r); o.paste(q,(x0,592)); d.rectangle((x0,592,x0+q.width,592+q.height),outline=ink,width=3)
head('FROM ALL SIDES',x0+500,540)
for i,n in enumerate(('s_side','s_back')): a=L(n); b=a.getbbox(); a=a.crop(b); put(a,x0+490+i*245,592,360/a.height*1.0,0 if False else Image.NEAREST)
head('COLOURS TO CHOOSE',x0,1000)
for i,(n,t) in enumerate((('s_night','Night'),('s_crimson','Crimson'),('s_ash','Ash'))): a=L(n); put(a,x0-10+i*325,1040,380/a.height,Image.NEAREST); d.text((x0+100+i*325,1424),t,font=F(22),fill=ink)
o.save(S+'board.png'); print(o.size)
