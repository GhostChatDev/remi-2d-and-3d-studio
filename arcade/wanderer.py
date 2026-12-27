from kit import *
t0=time.time(); M=Model(); V=A
J=dict(pel=V([0,0,1.01]),chest=V([0.005,-0.005,1.38]),neck=V([0.0,0.012,1.57]),
 shR=V([-0.205,-0.030,1.488]),elR=V([-0.335,0.010,1.235]),wrR=V([-0.400,-0.125,1.020]),fiR=V([-0.415,-0.170,0.950]),
 shL=V([0.205,0.050,1.500]),elL=V([0.395,0.085,1.275]),wrL=V([0.345,-0.150,1.205]),fiL=V([0.318,-0.225,1.225]),
 hiR=V([-0.092,0,0.985]),knR=V([-0.235,-0.085,0.530]),anR=V([-0.300,0.035,0.105]),toR=V([-0.375,-0.135,0.045]),
 hiL=V([0.092,0,0.985]),knL=V([0.205,-0.110,0.535]),anL=V([0.275,-0.005,0.105]),toL=V([0.360,-0.165,0.045]))
# ---- body under the clothes
def torso(q,m=0.0):
    d=ball(q,[0,0.0,1.385],[0.170+m,0.112+m,0.150+m]); d=melt(d,ball(q,[0,-0.005,1.18],[0.128+m,0.090+m,0.150+m]),0.06); d=melt(d,ball(q,[0,0.005,1.00],[0.142+m,0.104+m,0.095+m]),0.05)
    for s in (-1,1):
        d=melt(d,bone(q,[s*0.03,0.02,1.550],[s*0.19,0.012,1.482],0.046+m,0.056+m),0.05); d=melt(d,ball(q,[s*0.072,-0.075,1.405],[0.078+m,0.045+m,0.058+m]),0.03)
    return d
def arm(q,s,m=0.0): return way(q,[J['sh'+s],J['el'+s],J['wr'+s]],[0.066+m,0.050+m,0.034+m])
def leg(q,s,m=0.0):
    k,a=J['kn'+s],J['an'+s]; d=way(q,[J['hi'+s],k,a],[0.093+m,0.060+m,0.041+m]); c=k*0.62+a*0.38+V([0,0.030,0]); return melt(d,ball(q,c,[0.056+m,0.060+m,0.105+m]),0.04)
def fist(q,c,g,d,big=1.0):
    """c: middle; g: along the knuckles; d: from the wrist to the knuckles"""
    g=unit(g); d=unit(d-(V(d)@g)*g); s=np.cross(g,d); p=(q-c)/big
    e=box(np.stack([p@g,p@d,p@s],-1)+[0,0.012,0],[0,0,0],[0.040,0.036,0.024],0.016)
    for i in range(4):
        k=g*(0.031-0.0207*i); r=0.0128-0.0008*abs(i-1.2); f=way(p,[k+d*0.018+s*0.018,k+d*0.040+s*0.006,k+d*0.036-s*0.020,k+d*0.012-s*0.030],[r,r*1.05,r,r*0.9]); e=melt(e,f,0.0035)
    return melt(e,way(p,[g*0.040-d*0.030-s*0.010,g*0.044+d*0.002-s*0.028,g*0.016+d*0.018-s*0.040],[0.0150,0.0135,0.0115]),0.004)*big
gR,gL=unit([-0.50,-0.28,-0.82]),unit([0.30,0.15,0.94])
# trousers
def trousers(q):
    d=torso(q,0.012); d=np.maximum(d,q[...,2]-1.10)
    for s in 'RL':
        k,a,hi=J['kn'+s],J['an'+s],J['hi'+s]; e=leg(q,s,0.022)-ridges(q,k+V([0,0,0.03]),a-hi,0.10,0.010,2.2,1.0)-ridges(q,k*0.55+a*0.45,a-k,0.10,0.012,2.6,2.4)-ridges(q,hi*0.65+k*0.35,k-hi,0.13,0.008,2.0,0.4)-0.0035*noise(q,34,3); d=melt(d,e,0.035)
    return np.maximum(d,0.40-q[...,2])
