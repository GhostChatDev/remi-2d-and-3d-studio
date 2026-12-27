# every weapon in 48 directions, tight, in one sheet: art of the starter later
import json,sys; sys.path.insert(0,'/tmp/claude-0/s/105609512597/scratchpad/arms')
from paint import paint,D
from concurrent.futures import ProcessPoolExecutor
N=48
def one(a): n,k=a; p=paint(n,k*360/N,190,0.25); b=p.getbbox(); return n,k,b,p.crop(b)
if __name__=='__main__':
    from PIL import Image
    jobs=[(n,k) for n in D['arms'] for k in range(N)]
    with ProcessPoolExecutor(2) as e: got=list(e.map(one,jobs,chunksize=4))
    got.sort(key=lambda g:-g[3].height); W=1024; x=y=h=0; places={}; im=Image.new('RGBA',(W,4096))
    for n,k,b,p in got:
        if x+p.width+1>W: x=0; y+=h+1; h=0
        im.paste(p,(x,y)); places.setdefault(n,[None]*N)[k]=[x,y,p.width,p.height,95-b[0],95-b[1]]; x+=p.width+1; h=max(h,p.height)
    im=im.crop((0,0,W,y+h)); im.save('/tmp/claude-0/s/105609512597/scratchpad/arms/arms_sheet.png',optimize=True); json.dump({'ways':N,'at':places},open('/tmp/claude-0/s/105609512597/scratchpad/arms/arms_sheet.json','w'),separators=(',',':'))
    import os; print('sheet',im.size,os.path.getsize('/tmp/claude-0/s/105609512597/scratchpad/arms/arms_sheet.png'))
