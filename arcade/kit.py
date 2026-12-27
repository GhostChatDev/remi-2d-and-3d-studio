import math, os, sys, tempfile, time
F='/tmp/claude-0/s/105609512597/scratchpad/wtArmory/tools/'
sys.path[:0]=[F+'pictures/figure',F+'pictures',F+'godot/blender']
import bpy, numpy as np
from mathutils import Matrix, Vector
from clay import ball, bone, box, carve, common, grid, lock, melt, skin, way
A=np.array
def unit(v): v=A(v,float); return v/np.linalg.norm(v)
def noise(q,f,seed=0):
    r=np.random.default_rng(seed); out=0
    for i in range(5):
        k=r.normal(size=3); k=k/np.linalg.norm(k)*f*(0.7+0.25*i); out=out+np.sin(q@k+r.uniform(0,6.28))/(1+0.3*i)
    return out/3
def ridges(q,at,axis,wide,deep,many,seed=0,twist=1.0):
    """gathered cloth round a joint"""
    axis=unit(axis); d=q-A(at); z=d@axis; side=unit(np.cross(axis,[0.3,1,0.2])); up=np.cross(axis,side)
    a=np.arctan2(d@up,d@side); r=np.sin(z*many*6.28/wide*0.5+twist*2.0*np.sin(a+seed)+1.1*np.sin(2*a+seed*1.7))
    return deep*np.exp(-(z/wide)**2)*np.maximum(r,-0.45)
class Model:
    def __init__(s): s.parts=[]
    def add(s,name,low,high,f,mat,step=0.0045,times=3):
        axes,q=grid(low,high,step); d=f(q)
        if not (d<0).any(): print('empty',name); return
        p,fc=skin(d,axes); s.parts.append([name,smooth(p,fc,times),fc,mat])
    def raw(s,name,p,f,mat): s.parts.append([name,A(p),f,mat])
def smooth(spots,faces,times):
    f=A(faces); e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,3]],f[:,[3,0]]]); e=np.concatenate([e,e[:,::-1]]); n=np.bincount(e[:,0],minlength=len(spots))[:,None]
    for _ in range(times): spots=spots*0.5+0.5*np.stack([np.bincount(e[:,0],spots[e[:,1],i],len(spots)) for i in range(3)],1)/np.maximum(n,1)
    return spots
def _glow(name,wire):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); e,o=t.nodes.new('ShaderNodeEmission'),t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(e.outputs[0],o.inputs['Surface']); wire(t,e); return m
def read(path):
    im=bpy.data.images.load(path,check_existing=False); w,h=im.size; o=np.empty(w*h*4,np.float32); im.pixels.foreach_get(o); bpy.data.images.remove(im); return o.reshape(h,w,4)[::-1].copy()
def shoot(model,look,at,tall,w,h,fine=4,key=(-0.55,0.75,0.62),rim=(0.9,0.35,-0.55)):
    """per ray: material, piece, normal, depth, key light with its shadows, rim light, how open it lies"""
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'; c=s.cycles; c.device='CPU'; c.use_denoising=False; c.max_bounces=0; c.use_adaptive_sampling=False; c.pixel_filter_type='BOX'; c.filter_width=0.01
    s.render.resolution_x,s.render.resolution_y=w*fine,h*fine; s.render.film_transparent=True; s.view_settings.view_transform='Raw'; i=s.render.image_settings; i.file_format,i.color_mode,i.color_depth='OPEN_EXR','RGBA','32'
    mats=sorted({p[3] for p in model.parts}); O=[]
    for n,(name,p,f,mat) in enumerate(model.parts):
        m=bpy.data.meshes.new(name); m.from_pydata(p.tolist(),[],[tuple(int(k) for k in q) for q in f]); m.polygons.foreach_set('use_smooth',[True]*len(m.polygons)); o=bpy.data.objects.new(name,m); s.collection.objects.link(o)
        if mat.startswith('steel') or name.startswith('hard'): m.set_sharp_from_angle(angle=math.radians(28))
        m.materials.append(None); O.append((o,mats.index(mat),n))
    look=Vector(look).normalized(); eye=bpy.data.objects.new('eye',bpy.data.cameras.new('eye')); s.collection.objects.link(eye); eye.data.type='ORTHO'; eye.data.ortho_scale=tall*max(w/h,1.0); eye.matrix_world=Matrix.Translation(Vector(at)+look*6)@look.to_track_quat('Z','Y').to_matrix().to_4x4(); s.camera=eye
    R=eye.matrix_world.to_3x3(); right,up=A(R@Vector((1,0,0))),A(R@Vector((0,1,0))); L=A(look)
    sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); s.collection.objects.link(sun); sun.data.energy=math.pi; sun.data.angle=0.05
    def lamp(v): d=unit(v[0]*right+v[1]*up+v[2]*L); sun.matrix_world=Vector(d).to_track_quat('Z','Y').to_matrix().to_4x4(); return d
    geo=lambda k:_glow(k,lambda t,e:t.links.new(t.nodes.new('ShaderNodeNewGeometry').outputs[k],e.inputs[0]))
    def ao(t,e): a=t.nodes.new('ShaderNodeAmbientOcclusion'); a.inputs['Distance'].default_value=0.16; a.samples=8; t.links.new(a.outputs['AO'],e.inputs[0])
    white=bpy.data.materials.new('white'); white.use_nodes=True; nt=white.node_tree; nt.nodes.clear(); d,o=nt.nodes.new('ShaderNodeBsdfDiffuse'),nt.nodes.new('ShaderNodeOutputMaterial'); d.inputs[0].default_value=(1,1,1,1); nt.links.new(d.outputs[0],o.inputs['Surface'])
    out={}
    with tempfile.TemporaryDirectory() as desk:
        def take(what,choose,samples=1):
            for o,m,n in O: o.data.materials[0]=choose(m,n)
            c.samples=samples; s.render.filepath=os.path.join(desk,what+'.exr'); bpy.ops.render.render(write_still=True); out[what]=read(s.render.filepath)
        ids={}
        def idm(m,n):
            ids[n]=_glow('id%d'%n,lambda t,e:setattr(e.inputs[0],'default_value',((m+1)/64,(n+1)/256,0,1))); return ids[n]
        take('id',idm); g=geo('Normal'); take('normal',lambda m,n:g); g2=geo('Position'); take('place',lambda m,n:g2)
        lamp(key); take('key',lambda m,n:white,2); lamp(rim); take('rim',lambda m,n:white,1); a=_glow('ao',ao); take('ao',lambda m,n:a,4)
    seen=out['id'][...,3]>0.5
    return dict(seen=seen,mat=np.where(seen,np.rint(out['id'][...,0]*64).astype(int)-1,-1),piece=np.where(seen,np.rint(out['id'][...,1]*256).astype(int)-1,-1),n=out['normal'][...,:3],far=np.where(seen,-(out['place'][...,:3]@L),1e3),key=out['key'][...,0],rim=out['rim'][...,0],ao=out['ao'][...,0],names=mats,right=right,up=up,look=L,at=A(at),tall=tall,w=w,h=h,fine=fine)