M.add('trousers',[-0.42,-0.24,0.38],[0.42,0.22,1.12],trousers,'trousers',0.0060)
for s in 'RL':
    k,a,t=J['kn'+s],J['an'+s],J['to'+s]; n=unit(a-k); f=unit((t-a)*V([1,1,0]))
    def boot(q):
        sh=leg(q,s,0.020)-ridges(q,a+V([0,0,0.055]),n,0.055,0.009,1.8,0.7)-0.003*noise(q,40,5); sh=np.maximum(sh,-((q-k)@n)+0.115)
        ft=melt(bone(q,a-f*0.045+V([0,0,-0.045]),a+f*0.075+V([0,0,-0.055]),0.050,0.052),bone(q,a+f*0.075+V([0,0,-0.055]),t+V([0,0,0.006]),0.052,0.036,[1,1,0.85]),0.02); return np.maximum(melt(sh,ft,0.05),0.022-q[...,2])
    lo,hi=np.minimum(np.minimum(k,a),t)-[0.12,0.12,0.12],np.maximum(np.maximum(k,a),t)+[0.12,0.12,0.02]; lo[2]=0
    M.add('boot'+s,lo,hi,boot,'leather_dark',0.0055)
    M.add('sole'+s,lo-[0,0,0.01],V([hi[0],hi[1],0.08]),lambda q:np.maximum(np.maximum(melt(bone(q,a-f*0.045+V([0,0,-0.045]),a+f*0.075+V([0,0,-0.055]),0.055,0.057),bone(q,a+f*0.075+V([0,0,-0.055]),t+V([0,0,0.006]),0.057,0.041,[1,1,0.85]),0.02),q[...,2]-0.030),0.0-q[...,2]),'black',0.0050)
    M.add('cuff'+s,k-0.14,k+0.14,lambda q:np.maximum(np.abs(leg(q,s,0.031))-0.008,np.abs((q-k)@n-0.118-0.02*np.sin(np.arctan2(q[...,1]-k[1],q[...,0]-k[0])*2))-0.022),'leather',0.0050)
    for j,z in enumerate((0.205,0.275,0.345)):
        M.add(f'strap{s}{j}',a-[0.13,0.13,-0.0],a+[0.13,0.13,0.42],lambda q:np.maximum(np.abs(leg(q,s,0.029))-0.0055,np.abs((q-k)@n-z+0.05*((q-k)@unit([1,0.2,0])))-0.0105),'leather',0.0046)
        o=k+n*z; b=o+unit(V([-0.35,-1,0]))*0.098
        M.add(f'hardbuckle{s}{j}',b-0.045,b+0.045,lambda q:np.maximum(box(q,b,[0.017,0.024,0.017],0.004),-box(q,b,[0.0095,0.06,0.0095],0.002)),'steel',0.0032)
    c=k+V([0,-0.052,0.018]);                                   # knee plate, three layers that run out in points
    for j in range(3):
        M.add(f'hardknee{s}{j}',c-0.13,c+0.13,lambda q:np.maximum(np.maximum(np.abs(ball(q,k+V([0,0.01,0.03-0.052*j]),[0.092+0.004*j,0.098+0.004*j,0.090]))-0.0055,q[...,1]-k[1]+0.022),np.maximum((q[...,2]-(c[2]+0.075-0.052*j))+1.0*np.abs(q[...,0]-c[0])*(1.5 if j==0 else 0.25),(c[2]-0.030-0.052*j)-q[...,2]+0.75*np.abs(q[...,0]-c[0]))),'steel',0.0042)
# shirt, chest straps, belts
M.add('shirt',[-0.26,-0.17,1.0],[0.26,0.17,1.62],lambda q:np.maximum(torso(q,0.012)-0.004*noise(q,40,8)-ridges(q,[0,0,1.16],[0.1,0,1],0.10,0.008,2.6,0.5),1.04-q[...,2]),'shirt',0.0055)
def strapline(q,a,b,w,off=0.026): 
    a,b=V(a),V(b); n=unit(b-a); m=unit(np.cross(n,[0,1,0])); return np.maximum(np.abs(torso(q,off))-0.0065,np.abs((q-a)@m)-w)
