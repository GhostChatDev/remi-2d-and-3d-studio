from kit import *
import pickle, desk
from ramps import R,face,GAIN
S='/tmp/claude-0/s/105609512597/scratchpad/arcade/'; g=pickle.load(open(S+'g.pkl','rb')); im=pixels(g,R[sys.argv[1] if len(sys.argv)>1 else 'night'],gain=GAIN); P=np.load(S+'pts.npy',allow_pickle=True).item(); face(im,g,P)
desk.write_png(S+'px.png',im/255.0); b=np.repeat(np.repeat(im,5,0),5,1).astype(float); bg=A([240,238,230.]); a=b[...,3:]/255; desk.write_png(S+'big.png',np.concatenate([(b[...,:3]*a+bg*(1-a))/255,np.ones_like(a)],-1)); x,y=[int(v) for v in project(g,P['nose'])]; c=im[max(y-22,0):y+20,x-22:x+22]; b=np.repeat(np.repeat(c,20,0),20,1).astype(float); a=b[...,3:]/255; desk.write_png(S+'f.png',np.concatenate([(b[...,:3]*a+bg*(1-a))/255,np.ones_like(a)],-1))
