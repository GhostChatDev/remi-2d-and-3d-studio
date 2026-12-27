from kit import *
import pickle, desk
S='/tmp/claude-0/s/105609512597/scratchpad/arcade/'; M=Model(); M.parts=pickle.load(open(S+'w.pkl','rb')); H=int(sys.argv[1]) if len(sys.argv)>1 else 216
g=shoot(M,(-0.34,-0.94,0.05),(0.06,0,0.965),2.04,int(H*0.92),H,4); pickle.dump(g,open(S+'g.pkl','wb')); print('shot')