M.add('chest_strap',[-0.26,-0.20,1.05],[0.26,0.0,1.58],lambda q:strapline(q,[-0.17,-0.1,1.50],[0.14,-0.1,1.10],0.021),'leather',0.0046)
M.add('hardplate_strap',[-0.10,-0.19,1.27],[0.06,-0.08,1.42],lambda q:np.maximum(np.maximum(np.abs(torso(q,0.036))-0.005,np.abs((q-V([-0.030,0,1.325]))@unit([0.79,0,0.61]))-0.031),np.abs((q-V([-0.030,0,1.325]))@unit([-0.61,0,0.79]))-0.028),'steel',0.0036)
belt=lambda q,z,tilt,w,off:np.maximum(np.abs(torso(q,off))-0.0085,np.abs(q[...,2]-z-tilt*q[...,0])-w)
M.add('belt',[-0.24,-0.19,1.0],[0.24,0.19,1.16],lambda q:belt(q,1.075,0.03,0.026,0.030),'leather',0.0046); M.add('belt2',[-0.25,-0.20,0.90],[0.25,0.20,1.16],lambda q:belt(q,1.025,0.26,0.019,0.036),'leather',0.0046)
M.add('hardbuckle',[-0.08,-0.19,1.0],[0.08,-0.06,1.14],lambda q:np.maximum(box(q,[0.0,-0.130,1.075],[0.046,0.020,0.036],0.008),-box(q,[0.0,-0.150,1.075],[0.029,0.016,0.020],0.004)),'gold',0.0034); M.add('hardpin',[-0.05,-0.18,1.05],[0.06,-0.09,1.10],lambda q:box(q,[0.006,-0.143,1.075],[0.030,0.007,0.0055],0.002),'gold',0.0030)
M.add('pouch',[0.08,-0.24,0.88],[0.26,-0.02,1.10],lambda q:np.minimum(box(q,[0.158,-0.105,0.985],[0.048,0.036,0.052],0.018),box(q,[0.160,-0.120,1.018],[0.053,0.032,0.026],0.014)),'leather',0.0046); M.add('hardpouch',[0.12,-0.22,0.95],[0.20,-0.10,1.03],lambda q:ball(q,[0.162,-0.153,0.996],[0.011,0.009,0.011]),'gold',0.0030)
# coat: a shell round trunk and arms, open ahead, long tails that end in torn points
rnd=np.random.default_rng(11); teeth=np.cumsum(rnd.uniform(0.07,0.17,60)); teeth=teeth/teeth[-1]*2*math.pi-math.pi; depthT=np.where(np.arange(60)%2==0,rnd.uniform(0.02,0.10,60),rnd.uniform(-0.20,-0.05,60)); depthT[-1]=depthT[0]
def coat(q):
    d=torso(q,0.034)-ridges(q,[0,0,1.16],[0.2,0,1],0.10,0.010,2.4,1.5)-0.004*noise(q,30,2)
    for s in 'RL':
        e=arm(q,s,0.026)-ridges(q,J['el'+s],J['wr'+s]-J['sh'+s],0.085,0.014,2.6,0.8 if s=='R' else 2.0)-ridges(q,J['el'+s]*0.35+J['wr'+s]*0.65,J['wr'+s]-J['el'+s],0.06,0.010,2.2,1.4)-ridges(q,J['sh'+s]*0.6+J['el'+s]*0.4,J['el'+s]-J['sh'+s],0.09,0.007,2.0,0.4); n=unit(J['wr'+s]-J['el'+s]); e=np.where((q-J['wr'+s])@n>-0.06,np.maximum(e,(q-J['wr'+s])@n+0.050),e); d=melt(d,e,0.035)
    d=np.maximum(d,-(torso(q,0.018)))
    open_=0.045+np.clip(q[...,2]-1.10,0,1)*0.13+np.clip(1.10-q[...,2],0,1)*0.6; d=np.where(q[...,1]<0.01,np.maximum(d,open_-np.abs(q[...,0]-0.004)),d); return np.maximum(np.maximum(d,1.03-q[...,2]),q[...,2]-1.60)