def project(g,p): d=A(p)-g['at']; k=g['h']/g['tall']; return g['w']/2+(d@g['right'])*k, g['h']/2-(d@g['up'])*k
def hexs(c): return A([int(c[i:i+2],16) for i in (1,3,5)],float)
def pixels(g,ramps,line='#0b0a10',gain=None):
    f=g['fine']; h,w=g['h'],g['w']; blocks=lambda a:a.reshape(h,f,w,f).swapaxes(1,2).reshape(h,w,-1)
    piece,mat,far=blocks(g['piece']),blocks(g['mat']),blocks(g['far']); full=(piece>=0).sum(-1)*2>=f*f
    who=np.full((h,w),-1); 
    for y,x in zip(*np.nonzero(full)):
        v=piece[y,x]; v=v[v>=0]; who[y,x]=np.bincount(v).argmax()
    mine=(piece==who[...,None])&full[...,None]; cnt=np.maximum(mine.sum(-1),1); mean=lambda a:np.where(mine,blocks(a),0).sum(-1)/cnt
    m=np.where(full,np.where(mine,mat,-1).max(-1),-1); key,rim,ao=mean(g['key']),mean(g['rim']),mean(g['ao']); depth=np.where(full,mean(np.where(g['seen'],g['far'],0)),1e3)
    ny=mean((g['n']@g['up'])); nx=mean(g['n']@g['right']); nz=mean(g['n']@g['look'])
    val=np.clip(0.16+0.78*np.clip(key,0,1)**0.85,0,1)*np.clip(0.30+0.85*ao,0,1.05)+0.05*ny
    out=np.zeros((h,w,4),np.uint8); T=np.zeros((h,w),int); N={}
    for i,name in enumerate(g['names']):
        r=ramps[name]; n=len(r); on=m==i; v=val.copy(); 
        if name.startswith('steel'): v=np.clip(0.12+0.55*key**0.7+0.55*np.clip(np.sin(ny*5.2+nx*3.0+0.6),0,1)**2.0+0.25*ny,0,1)*np.clip(0.4+0.7*ao,0,1)
        if name.startswith('leather'): v=v+0.35*(np.clip(key,0,1)**6)
        v=v+(gain or {}).get(name,0); t=np.clip((v*n).astype(int),0,n-1); t=np.where((rim>0.45)&(key<0.35)&(nz<0.62),np.maximum(t,n-3),t); T=np.where(on,t,T); N[i]=n
    # no lonely pixels
    for _ in range(2):
        for y in range(1,h-1):
            for x in range(1,w-1):
                if not full[y,x]: continue
                same=[T[y+a,x+b] for a,b in ((0,1),(0,-1),(1,0),(-1,0)) if who[y+a,x+b]==who[y,x]]
                if len(same)>=3 and all(q!=T[y,x] for q in same): T[y,x]=np.bincount(same).argmax()
    for i,name in enumerate(g['names']):
        r=A([hexs(c) for c in ramps[name]]); on=m==i; out[on,:3]=r[T[on]]; out[on,3]=255
    L=hexs(line); k=g['tall']/h; edge=np.zeros((h,w),bool)
    for a,b in ((0,1),(0,-1),(1,0),(-1,0)):
        o=np.roll(np.roll(who,-a,0),-b,1); df=np.roll(np.roll(depth,-a,0),-b,1); lean=k*1.7/np.maximum(nz,0.25)
        edge|=full&(o>=0)&(o!=who)&(depth-df>0.012+lean)|full&(o==who)&(depth-df>0.030+2.2*lean)
    out[edge,:3]=L*0.75+out[edge,:3]*0.12
    ring=np.zeros_like(full); ring[1:]|=full[:-1]; ring[:-1]|=full[1:]; ring[:,1:]|=full[:,:-1]; ring[:,:-1]|=full[:,1:]; ring&=~full; out[ring]=(*L,255)
    return out
def stamp(im,rows,at,colours):
    x0,y0=int(round(at[0])),int(round(at[1]))
    for y,r in enumerate(rows):
        for x,ch in enumerate(r):
            if ch in colours and 0<=y0+y<im.shape[0] and 0<=x0+x<im.shape[1]: im[y0+y,x0+x]=(*hexs(colours[ch]).astype(int),255)
