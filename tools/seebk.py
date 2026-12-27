import pickle,sys,glob
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'; w=sys.argv[1]; D={}
for f in glob.glob(S+'bk/%s_*.pkl'%w): D.update(pickle.load(open(f,'rb')))
k=sorted(D)[:int(sys.argv[2]) if len(sys.argv)>2 else 12]; o=Image.new('RGB',(6*300,((len(k)+5)//6)*240),(120,132,120)); print(k)
for i,q in enumerate(k): a=Image.fromarray(D[q]['im']); o.paste(a,(i%6*300,i//6*240),a)
o.save(S+'bk/see.png')