M.add('coat',[-0.50,-0.30,1.0],[0.50,0.20,1.63],coat,'coat',0.0058)
def tails(q,thick=0.0075,inner=0.0):
    z=q[...,2]; t=np.clip((1.10-z)/0.92,0,1); wx,wy=0.178+0.225*t**1.15,0.135+0.150*t**1.1; a=np.arctan2(q[...,0]/wx,(q[...,1]-0.035*t)/wy); r=np.hypot(q[...,0]/wx,(q[...,1]-0.035*t)/wy)
    fold=1+(0.02+0.115*t)*np.sin(a*7+1.0+1.2*t)+(0.02+0.05*t)*np.sin(a*13+2.0-t)-inner; d=(np.abs(r-fold)*np.minimum(wx,wy)-thick)*0.62
    d=np.maximum(d,z-1.105); gap=math.pi-(0.38+0.62*t**0.8); d=np.maximum(d,(np.abs(a)-gap)*0.10); hem=0.235+np.interp(a,teeth,depthT)+0.05*np.cos(a); d=np.maximum(d,(hem-z)*0.5)
    for k,(c,top) in enumerate(((-1.9,0.62),(-0.7,0.50),(0.55,0.66),(1.75,0.55))): d=np.where(z<top,np.maximum(d,((top-z)*0.16-np.abs(a-c-0.12*(top-z)))*0.16),d)
    return d
M.add('tails',[-0.52,-0.36,0.02],[0.52,0.36,1.12],tails,'coat',0.0062,2); M.add('tails_in',[-0.52,-0.36,0.02],[0.52,0.36,1.10],lambda q:np.maximum(tails(q,0.0065,0.045),0.0),'lining',0.0066,2) if False else None
M.add('tails_in',[-0.52,-0.36,0.04],[0.52,0.36,1.10],lambda q:tails(q,0.0060,0.055),'lining',0.0064,2)
# collar, lapels, mantle over the shoulders
M.add('collar',[-0.17,-0.17,1.50],[0.17,0.16,1.74],lambda q:np.maximum(np.maximum((np.abs(np.hypot(q[...,0]/1.10,(q[...,1]-0.012)/0.95)-(0.092+0.30*np.clip(q[...,2]-1.56,0,1)))-0.0075)*0.85,1.525-q[...,2]),np.maximum(q[...,2]-1.685-0.05*np.cos(np.arctan2(q[...,0],q[...,1])),np.where(q[...,1]<0,0.052+0.35*np.clip(q[...,2]-1.56,0,1)-np.abs(q[...,0]),-1))),'coat',0.0048)
teethM=np.where(np.arange(60)%2==0,rnd.uniform(0.0,0.03,60),rnd.uniform(-0.085,-0.03,60)); teethM[-1]=teethM[0]
def mantle(q,off,low):
    base=torso(q,0.0)
    for s in 'RL': base=melt(base,bone(q,J['sh'+s],J['sh'+s]*0.45+J['el'+s]*0.55,0.062,0.066),0.07)
    a=np.arctan2(q[...,0],q[...,1]); d=np.abs(base-off-0.012*np.sin(a*9+2)*np.clip((1.52-q[...,2])*7,0,1)-0.007*np.sin(a*17+q[...,2]*30)*np.clip((1.50-q[...,2])*8,0,1)-0.006*noise(q,26,9)-0.10*np.clip(1.50-q[...,2],0,1))-0.0075; hem=low+np.interp(a,teeth,teethM)-0.05*np.cos(a)
    return np.maximum(np.maximum(d*0.8,hem-q[...,2]),np.maximum(q[...,2]-1.66,np.where(q[...,1]<0,0.020+0.75*np.clip(1.57-q[...,2],0,1)-np.abs(q[...,0]+0.02),-1)))
M.add('mantle',[-0.40,-0.25,1.18],[0.42,0.27,1.68],lambda q:mantle(q,0.044,1.345),'mantle',0.0056,2)
# scarf: a thick roll and two long torn ends blown to one side
def scarf(q):
    c=q-V([0,-0.004,1.600]); a=np.arctan2(c[...,1],c[...,0]); r=np.hypot(c[...,0]/1.02,c[...,1]); z=c[...,2]-0.030*np.sin(a)*0.9; tube=np.hypot(r-0.090,z/1.25); w=np.arctan2(z,r-0.090); return tube-0.041-0.0065*np.sin(3*w+2*a)-0.004*np.sin(7*w+5*a+1)
