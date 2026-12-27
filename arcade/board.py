from kit import *
import pickle, desk
from ramps import R,face,GAIN
S='/tmp/claude-0/s/105609512597/scratchpad/arcade/'; M=Model(); M.parts=pickle.load(open(S+'w.pkl','rb')); B=Model(); B.parts=pickle.load(open(S+'body.pkl','rb')); P=np.load(S+'pts.npy',allow_pickle=True).item()
H=226; look=(-0.34,-0.94,0.05); at=(0.06,0,1.005); view=lambda m,l,h=H,f=4,w=None:shoot(m,l,at,2.13,w or int(h*0.92),h,f)
save=lambda n,a:desk.write_png(S+n+'.png',a/255.0)
def clay(g,line):
    v=np.clip(0.30+0.62*np.clip(g['key'],0,1),0,1)*np.clip(0.35+0.75*g['ao'],0,1)+0.18*g['rim']*(g['key']<0.2); c=np.stack([v*232,v*226,v*216],-1); a=g['seen'].astype(float)
    if line:
        e=np.zeros_like(g['seen']); 
        for d,b in ((0,1),(1,0)): o=np.roll(np.roll(g['piece'],-d,0),-b,1); z=np.roll(np.roll(g['far'],-d,0),-b,1); e|=(o!=g['piece'])|(np.abs(z-g['far'])>0.03)
        c[e]=[40,34,40]; a=np.maximum(a,e)
    f=2; h,w=a.shape[0]//f*f,a.shape[1]//f*f; q=lambda x:x[:h,:w].reshape(h//f,f,w//f,f,-1).mean((1,3)); A_=q(a[...,None]); return np.concatenate([q(c*a[...,None])/np.maximum(A_,1e-6),A_*255],-1)
g=view(M,look)
for k in R: im=pixels(g,R[k],gain=GAIN); face(im,g,P); save('s_'+k,im.astype(float))
g=view(M,look,380,4); save('s_clay',clay(g,False)); g=view(B,look,380,4); save('s_body',clay(g,False))
for n,l in (('side',(-0.96,-0.28,0.05)),('back',(0.34,0.94,0.05))): save('s_'+n,pixels(view(M,l,H,4,int(H*1.05)),R['night'],gain=GAIN).astype(float))
print('boards')
