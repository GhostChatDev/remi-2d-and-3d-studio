# Paints the surfaces of the street by code. Seamless, 512 or 256 wide.
import numpy as np, sys
from PIL import Image, ImageDraw, ImageFont
R=np.random.default_rng(7); OUT='city/'
def fbm(n,beta=1.8,seed=0,lo=0,sx=1,sy=1):
    r=np.random.default_rng(seed); f=np.fft.rfft2(r.standard_normal((n,n)))
    fy=np.fft.fftfreq(n)[:,None]*n*sy; fx=np.fft.rfftfreq(n)[None]*n*sx
    k=np.sqrt(fx*fx+fy*fy); k[0,0]=1; f*=k**(-beta/1.0)*(k>lo); f[0,0]=0
    a=np.fft.irfft2(f,(n,n)); a=(a-a.mean())/a.std(); return a
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
def C(h): return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)])
def save(name,rgb,h=None,rough=None,amp=2.0):
    Image.fromarray((np.clip(rgb,0,1)*255).astype('uint8')).save(OUT+name+'.png')
    if h is not None:
        dx=(np.roll(h,-1,1)-np.roll(h,1,1))*amp; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*amp
        n=np.stack([-dx,dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
        Image.fromarray(((n*.5+.5)*255).astype('uint8')).save(OUT+name+'_n.png')
def blur(a,k):
    n=a.shape[0]; f=np.fft.rfft2(a); y=np.fft.fftfreq(n)[:,None]; x=np.fft.rfftfreq(n)[None]; return np.fft.irfft2(f*np.exp(-2*(np.pi*k)**2*(x*x+y*y)),a.shape)
def cells(n,count,seed):
    r=np.random.default_rng(seed); p=r.random((count,2))*n; yy,xx=np.mgrid[0:n,0:n]; d1=np.full((n,n),1e9); d2=d1.copy(); wx=fbm(n,1.7,seed+1)*5; wy=fbm(n,1.7,seed+2)*5
    for q in p:
        dx=np.abs(xx+wx-q[0])%n; dx=np.minimum(dx,n-dx); dy=np.abs(yy+wy-q[1])%n; dy=np.minimum(dy,n-dy); d=np.hypot(dx,dy); m=d<d1; d2=np.where(m,d1,np.minimum(d2,d)); d1=np.where(m,d,d1)
    return d2-d1
def road(n=512):
    g=R.standard_normal((n,n)); grain=blur(g,.6); grain/=grain.std(); big=fbm(n,2.0,1); mid=fbm(n,1.5,2,6)
    v=.36+grain*.022+big*.022+mid*.016
    stones=(blur(R.standard_normal((n,n)),.55)>1.05*blur(g*0+1,1)*.62); v+=stones*.035
    c=v[...,None]*np.array([1.0,.965,.90])
    e=cells(n,9,5); crack=1-ss(.6,2.2,e); crack*=ss(-.1,.7,fbm(n,1.8,9)); c*=(1-.50*crack)[...,None]
    tar=(1-ss(3.0,4.6,cells(n,3,21)))*ss(-.2,.1,fbm(n,1.9,23)); c=mix(c,C('2a2826'),tar*.75)      # sealed joints
    for q in range(5):                                                                    # oil
        x,y=R.random(2)*n; yy,xx=np.mgrid[0:n,0:n]; d=np.hypot((xx-x+n/2)%n-n/2,(yy-y+n/2)%n-n/2)+mid*3; c*=(1-.22*(1-ss(4,22,d)))[...,None]
    save('road',c,grain*.10+stones*.25-crack*1.2+tar*.2,amp=1.1)
def walk(n=512):
    k=128; yy,xx=np.mgrid[0:n,0:n]; e=np.minimum(np.minimum(xx%k,k-1-xx%k),np.minimum(yy%k,k-1-yy%k)); ids=(yy//k)*4+xx//k; t=R.random(16)[ids]
    big=fbm(n,1.9,31); mid=fbm(n,1.4,32,5); g=blur(R.standard_normal((n,n)),.6); g/=g.std()
    v=.56+(t-.5)*.09+big*.035+mid*.025+g*.016; c=v[...,None]*np.array([1.,.955,.875])
    joint=1-ss(.6,2.2,e+0.0); dirt=1-ss(0,16,e+mid*4); c*=(1-.16*dirt)[...,None]; c*=(1-.55*joint)[...,None]
    for q in range(46):
        x,y=R.random(2)*n; r=R.uniform(1.0,2.6); d=np.hypot((xx-x+n/2)%n-n/2,(yy-y+n/2)%n-n/2); c*=(1-.35*(1-ss(r*.6,r,d)))[...,None]
    cr=(1-ss(.4,1.5,cells(n,5,41)))*ss(.2,.8,fbm(n,1.8,42)); c*=(1-.4*cr)[...,None]
    save('walk',c,ss(0,3,e)*1.2+g*.08-cr,amp=1.0)
def brick(name,cols,mortar,n=512,rows=48,per=16,seed=3,wear=.5):
    r=np.random.default_rng(seed); h=n/rows; w=n/per; yy,xx=np.mgrid[0:n,0:n]; row=(yy/h).astype(int); off=(row%2)*w/2; bx=((xx+off)%n)/w; col=bx.astype(int); fx=(bx-col)*w; fy=(yy/h-row)*h
    e=np.minimum(np.minimum(fx,w-fx),np.minimum(fy,h-fy))+fbm(n,1.0,seed+9)*.18; t=r.random((rows,per))[row,col]; pick=r.integers(0,len(cols),(rows,per))[row,col]; c=np.array([C(q) for q in cols])[pick]
    c=c*(.86+.28*t)[...,None]; g=blur(r.standard_normal((n,n)),.7); g/=g.std(); c*=(1+g*.045)[...,None]
    m=1-ss(.7,1.7,e); c=mix(c,C(mortar)*(1+g*.04)[...,None],m)
    streak=fbm(n,1.5,seed+4,0,1,6); big=fbm(n,2.0,seed+5); c*=(1+big*.05-ss(.5,2,streak)*.20*wear)[...,None]
    pale=ss(.9,1.9,fbm(n,1.8,seed+6))*.28*wear; c=mix(c,C('c8b8a0'),pale)
    save(name,c,ss(.6,2.2,e)*.9+t*.25+g*.05,amp=1.2)
def stone(n=512):
    r=np.random.default_rng(8); rows=8; per=4; h=n//rows; w=n//per; yy,xx=np.mgrid[0:n,0:n]; row=yy//h; bx=(xx+(row%2)*w//2)%n; e=np.minimum(np.minimum(bx%w,w-1-bx%w),np.minimum(yy%h,h-1-yy%h)); t=r.random((rows,per))[row,bx//w]
    g=blur(r.standard_normal((n,n)),.8); g/=g.std(); streak=fbm(n,1.5,50,0,1,7); big=fbm(n,1.9,51); c=C('b5a78c')*(.93+.14*t+g*.018+big*.03-ss(.4,2,streak)*.16)[...,None]; j=1-ss(.5,2.2,e); c*=(1-.45*j)[...,None]
    save('stone',c,ss(0,4,e)*1.3+g*.06,amp=1.0)
def plaster(n=512):
    g=blur(R.standard_normal((n,n)),.8); g/=g.std(); streak=fbm(n,1.4,60,0,1,8); big=fbm(n,1.9,61); c=np.ones((n,n,3))*(.80+g*.012+big*.035-ss(.3,2,streak)*.14)[...,None]*np.array([1,.985,.95]); save('plain',c,g*.12+big*.1,amp=.7)
def shutter(n=256):
    yy,xx=np.mgrid[0:n,0:n]; p=np.sin(yy*2*np.pi/16); g=fbm(n,1.5,70); c=C('8d8778')*(.78+.18*p+g*.04)[...,None]; rust=ss(.9,1.8,fbm(n,1.6,71,0,1,3)); c=mix(c,C('7a4a2c'),rust*.6); save('shutter',c,p*.5,amp=1.6)
def bark(n=128):
    s=fbm(n,1.3,80,0,4,1); save('bark',C('6b5a48')*(.8+s*.16)[...,None],s*.4,amp=1.5)
def window(n=512,name='window',frames=True):       # atlas 4 x 2 of whole windows: frame, two sashes, blinds, curtains, the sky in the glass
    im=np.zeros((n,n,3)); W=n//4; H=n//2; r=np.random.default_rng(12); yy,xx=np.mgrid[0:H,0:W]; cloud=fbm(n,1.9,90)
    for k in range(8):
        X=(k%4)*W; Y=(k//4)*H; u=xx/W; v=yy/H; sky=mix(np.ones((H,W,3))*C('26292b'),np.ones((H,W,3))*C('8fa0a6'),np.clip((.62-v-.35*(u-.5)+cloud[Y:Y+H,X:X+W]*.05)*1.1,0,1)); c=sky*.75
        inn=np.ones((H,W,3))*C(['3a342c','2c2a28','6a5434','332e2a','2a2c30','7a5c30','38322c','2e2c2a'][k])
        if k in(0,3,5,6):                                                                 # a blind, pulled down some way
            lim=[.42,0,0,.75,0,.55,.30,0][k]; b=C(['cfc2a2','','','b9b09a','','d8c08a','c2b8a4',''][k])*(.88+.12*np.sin(yy*np.pi/3)[...,None]) if k!=5 else C('d8c08a')*np.ones((H,W,1)); inn=np.where((v<lim)[...,None],b,inn)
        if k in(1,4,7):
            f=.80+.20*np.sin(xx*.55+np.sin(yy*.03)*2); side=ss(.02,.05,np.abs(u-.5)-.16-.10*v); inn=mix(inn,C(['','a89a86','','','8a5a4a','','','9aa09a'][k])*f[...,None],side)
        c=c*.45+inn*.62*(1.05-.45*v)[...,None]
        fr=np.zeros((H,W)); wd=C(['d8d0bc','4a4238','d8d0bc','6a3a2c','d8d0bc','3c4a44','d8d0bc','4a4238'][k]); m=9; edge=np.minimum(np.minimum(xx,W-1-xx),np.minimum(yy,H-1-yy)); fr=(edge<m)|(np.abs(yy-H//2)<4)|((np.abs(xx-W//2)<2)&(k%3!=2))
        fr=fr&frames
        sh=(np.roll(fr,5,0)|np.roll(fr,4,1)); c=np.where((sh&~fr)[...,None],c*.55,c); lit=.78+.22*((yy%(H//2))<4)-.12*(edge<2); c=np.where(fr[...,None],wd*lit[...,None],c); im[Y:Y+H,X:X+W]=c
    save(name,im)
def shops(n=1024):      # four shop fronts side by side, 256 x 256 each, painted: shelves, lamps, posters, door
    im=Image.new('RGB',(n,512)); d=ImageDraw.Draw(im); F=lambda s:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',s); r=np.random.default_rng(5)
    for k in range(4):
        X=k*256; warm=[(74,58,38),(48,56,58),(78,54,34),(52,46,58)][k]
        for y in range(512): f=1.25-.75*y/512; d.line([(X,y),(X+255,y)],fill=tuple(int(q*f) for q in warm))
        for q in range(3): d.rectangle([X+20+q*80,26,X+76+q*80,34],fill=(255,236,190))
        for s in range(4):
            y=150+s*72; d.rectangle([X+8,y,X+168,y+6],fill=(30,24,20))
            x=X+12
            while x<X+160:
                w=int(r.integers(7,19)); h=int(r.integers(18,50)); col=[tuple(int(v) for v in (np.array([128,108,84])*r.uniform(.6,1.35)+r.integers(-34,34,3)).clip(20,220)) for _ in range(1)][0]; m=.55+.3*(s==0); d.rectangle([x,y-h,x+w,y-1],fill=tuple(int(v*m) for v in col)); d.line([(x,y-h),(x,y-1)],fill=tuple(int(v*m*1.25) for v in col)); x+=w+int(r.integers(1,6))
        d.rectangle([X+180,60,X+250,511],fill=(34,30,28)); d.rectangle([X+187,68,X+243,400],fill=tuple(int(q*.9) for q in warm)); d.rectangle([X+187,412,X+243,500],fill=(48,42,36)); d.rectangle([X+186,250,X+190,300],fill=(200,190,160))
        for q in range(3):
            x=X+14+q*52+int(r.integers(0,8)); y=330+int(r.integers(0,40)); col=[(214,190,120),(190,70,50),(70,110,130),(230,226,210)][int(r.integers(0,4))]; d.rectangle([x,y,x+38,y+52],fill=col); d.rectangle([x+5,y+7,x+33,y+13],fill=(40,34,30)); [d.line([(x+5,y+20+j*7),(x+30-j*3,y+20+j*7)],fill=(90,80,70),width=2) for j in range(4)]
        d.rectangle([X+196,120,X+234,142],fill=(200,60,40)); d.text((X+199,122),'OPEN',font=F(12),fill=(255,240,210))
        for y in (0,96): d.rectangle([X,y,X+255,y+5],fill=(66,58,48))
        for x in (0,84,172,250): d.rectangle([X+x,0,X+x+5,511],fill=(70,62,50)); d.line([(X+x,0),(X+x,511)],fill=(120,108,86))
        d.rectangle([X,440,X+176,511],fill=(58,50,42)); d.rectangle([X+10,452,X+80,500],fill=(68,59,50)); d.rectangle([X+92,452,X+166,500],fill=(68,59,50))
    a=np.asarray(im)/255.; yy,xx=np.mgrid[0:512,0:n]; ref=ss(.0,1.2,fbm(1024,1.9,95)[:512,:]); glass=np.clip(1-yy/300-((xx%256)/256)*.35,0,1)*.30; a=a*(1-glass[...,None])+C('a8b2ac')*glass[...,None]*(.8+.3*ref[...,None]); save('shops',a)
def rim(n=256):          # a wheel seen from the side: tyre, rim, seven spokes, hub
    yy,xx=(np.mgrid[0:n,0:n]-n/2+.5)/(n/2); r=np.hypot(xx,yy); a=np.arctan2(yy,xx); c=np.ones((n,n,3))*.055; c*=(1+.5*ss(.93,.96,r)*(1-ss(.97,1,r)))[...,None]; c=mix(c,np.ones((n,n,3))*.10,((r>.80)&(r<.82))*1.0)
    lit=.62-.22*yy; metal=np.stack([lit,lit,lit*1.02],-1); sp=np.abs(((a/(2*np.pi)*7)%1)-.5)*2; w=ss(.42,.52,sp+.10*(1-r)); inner=(r<.70)*1.0; c=mix(c,metal*.12,inner); c=mix(c,metal,inner*w*(r<.62)); c=mix(c,metal*(1.12-.9*np.abs(r-.665)*8)[...,None],((r>.60)&(r<.72))*1.0); c=mix(c,metal*.95,(r<.17)*1.0); c=mix(c,metal*.4,((r>.165)&(r<.185))*1.0)
    for k in range(5):
        q=k*2*np.pi/5; d=np.hypot(xx-np.cos(q)*.115,yy-np.sin(q)*.115); c=mix(c,metal*.35,(d<.022)*1.0)
    im=Image.fromarray((np.clip(np.dstack([c,(r<.99)*1.0]),0,1)*255).astype('uint8')); im.save(OUT+'rim.png')
def sky(w=1024,h=512):
    n=1024; a=fbm(n,2.6,101,1,1,1.8)+.22*fbm(n,2.0,102,8,1,1.4); a/=a.std(); yy,xx=np.mgrid[0:h,0:w]; el=np.clip(1-yy/(h/2),0,1)
    top=C('4f7ba6'); mid=C('8fb0c4'); low=C('e6d6b0'); c=mix(np.ones((h,w,3))*low,np.ones((h,w,3))*mid,ss(0,.16,el)); c=mix(c,np.ones((h,w,3))*top,ss(.10,.60,el))
    p=(1.0/(el+.16)); sy=(p*150)%n; sx=(xx+0*yy)%n; cl=a[sy.astype(int),sx.astype(int)]; cov=ss(-.1,1.5,cl)*ss(.03,.22,el)*(1-.5*ss(.6,1,el)); up=a[((sy+9)%n).astype(int),sx.astype(int)]; lit=np.clip(.92+(cl-up)*.35,.72,1.08)
    c=mix(c,C('f6ead0')*lit[...,None],cov*.80)
    g=C('6a6256'); c=mix(c,np.ones((h,w,3))*g,ss(h/2-1,h/2+26,yy)); save('sky',c)
def leafs(n=128):
    im=Image.new('RGBA',(n*4,n*4),(120,120,40,0)); d=ImageDraw.Draw(im); r=np.random.default_rng(4)
    for q in range(130):
        a=r.random()*6.28; m=np.sqrt(r.random())*n*1.75; x=n*2+np.cos(a)*m; y=n*2+np.sin(a)*m; t=r.random()*6.28; l=r.uniform(22,40); w=l*.42; v=int(r.uniform(120,255)); u=np.array([np.cos(t),np.sin(t)]); s=np.array([-u[1],u[0]]); pts=[tuple(np.array([x,y])+u*l*i+s*w*j) for i,j in((-1,0),(-.3,.9),(.4,.7),(1,0),(.4,-.7),(-.3,-.9))]; d.polygon(pts,fill=(v,v,v,255)); d.line([pts[0],pts[3]],fill=(int(v*.7),)*3+(255,),width=3)
    im.resize((n,n),Image.LANCZOS).save(OUT+'leaf.png')
def cloth(n=256):
    yy,xx=np.mgrid[0:n,0:n]; g=blur(R.standard_normal((n,n)),.7); g/=g.std(); b=fbm(n,1.7,110); weave=((xx+yy)%4<2)*1.0; save('cloth',np.ones((n,n,3))*(.86+g*.03+b*.05+weave*.03)[...,None],b*.9+g*.05,amp=1.2)
road();walk();brick('brickr',['8a4a36','96543c','7c4030','a06048','6e3a2e'],'8f8272');brick('brickb',['8a765c','96805f','7a6852','a08c70'],'6e6353',seed=17);brick('brickd',['5a3a32','66443a','4e322c'],'463c36',seed=27);stone();plaster();shutter();bark();window();window(name='inside',frames=False);rim();shops();sky();leafs();cloth()
def far(n=256):         # a wall of small windows for the towers of the skyline
    r=np.random.default_rng(3); yy,xx=np.mgrid[0:n,0:n]; t=r.random((16,16))[yy//16,xx//16]; w=((xx%16>3)&(xx%16<12)&(yy%16>3)&(yy%16<13)); c=np.where(w[...,None],np.stack([.34+.2*t,.40+.2*t,.46+.2*t],-1),np.ones((n,n,3))*.86); save('far',c,np.zeros((n,n)))
far()
s=Image.new('RGB',(1536,1024))
for i,k in enumerate(['road','walk','brickr','brickb','stone','window']): s.paste(Image.open(OUT+k+'.png').convert('RGB'),((i%3)*512,i//3*512))
s.save('shots/tex.png'); s=Image.new('RGB',(1024,1024)); s.paste(Image.open(OUT+'shops.png')); s.paste(Image.open(OUT+'sky.png'),(0,512)); s.save('shots/tex2.png')