M.add('scarf',[-0.17,-0.18,1.51],[0.17,0.16,1.70],scarf,'scarf',0.0046)
for (p,w,seed) in (([[0.06,0.09,1.60],[0.18,0.16,1.640],[0.32,0.19,1.605],[0.46,0.20,1.655],[0.60,0.20,1.620],[0.74,0.22,1.690]],[0.05,0.085,0.115,0.125,0.105,0.012],1),([[0.05,0.10,1.58],[0.19,0.19,1.575],[0.33,0.23,1.500],[0.47,0.24,1.515],[0.60,0.26,1.440]],[0.05,0.08,0.10,0.085,0.004],2)):
    s_,f_=lock(p,w,[0.020,0.016,0.014,0.012,0.004],[0.35,4.0,1.3],turns=40); s_=s_+0.010*np.sin(s_[:,:1]*38+seed)*V([0,0.5,1]); M.raw('scarf_end%d'%seed,s_,f_,'scarf')
for i,z in enumerate((1.345,1.255,1.165)):
    for sx in (-1,1):
        b=V([0.004+sx*(0.100+0.13*max(z-1.10,0)),-0.17,z]); M.add(f'hardbutton{i}{sx}',b-[0.03,0.09,0.03],b+[0.03,0.12,0.03],lambda q:np.maximum(np.maximum(np.abs(torso(q,0.050))-0.008,np.hypot(q[...,0]-b[0],q[...,2]-b[2])-0.0125),q[...,1]),'gold',0.0034)
# one steel shoulder with a spike, forearm steel, gloves
c=J['shL']+V([0.022,0.0,0.028])
for j in range(3):
    M.add(f'hardshoulder{j}',c-0.17,c+0.17,lambda q:np.maximum(np.maximum(np.abs(ball(q,c+V([0.020*j,0,-0.042*j]),[0.112+0.004*j,0.116,0.100]))-0.0065,(c[2]-0.020-0.046*j)-q[...,2]-0.10*(q[...,0]-c[0])),-(q[...,0]-c[0])-0.075),'steel',0.0046)
M.add('hardspike',c-[0.05,0.08,0.0],c+[0.17,0.08,0.24],lambda q:bone(q,c+V([0.045,0,0.075]),c+V([0.095,0,0.205]),0.032,0.002,[1,0.8,1]),'steel',0.0044)
for s,g_ in (('R',gR),('L',gL)):
    e,w,fi=J['el'+s],J['wr'+s],J['fi'+s]; n=unit(w-e)
    M.add('glove'+s,fi-0.10,fi+0.10,lambda q:fist(q,fi,g_,fi-w,1.12),'glove',0.0038); lo,hi=np.minimum(e,w)-0.11,np.maximum(e,w)+0.11
    M.add('wrap'+s,lo,hi,lambda q:np.maximum(arm(q,s,0.014)-0.0035*np.sin(((q-w)@n)*190+1.5*np.sin(np.arctan2(q[...,0]-w[0],q[...,2]-w[2]))),np.maximum(-((q-w)@n)-0.075,((q-w)@n)-0.030)),'wrap',0.0042)
    for j in range(2):
        M.add(f'hardarm{s}{j}',lo,hi,lambda q:np.maximum(np.maximum(np.abs(arm(q,s,0.034+0.004*j))-0.0060,np.abs((q-w)@n+0.075+0.066*j)-0.036),((q-w)@unit([0.1,1,-0.1]))-0.012),'steel',0.0042)
# the blade
hold=J['fiR']; d=gR; up=unit(np.cross(d,[-0.28,-0.95,0.06])); side=np.cross(d,up)
def plate(name,pts,deep,mat):
    p=A(pts,float); n=len(p); mid=p.mean(0); c_=-0.105*np.clip((p[:,0]-0.075)/0.945,0,1)**2; inner=np.stack([p[:,0],c_+(p[:,1]-c_)*0.25],1); rows=[(inner,-deep),(p,-deep*0.12),(p,deep*0.12),(inner,deep)]
    s_=np.concatenate([hold+u[:,:1]*d+u[:,1:]*up+side*k for u,k in rows]); f_=[(r*n+i,r*n+(i+1)%n,(r+1)*n+(i+1)%n,(r+1)*n+i) for r in range(3) for i in range(n)]+[tuple(range(n))[::-1],tuple(3*n+i for i in range(n))]; M.raw(name,s_,f_,mat)
