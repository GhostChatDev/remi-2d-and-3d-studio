import json,subprocess,os,sys
from concurrent.futures import ThreadPoolExecutor as P
UA="Mozilla/5.0 (compatible; asset-fetch)"
def curl(u,o=None):
    if o:
        os.makedirs(os.path.dirname(o) or '.',exist_ok=True)
        if os.path.exists(o) and os.path.getsize(o)>0: return 1
        return subprocess.run(['curl','-sf','-m','90','-A',UA,u,'-o',o]).returncode==0
    return subprocess.run(['curl','-sf','-m','40','-A',UA,u],capture_output=True).stdout
def tex(n):
    d=json.loads(curl('https://api.polyhaven.com/files/'+n)); ok=[]
    for k,s in (('Diffuse','d'),('nor_gl','n'),('arm','r')):
        if k in d: ok.append(curl(d[k]['1k']['jpg']['url'],f't/{n}_{s}.jpg'))
    return n,ok
def model(n):
    d=json.loads(curl('https://api.polyhaven.com/files/'+n))['gltf']['1k']['gltf']; ok=[curl(d['url'],f'm/{n}/{n}.gltf')]
    ok+=[curl(v['url'],f'm/{n}/{k}') for k,v in d['include'].items()]; return n,all(ok)
def hdr(n): d=json.loads(curl('https://api.polyhaven.com/files/'+n)); return n,curl(d['hdri']['2k']['hdr']['url'],f'h/{n}.hdr')
T="asphalt_02 concrete_pavement_02 brick_wall_006 brick_wall_09 brick_wall_10 concrete_wall_008 painted_plaster_wall painted_metal_shutter denim_fabric brown_leather bark_brown_02".split()
M="modular_urban_apartments_facade modular_fire_escape fire_hydrant exterior_aircon_unit metal_trash_can covered_car modular_street_seating street_lamp_01 street_lamp_02 water_manhole_cover utility_box_01 utility_box_02 trashbag modular_electricity_poles rollershutter_door rollershutter_window_01 cardboard_box_01 power_box_01 outdoor_table_chair_set_01 planter_box_01 security_light concrete_road_barrier_02 modular_metal_gutter".split()
H="kloofendal_48d_partly_cloudy_puresky".split()
def safe(f):
    def g(x):
        try: return f(x)
        except Exception as e: return x,repr(e)[:60]
    return g
with P(8) as p:
    for f,L in ((tex,T),(model,M),(hdr,H)):
        for r in p.map(safe(f),L):
            if not(r[1] is True or r[1]==[True]*3 or r[1]==1): print(r)
from PIL import Image
os.makedirs('ph/t',exist_ok=True)
for a in T:
    for s in 'dnr':
        if os.path.exists(f't/{a}_{s}.jpg'): Image.open(f't/{a}_{s}.jpg').convert('RGB').resize((512,512),Image.LANCZOS).save(f'ph/t/{a}_{s}.png')
for q in 'mh':
    if os.path.isdir(q) and not os.path.isdir('ph/'+q): os.rename(q,'ph/'+q)
