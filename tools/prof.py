import sys,time; sys.path.insert(0,'.'); sys.argv=['x']
import bake; from bake import *
m,colours,face,inks=opened('wanderer'); W,H,UP=320,300,215; said=json.load(open('/tmp/claude-0/s/105609512597/scratchpad/hb/sa_hero.json'))
st=Stage([p[:4] for p in m.parts],LOOK,(0,0,(UP-H/2)/K),H/K,W,H,3,threads=int(__import__('os').environ.get('TH','1')))
if __import__('os').environ.get('PD'): st.s.render.use_persistent_data=True
s=said['clips']['run']['loop'][3]
o=bpy.ops.render.render
for r in range(2):
    a=time.time(); pts=[q[1] for q in m.at(s)]; b=time.time(); st.stand(pts); c=time.time(); 
    L=[]; real=globals()
    import draw
    rd=draw.read
    def tr(p): L.append(round(time.time()-c,2)); return rd(p)
    draw.read=tr; g=st.take(True); draw.read=rd; d=time.time(); im=pixels(g,BASE,gain=GAIN); e=time.time()
    print('bend',round(b-a,2),'stand',round(c-b,2),'renders at',L,'paint',round(e-d,2))