x=np.linspace(0.075,1.02,40); bow=-0.105*((x-0.075)/0.945)**2; wide=0.0225-0.004*(x-0.075); wide=np.where(x>0.84,wide*np.clip((1.02-x)/0.18,0.02,1)**0.75,wide)
plate('hardblade',np.concatenate([np.stack([x,bow+wide*0.55],1),np.stack([x,bow-wide],1)[::-1]]),0.0085,'steel_blade')
M.add('grip',hold-0.30,hold+0.30,lambda q:bone(q,hold-d*0.20,hold+d*0.055,0.0165,0.0175)-0.0028*np.abs(np.sin(((q-hold)@d)*95)),'wrap',0.0044); M.add('hardguard',hold+d*0.066-0.08,hold+d*0.066+0.08,lambda q:np.maximum(np.linalg.norm(np.stack([(q-hold)@up,((q-hold)@side)*1.5],-1),axis=-1)-0.058,np.abs((q-hold)@d-0.066)-0.0085),'gold',0.0040); M.add('hardknob',hold-d*0.21-0.05,hold-d*0.21+0.05,lambda q:ball(q,hold-d*0.21,[0.024]*3),'gold',0.0036)
# ---- head
HC=V([-0.004,-0.022,1.742]); yaw,pitch=math.radians(-30),math.radians(8); fw=V([math.sin(yaw)*math.cos(pitch),-math.cos(yaw)*math.cos(pitch),-math.sin(pitch)]); lt=unit(np.cross(fw,[0,0,1]))*-1; tp=np.cross(lt,fw)*-1; tp=tp if tp[2]>0 else -tp
loc=lambda q:np.stack([(q-HC)@lt,(q-HC)@fw,(q-HC)@tp],-1); glob=lambda p:HC+p[0]*lt+p[1]*fw+p[2]*tp
def head(p):
    d=ball(p,[0,-0.014,0.048],[0.074,0.092,0.080]); d=melt(d,ball(p,[0,0.028,-0.008],[0.0575,0.056,0.078]),0.03)
    for s in (-1,1):
        d=melt(d,bone(p,[s*0.056,-0.004,-0.040],[s*0.019,0.060,-0.095],0.0195,0.0150),0.022); d=melt(d,ball(p,[s*0.043,0.050,-0.016],[0.021,0.020,0.0135]),0.014)
    d=melt(d,ball(p,[0,0.066,-0.100],[0.021,0.017,0.0155]),0.014); d=melt(d,bone(p,[-0.040,0.066,0.021],[0.040,0.066,0.021],0.0115,0.0115),0.012)
    for s in (-1,1): d=carve(d,ball(p,[s*0.030,0.090,0.003],[0.0185,0.0165,0.0100]),0.008)
    d=melt(d,bone(p,[0,0.078,0.012],[0,0.100,-0.031],0.0060,0.0090),0.007); d=melt(d,bone(p,[-0.011,0.086,-0.035],[0.011,0.086,-0.035],0.0062,0.0062),0.005)
    d=melt(d,ball(p,[0,0.0800,-0.0600],[0.0205,0.0085,0.0044]),0.004); return melt(d,ball(p,[0,0.0790,-0.0695],[0.0160,0.0085,0.0050]),0.004)
def neck(q): return np.minimum(bone(q,[0,0.018,1.52],HC+V([0,0.030,-0.06]),0.060,0.052),1.0)
lo,hi=HC-0.15,HC+0.15; M.add('face',lo,hi,lambda q:head(loc(q)),'skin',0.0034,2); M.add('neck',[-0.09,-0.09,1.50],[0.09,0.11,1.72],neck,'skin',0.0050)
M.add('ears',lo,hi,lambda q:np.minimum(*(carve(ball(loc(q),[s*0.075,-0.006,-0.004],[0.0105,0.019,0.029]),ball(loc(q),[s*0.086,0.000,-0.002],[0.010,0.012,0.019]),0.003) for s in (-1,1))),'skin',0.0034)
# hair: swept back in blades, some of it falls over the brow
def hlock(path,wide,deep=(0.010,0.024,0.018,0.0015),lean=0.0,mat='hair'):
    s_,f_=lock([glob(p) for p in path],wide,deep,glob([0,-0.01,0.03]),turns=20,lean=lean); M.raw('hair%d'%len(M.parts),s_,f_,mat)
