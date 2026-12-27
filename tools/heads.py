import pickle,sys,glob
from PIL import Image
S='/tmp/claude-0/s/105609512597/scratchpad/'; C=[]
for w in sys.argv[1].split(','):
    D={}
    for f in glob.glob(S+'bk/%s_*.pkl'%w): D.update(pickle.load(open(f,'rb')))
    k=[q for q in sorted(D) if q[0] in ('idle','run','walk_f','sword_1','jump','dash','hook','on_guard')][::max(1,int(sys.argv[2]))][:6]
    for q in k: x,y=D[q]['head']; C.append(Image.fromarray(D[q]['im']).crop((int(x)-17,int(y)-20,int(x)+19,int(y)+14)).resize((396,374),0))
o=Image.new('RGB',(396*4+30,(len(C)+3)//4*384),(150,158,146))
for i,a in enumerate(C): o.paste(a,(i%4*406,i//4*384),a)
o.save(S+'bk/heads.png'); print(o.size)