M.add('scalp',lo,hi,lambda q:(lambda p:np.maximum(ball(p,[0,-0.016,0.050],[0.080,0.098,0.086]),np.maximum(-0.050-p[...,2]+0.0*p[...,0],np.where(p[...,1]>0.02,0.066-p[...,2]+0.25*np.abs(p[...,0]),-1))))(loc(q)),'hair',0.0046)
r2=np.random.default_rng(4); jj=lambda v,a:v+r2.uniform(-a,a)
sph=lambda a,u,k=0.0:V([math.sin(a)*math.cos(u)*(0.080+k),-0.016+math.cos(a)*math.cos(u)*(0.098+k),0.050+math.sin(u)*(0.086+k)])
for row,(u,many,lon,rise) in enumerate(((0.50,10,0.125,-0.05),(0.92,9,0.130,0.10),(1.25,7,0.125,0.16),(0.12,9,0.110,-0.35),(-0.32,8,0.100,-0.75))):
    for i in range(many):
        a=(i+0.5*(row%2))/(many-1)*2*2.35-2.35; a=a if row<3 else (math.pi+(i/(many-1)-0.5)*3.5); b=sph(a,u,0.004); out_=unit(b-V([0,-0.016,0.03])); go=unit(out_*0.42+V([0.95,-0.55,rise+0.12])); L_=jj(lon,0.03)*(0.62+0.75*max(0.0,math.sin(a)*0.7+0.45))
        hlock([b-out_*0.010-go*0.020,b+out_*0.012,b+out_*0.018+go*L_*0.5,b+out_*0.010+go*L_*1.05+V([0,0,0.018])],[0.024,0.044,0.036,0.0012],lean=jj(0,0.2))
for a0,x1,z1,w in ((-0.60,-0.058,0.022,0.018),(-0.35,-0.030,0.012,0.022),(-0.10,0.004,0.022,0.018),(0.15,0.034,0.000,0.022),(0.45,0.064,-0.030,0.022)):
    b=sph(a0*0.8,0.98,0.006); m_=sph(a0,0.62,0.022); hlock([b,m_,V([x1*0.95,0.094-abs(x1)*0.35,(m_[2]+z1)/2+0.004]),V([x1,0.092-abs(x1)*0.45,z1])],[0.014,w*1.2,w,0.0012],(0.006,0.013,0.010,0.001))
for s in (-1,1): hlock([sph(s*1.25,0.7,0.004),sph(s*1.30,0.1,0.010),V([s*0.080,0.018,-0.030]),V([s*0.074,0.026,-0.062])],[0.018,0.026,0.020,0.0012],(0.006,0.012,0.010,0.001))
P_={'eyeL':glob([-0.030,0.080,0.004]),'eyeR':glob([0.030,0.080,0.004]),'mouth':glob([0,0.088,-0.065]),'nose':glob([0,0.106,-0.034]),'fistR':J['fiR'],'fistL':J['fiL']}
np.save('/tmp/claude-0/s/105609512597/scratchpad/arcade/pts.npy',P_,allow_pickle=True)
import pickle; pickle.dump(M.parts,open('/tmp/claude-0/s/105609512597/scratchpad/arcade/w.pkl','wb')); print('clay',round(time.time()-t0,1),len(M.parts),sum(len(p[2]) for p in M.parts))

B=Model(); B.add('b',[-0.50,-0.32,0.0],[0.50,0.24,1.70],lambda q:(lambda d:melt(melt(melt(melt(d,arm(q,'R'),0.04),arm(q,'L'),0.04),melt(leg(q,'R'),leg(q,'L'),0.03),0.05),neck(q),0.03))(torso(q)),'clay',0.0070)
for s in 'RL':
    a_,t_=J['an'+s],J['to'+s]; B.add('f'+s,np.minimum(a_,t_)-0.09,np.maximum(a_,t_)+0.09,lambda q:bone(q,a_+V([0,0,-0.03]),t_,0.045,0.032),'clay',0.006)
B.add('h',lo_h:=HC-0.15,HC+0.15,lambda q:head(loc(q)),'clay',0.0045); B.add('fr',J['fiR']-0.1,J['fiR']+0.1,lambda q:fist(q,J['fiR'],gR,J['fiR']-J['wrR'],1.05),'clay',0.0045); B.add('fl',J['fiL']-0.1,J['fiL']+0.1,lambda q:fist(q,J['fiL'],gL,J['fiL']-J['wrL'],1.05),'clay',0.0045)
pickle.dump(B.parts,open('/tmp/claude-0/s/105609512597/scratchpad/arcade/body.pkl','wb'))
