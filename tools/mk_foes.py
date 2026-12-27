import json,copy
S='/tmp/claude-0/s/105609512597/scratchpad/'
exec(open(S+'mk.py').read())
old={k:json.load(open(S+'foes/%s.json'%k)) for k in ['sa_foe','ca_foe','ca_flyer','rs_foe','rs_flyer','rs_boiler','rs_stove']}
R5=lambda s: ramp(s)
def tr(g,sx=1,sy=1,dx=0,dy=0,rnd=1,ramps={}):
    g=copy.deepcopy(g)
    def pt(p): return [round(p[0]*sx+dx,1),round(p[1]*sy+dy,1)]+list(p[2:])
    def sh(s):
        if isinstance(s,dict):
            c=s['circle']; return {'circle':[round(c[0]*sx+dx,1),round(c[1]*sy+dy,1),round(c[2]*(sx+sy)/2,1)]+list(c[3:])}
        return [pt(p) for p in s]
    for p in g['parts']:
        if 'shape' in p: p['shape']=sh(p['shape'])
        if 'shapes' in p: p['shapes']=[sh(s) for s in p['shapes']]
        if 'holes' in p: p['holes']=[sh(s) for s in p['holes']]
        if 'folds' in p: p['folds']=[[[pt(q) for q in f[0]]]+f[1:] if isinstance(f[0],list) else f for f in p['folds']]
        if 'round' in p: p['round']=round(p['round']*rnd,1)
        if p.get('ramp') in ramps: p['ramp']=ramps[p['ramp']]
    return g
def bob():
    back=[P('hair',[[3,-9.6],[-6,-10],[-10.4,-5],[-11.2,1.4],[-9.8,6.6],[-4.0,7.6],[0,6.0],[1,2]],3.8,lift=-.3)]
    h=[P('hair',[[4.8,-9.8],[9.0,-7.0],[10.4,-2.0],[10.2,3.0],[8.6,5.4],[7.8,1.6],[7.2,-2.0],[5.0,-5.4]],2.4,lift=.08),
       P('hair',[[-1.6,-11.0],[-7.4,-9.8],[-10.8,-5.0],[-11.0,1.0],[-10.0,5.6],[-7.4,6.8],[-4.6,6.2],[-3.4,2.0],[-3.0,-5]],3.4,folds=[[[[-6.0,-8.0],[-7.6,4.0]],.4,-.5]]),
       P('hair',[[1.0,-11.2],[6.2,-9.4],[8.4,-4.6],[7.6,-1.6],[4.6,-2.2],[2.6,-2.4],[2.2,-5]],2.8,lift=.08),
       P('hair',[[3.2,-11.0],[0.6,-11.8],[-3.8,-11.4],[-6.2,-8.0],[-4.6,-3.6],[-3.2,-0.8],[-1.0,-2.0],[0.2,-1.6],[2.8,-2.4],[3.2,-5.0],[2.6,-8.0]],3.2,lift=.04),
       shine([[-6.6,-6.6],[-3.8,-8.0],[-0.4,-7.4],[3.0,-8.0],[6.4,-6.4],[3.2,-6.6],[-0.2,-5.8],[-3.8,-6.6]])]
    return back,h,{},[]
def twin():
    b,h,_,_=bob()
    b=[P('hair',[[2,-9],[-6,-9.6],[-9.4,-4],[-9.0,2.4],[-6.0,5.0],[0,4]],3.4,lift=-.3)]
    h[1]=P('hair',[[-1.6,-11.0],[-7.4,-9.8],[-10.0,-5.0],[-8.6,0.6],[-5.6,3.4],[-3.6,1.0],[-3.0,-5]],3.4)
    cl={'mane':{'on':'head','at':[-8.4,-5.0],'long':20.0,'pieces':3,'weight':1.2,'out':[-.9,.7],'stiff':.2}}
    g=[('mane',{'on':'mane','parts':[dict(ramp='hair',ribbon=[1.6,3.8,3.4,.6],round=3.0,lift=.05,folds=[[.3,-.4]])]})]
    return b,h,cl,g
HAIR.update(bob=bob,twin=twin)
FOE={}
def person(name,**k):
    kw=dict(own=False); kw.update(k); make(name,**kw); return copy.deepcopy(ALLB[name])
def angry(b):
    e=b['groups']['eyes']['parts']
    if len(e[0]['stamp'][0])>4: return
    e[0]['stamp']=['LL..','.LLL','.wDD','.wIh','.iiI']; e[0]['at'][1]=round(e[0]['at'][1]-1,2)
    e[1]['stamp']=['.LL','LL.','wD.','wI.','.i.']; e[1]['at'][1]=round(e[1]['at'][1]-1,2)
def done(name,b,order,drop_cloth=()):
    angry(b)
    for c in drop_cloth: b['cloth'].pop(c,None); b['groups'].pop(c,None)
    b['order']=order
    keep={o for o in order}|{o[:-2] for o in order if o[-2:] in('_n','_f')}
    b['groups']={k:v for k,v in b['groups'].items() if k in keep}
    used={p.get('ramp') for g in b['groups'].values() for p in g['parts'] if 'ramp' in p}
    b['ramps']={k:v for k,v in b['ramps'].items() if k in used}
    b['apart']=0
    FOE[name]=b
GREY='14142a 2c3450 4e627c 8aa6b2 e0f2ea'
STR='7a3a1c c07a2c f0b848 ffe28a fff6cc'
base=lambda **k: {**dict(coat='231a3a 4a3a5e 7f6a80 b8a49c e6d8bc',lining=GREY,trim=GREY,sash=GREY,hair=GREY,skin=SKIN['fair'],shirt=GREY,legs=GREY,boot=GREY,gold=STR,steel=GREY),**k}
LIMB_N=['thigh_n','foot_n','shin_n']; LIMB_F=['thigh_f','foot_f','shin_f']

# 1. the brawler in a barrel
r=base(coat='3a1430 6e2440 a83c44 dc6c50 ffb484',sash='4a0c30 9a1c3c e0383c ff7a56 ffc09a',hair='22101c 4c1c28 843430 c05c3c f4a468',legs='1c1834 38345c 5c5a80 9090ac ccccd8',boot='2a1230 5a2a44 93504e c98a66 f0cfa0',trim=GREY,skin=SKIN['warm'])
b=person('f1',ramps=r,hair='spiky',eye=('#6a2c08','#e08a1c','#ffd84c'),scarf=False,line='#1c0e24',bones={'thigh':13.0,'shin':12.5,'upper':11.5,'lower':11.5,'neck':[0.8,-20.0],'shoulder_n':[-5.0,-16.4],'shoulder_f':[7.0,-16.4],'hip_n':[-3.0,0.0],'hip_f':[3.4,-0.4],'head':9.0,'head_size':1.08,'reach':36.0,'grip':8.0},wide=1.25)
o=old['sa_foe']['groups']; b['ramps'].update({k:old['sa_foe']['ramps'][k] for k in ['wood','iron','paint','sack']})
for k in ['barrel','hoops','ring']: b['groups'][k]=tr(o[k],.82,.72,0.4,2.0,.9)
b['groups']['straps']={'on':'trunk','parts':[P('sack',[[-6.6,-21.0],[-3.4,-21.6],[-4.4,-13.0],[-7.8,-13.0]],1.6),P('sack',[[6.4,-21.4],[9.0,-20.6],[10.0,-13.0],[7.0,-13.0]],1.6)]}
b['groups']['upper']['parts']=[dict(ramp='skin',limb=[4.0,3.6,.8],round=3.2),P('coat',[[-3.4,-4.2],[3.2,-4.4],[4.6,0],[3.2,4.4],[-3.4,4.2]],2.8)]
b['groups']['lower']['parts']=[dict(ramp='skin',limb=[3.4,3.4,.6],round=3.0),P('iron',[[4.6,-4.0],[10.6,-3.9],[10.6,3.9],[4.6,4.0]],2.4)]
b['groups']['weapon']=o['weapon']
b['groups']['helm']={'on':'head','parts':[P('iron',[[-9.4,-5.0],[-7.2,-14.6],[6.6,-14.8],[9.6,-5.8]],5.0,fly=[-14,-20,-160],folds=[[[[-2.6,-14],[-3.6,-5]],.5,-.4]]),P('iron',[[-11.6,-6.0],[-0.6,-3.8],[11.4,-6.8],[12.0,-4.2],[0,-1.2],[-12.0,-3.2]],1.8,fly=[-14,-20,-160],lift=.12)]}
b['groups']['collar']['parts'][0]['ramp']='sash'
done('sa_foe',b,['hair_b','upper_f','lower_f','hand_f']+LIMB_F+LIMB_N+['trunk','barrel','hoops','ring','straps','collar','head','eyes','helm','weapon','upper_n','lower_n','hand_n'],['tails','under'])

# 2. the clock maid
oc=old['ca_foe']; CR=oc['ramps']
r=base(coat=' '.join(x[1:] for x in CR['case']),trim='5a4a6a a89a9c e6d8b8 fbf2d2 ffffff',shirt='5a4a6a a89a9c e6d8b8 fbf2d2 ffffff',sash='4a0c30 a01c3c f04a3c ff9a5a fff0c0',hair='1e0c20 44203a 74384c b06a64 f0b89c',legs='170c24 2e1a3c 4c2f54 74506e a88294',boot='170c24 2e1a3c 5e2140 9a3c46 d07052')
b=person('f2',ramps=r,hair='bob',eye=('#6a0c24','#d8303c','#ff9a5a'),soft=True,scarf=False,line='#1c0a20',bones={'thigh':15.5,'shin':15.0,'upper':11.5,'lower':11.5,'neck':[0.4,-16.5],'head':9.2,'head_size':1.1,'reach':36.0,'grip':8.0})
b['ramps'].update(brass=CR['brass'],dial=CR['dial'],glow=CR['glow'])
b['groups']['dress']={'on':'trunk','parts':[
  P('coat',[[-4.2,-15.4],[4.2,-15.6],[5.2,-11],[4.0,-5],[6.6,0],[10.4,8],[13.0,16.0,-.3,0],[6.0,17.6,-.4,0],[-2.0,17.6,-.5,0],[-11.4,15.6,-.6,0],[-8.4,7],[-5.4,0],[-3.8,-5],[-5.0,-10]],5.6,folds=[[[[-3.0,0],[-6.4,16]],.7,-.5],[[[7.0,1],[9.4,16]],.6,-.4]]),
  P('shirt',[[-1.0,-14.6],[4.0,-14.8],[4.4,-6],[3.4,-3.4],[0.0,-3.2],[-0.8,-8]],2.4),
  P('shirt',[[-0.6,-3.6],[4.8,-3.8],[7.4,4],[9.0,12.6,-.3,0],[3.6,13.8,-.4,0],[-1.6,13.0,-.5,0],[-1.4,4]],3.0,lift=.04,folds=[[[[3.0,-1],[4.0,12]],.5,-.35]]),
  P('brass',[[-4.4,-5.4],[4.4,-5.8],[4.8,-3.0],[-4.6,-2.6]],1.4),
  P('brass',[[3.4,-3.0],[4.8,-3.0],[5.4,4.6],[4.0,4.6]],1.0,fly=[6,10,80]),dict(ramp='brass',round=2.6,lift=.2,shapes=[{'circle':[4.8,6.0,3.0]}],fly=[6,10,80])]}
b['groups']['upper']['parts']=[dict(ramp='coat',limb=[4.0,2.6,.6],round=2.8)]
b['groups']['lower']['parts']=[dict(ramp='shirt',limb=[2.4,2.8,0],round=2.4),P('brass',[[8.4,-3.3],[10.4,-3.2],[10.4,3.2],[8.4,3.3]],1.4)]
b['groups']['weapon']=oc['groups']['weapon']
b['groups']['shin']['parts']=b['groups']['shin']['parts'][:2]
b['groups']['collar']={'on':'trunk','parts':[P('shirt',[[-4.4,-16.6],[0.6,-14.6],[5.2,-16.8],[5.6,-14.4],[0.8,-12.2],[-4.8,-14.0]],1.8,lift=.1),P('sash',[[-0.8,-14.6],[1.0,-13.6],[3.2,-14.8],[3.0,-11.6],[1.0,-12.4],[-1.0,-11.6]],1.2)]}
b['groups']['helm']={'on':'head','parts':[P('shirt',[[-7.8,-8.6],[-6.4,-13.4],[-3.4,-12.6],[-0.8,-14.8],[2.0,-13.4],[5.0,-14.2],[7.2,-9.6],[4.4,-10.6],[0.2,-11.4],[-4.4,-10.2]],1.8,lift=.08),
  dict(ramp='brass',round=2.4,shapes=[{'circle':[-6.8,-9.6,5.4]}],fly=[-14,-20,-160]),dict(ramp='dial',round=1.6,lift=.2,shapes=[{'circle':[-6.8,-9.6,3.9]}],fly=[-14,-20,-160]),dict(stamp=['d..','d..','dd.'],at=[-7.0,-11.8],colours={'d':'#4a1430'})]}
done('ca_foe',b,['hair_b','upper_f','lower_f','hand_f']+LIMB_F+LIMB_N+['trunk','dress','collar','head','eyes','helm','weapon','upper_n','lower_n','hand_n'],['tails','under'])

# 3. the bat girl
of=old['ca_flyer']
r=base(coat='1c0c34 48226a 8440a0 c274cc f6c4ee',hair='140a2c 30185a 5a3494 9a66cc e4b8f4',legs='140a2c 2a1848 48306c 74589a b49cd0',boot='1c0c34 48226a 8440a0 c274cc f6c4ee',shirt='1c0c34 48226a 6a3488 a05cb4 e4a8e0',skin=SKIN['fair'],sash='7a2c1c e06a24 ffc23c fff4a0 ffffff')
b=person('f3',ramps=r,hair='bob',eye=('#7a3408','#f0981c','#ffe45c'),soft=True,scarf=False,line='#140824',bones={'thigh':7.0,'shin':6.5,'upper':13.0,'lower':15.0,'neck':[0.4,-10.0],'shoulder_n':[-2.4,-8.6],'shoulder_f':[2.6,-8.6],'hip_n':[-1.6,0.0],'hip_f':[1.8,-.3],'head':7.6,'head_size':0.94,'reach':8.0})
b['ramps']['cloth']=of['ramps']['cloth']; b['ramps']['wood']=of['ramps']['wood']
b['groups']['wing_u']={'on':'upper','parts':of['groups']['upper']['parts']}; b['groups']['wing_l']={'on':'lower','parts':of['groups']['lower']['parts']}
b['groups']['thigh']['parts']=[dict(ramp='legs',limb=[2.8,2.2,.3],round=2.2)]
b['groups']['shin']['parts']=[dict(ramp='legs',limb=[2.2,2.0,0],round=2.0)]
b['groups']['foot']['parts']=[P('boot',[[-2.0,-2.4],[1.4,-2.4],[4.6,0.0],[4.8,2.2],[-2.2,2.2]],1.8,lift=.1)]
b['groups']['dress']={'on':'trunk','parts':[P('coat',[[-2.8,-9.8],[3.4,-10.0],[3.8,-6],[4.6,-1],[8.0,5.0],[4.4,3.6],[2.2,6.4],[-0.6,3.8],[-3.6,6.0],[-6.4,4.4],[-4.0,-1],[-3.2,-6]],3.4,folds=[[[[-1.4,-3],[-2.6,4]],.5,-.45]]),P('sash',[[-1.2,-10.6],[1.2,-9.0],[3.8,-10.6],[3.4,-7.4],[1.2,-8.2],[-1.0,-7.2]],1.2)]}
b['groups']['helm']={'on':'head','parts':[P('cloth',[[-8.6,-7.4],[-11.4,-17.4],[-2.8,-11.0]],2.2,lift=.05),P('cloth',[[2.0,-11.2],[8.4,-17.0],[8.4,-7.6]],2.2,lift=.12)]}
b['far']=.5
done('ca_flyer',b,['wing_u_f','wing_l_f','hair_b']+LIMB_F+LIMB_N+['dress','helm','head','eyes','wing_u_n','wing_l_n'],['tails','under'])

# 4. the kettle kid
ok=old['rs_foe']; KR=ok['ramps']
r=base(hair='3a1418 7c2c20 c85a24 f69a3c ffdc88',coat=' '.join(x[1:] for x in KR['iron']),trim=' '.join(x[1:] for x in KR['copper']),sash='1a3440 2f6a70 58a89c a0dcc0 ecffe4',legs=' '.join(x[1:] for x in KR['iron']),skin=SKIN['warm'])
b=person('f4',ramps=r,hair='bob',eye=('#5a1c08','#e0641c','#ffc23c'),scarf=False,line='#140c1e',bones={'thigh':8.5,'shin':8.0,'ankle':3.5,'upper':9.0,'lower':8.5,'neck':[0.6,-23.0],'shoulder_n':[-9.0,-17.0],'shoulder_f':[11.0,-17.0],'hip_n':[-6.0,0.0],'hip_f':[6.0,-0.4],'head':8.2,'head_size':1.0,'reach':10.0})
b['ramps'].update(KR)
for k in ['belly','spout','handle','rim']: b['groups'][k]=tr(ok['groups'][k],.9,.72,0,1.0,.9)
for k in ['thigh','shin','foot']: b['groups'][k]=ok['groups'][k]
b['groups']['door']={'on':'trunk','parts':[dict(ramp='glow',flat=.3,seam=False,shape=[[2.0,-13.0],[6.4,-11.4],[10.4,-13.2],[14.0,-11.6],[13.4,-6.6],[8.4,-4.6],[3.6,-6.8]]),dict(ramp='glow',flat=.85,seam=False,shape=[[5.0,-7.4],[6.4,-10.4],[8.2,-8.6],[10.2,-11.0],[11.4,-7.6],[8.4,-6.0]])]}
b['groups']['upper']['parts']=[dict(ramp='sash',limb=[3.2,2.8,.4],round=2.6)]
b['groups']['lower']['parts']=[dict(ramp='sash',limb=[2.8,3.0,0],round=2.4)]
b['groups']['hand']['parts']=[P('iron',[[-3.0,-2.8],[2.4,-3.2],[4.4,-0.8],[3.4,2.8],[-2.8,2.8]],2.4,lift=.1)]
lid=ok['groups']['head']['parts']
b['groups']['helm']={'on':'head','parts':[P('copper',[[-11.4,-6.6],[-8.0,-12.2],[0.2,-14.2],[8.4,-12.4],[11.8,-7.4],[0.2,-4.6]],4.6,fly=[-8,-26,-170]),dict(ramp='iron',round=2.4,shapes=[{'circle':[0.2,-16.4,2.8]}],fly=[-8,-26,-170])]}
b['groups']['collar']['parts'][0]['ramp']='sash'
done('rs_foe',b,LIMB_F+['upper_f','lower_f','hand_f','handle','spout','belly','rim','door','hair_b','collar','head','eyes','helm']+LIMB_N+['upper_n','lower_n','hand_n'],['tails','under'])

# 5. the tea fairy
oe=old['rs_flyer']; ER=oe['ramps']
r=base(hair='2a1c4c 5c4690 9c80d0 d8c4f4 ffffff',legs='141030 443a78 7a6cb4 b8b0e0 f4f0ff',skin=SKIN['fair'],sash='7a2c1c e06a24 ffc23c fff4a0 ffffff')
b=person('f5',ramps=r,hair='twin',eye=('#7a4408','#e8a41c','#fff07c'),soft=True,scarf=False,line='#0e0c24',bones={'thigh':6.5,'shin':6.0,'upper':12.0,'lower':12.0,'neck':[0.4,-12.0],'shoulder_n':[-4.6,-8.0],'shoulder_f':[4.8,-8.0],'hip_n':[-2.0,0.0],'hip_f':[2.2,-.3],'head':7.6,'head_size':0.94,'reach':8.0})
b['ramps'].update(ER)
for k in ['upper','lower','hand']: b['groups'][k]=oe['groups'][k]
b['groups']['egg']=tr({'on':'trunk','parts':oe['groups']['egg']['parts'][:2]},.62,.62,0.4,1.4,.7)
b['groups']['holes']={'on':'trunk','parts':[dict(ramp='glow',flat=.4,seam=False,shapes=[{'circle':[1.4,-1.2,1.2]},{'circle':[4.8,-1.6,1.2]},{'circle':[-2.4,-1.6,1.2]},{'circle':[3.0,1.2,1.1]}])]}
b['groups']['thigh']['parts']=[dict(ramp='skin',limb=[2.4,2.0,.2],round=2.0)]
b['groups']['shin']['parts']=[dict(ramp='legs',limb=[2.0,2.0,0],round=1.8)]
b['groups']['foot']['parts']=[P('legs',[[-2.0,-2.4],[1.4,-2.4],[4.4,0.2],[4.6,2.0],[-2.2,2.0]],1.8,lift=.1)]
b['groups']['helm']={'on':'head','parts':[P('tin',[[-7.4,-8.4],[-5.0,-12.8],[0.4,-14.2],[5.8,-12.8],[8.0,-9.0],[0.4,-7.6]],3.2,fly=[-3,-7,-120]),dict(ramp='iron',round=1.6,shapes=[{'circle':[0.4,-16.4,2.6]}],holes=[{'circle':[0.4,-16.4,1.0]}],fly=[-3,-7,-120])]}
done('rs_flyer',b,['mane','upper_f','lower_f','hand_f','hair_b']+LIMB_F+LIMB_N+['egg','holes','head','eyes','helm','upper_n','lower_n','hand_n'],['tails','under'])

# 6. the stove driver
os_=old['rs_stove']; SR=os_['ramps']
r=base(hair='1a2436 34506a 5f8ca0 a4d0cc ecfff0',sash='7a1c2c c8303c f0604c ff9c74 ffd8b4',skin=SKIN['warm'],coat='3a2a4a 7a6484 b4a0ae e6dcd4 ffffff')
b=person('f6',ramps=r,hair='spiky',eye=('#7a1c08','#e8501c','#ffb43c'),scarf=False,line='#0c0a1a',bones={'thigh':8.0,'shin':7.5,'ankle':3.5,'upper':8.0,'lower':8.0,'neck':[2.0,-33.0],'shoulder_n':[-8.0,-22.0],'shoulder_f':[3.0,-22.0],'hip_n':[-11.0,0.0],'hip_f':[11.0,-0.4],'head':8.0,'head_size':1.0,'reach':10.0})
b['ramps'].update(SR)
for k in ['box','top']: b['groups'][k]=tr(os_['groups'][k],1,.8,0,1.0,.95)
b['groups']['teeth']=tr({'on':'trunk','parts':os_['groups']['teeth']['parts'][:2]},1,1.0,0,2.0)
b['groups']['bust']={'on':'trunk','parts':[P('coat',[[-6.6,-37],[5.6,-37.6],[9.4,-31],[10.6,-22],[-11.4,-22],[-9.6,-31]],4.0,folds=[[[[0.6,-36],[1.4,-24]],.6,-.4]]),]}
b['groups']['chimney']={'on':'trunk','parts':[P('iron',[[-23,-24],[-23,-42],[-16,-42],[-16,-24]],3.0,fly=[-14,-24,-150]),P('plate',[[-25.4,-40],[-23.6,-45],[-15.4,-45],[-13.6,-40]],2.6,fly=[-14,-24,-150])]}
for k in ['thigh','shin','foot']: b['groups'][k]=os_['groups'][k]
b['groups']['arms']={'on':'trunk','parts':[P('coat',[[-7.0,-33],[-2.6,-33.6],[1.0,-27.6],[8.0,-26.6],[8.0,-22.8],[-2.0,-22.8],[-7.6,-27]],3.0),P('iron',[[7.0,-27.8],[13.0,-27.4],[14.6,-24.6],[12.6,-21.8],[7.0,-22.2]],2.2)]}
b['groups']['collar']={'on':'trunk','parts':[P('sash',[[-5.0,-37.4],[1.4,-35.2],[7.0,-37.8],[8.0,-34.4],[1.6,-31.6],[-6.0,-34.0]],2.4,lift=.05)]}
b['groups']['helm']={'on':'head','parts':[P('iron',[[-9.8,-9.2],[0,-7.6],[9.8,-9.8],[10.0,-6.8],[0,-4.8],[-10.0,-6.2]],1.4),dict(ramp='iron',round=1.6,shapes=[{'circle':[1.4,-7.8,4.2]},{'circle':[7.6,-8.4,3.5]}]),dict(ramp='glow',round=2.0,lift=.1,shapes=[{'circle':[1.4,-7.8,2.9]},{'circle':[7.6,-8.4,2.3]}])]}
done('rs_stove',b,LIMB_F+['chimney','hair_b','bust','collar','head','eyes','helm','box','top','teeth','arms']+LIMB_N,['tails','under'])

# 7. the giant stoker
ob=old['rs_boiler']; BR=ob['ramps']
def flame():
    back=[P('hair',[[3,-9.6],[-5,-11],[-10,-7],[-14,-9],[-12.4,-3],[-17,-1],[-12.6,3],[-15,9],[-9.6,7.4],[-9,13],[-5,9],[0,5]],6.0,lift=-.22)]
    h=[P('hair',[[4.6,-9.8],[9.0,-8.0],[13.0,-10.4],[11.0,-4.4],[12.4,0.4],[9.6,-0.6],[8.8,3.4],[7.6,0.2],[7.0,-2.8],[4.6,-5.2]],4.0,lift=.1),
       P('hair',[[-1.8,-9.8],[-8.4,-8.6],[-10.4,-2.6],[-8.6,1.4],[-9.6,6.4],[-5.8,4.4],[-4.0,9.4],[-2.6,3.6],[-2.2,-1.0],[-1.0,-5.0]],5.0),
       P('hair',[[2.0,-10.6],[6.8,-8.2],[7.8,-3.4],[6.2,-1.0],[5.0,-3.0],[3.8,-1.2],[2.2,-3.4],[0.6,-8.0]],4.4,lift=.1),
       P('hair',[[4.4,-9.8],[9.4,-15.6],[4.0,-13.4],[3.0,-20.6],[-0.6,-14.0],[-6.0,-18.4],[-5.8,-12.2],[-11.6,-12.0],[-7.4,-8.0],[-6.0,-5.0],[-3.4,-2.6],[-2.2,-0.4],[-0.6,-3.2],[1.0,-0.8],[2.4,-4.2],[4.0,-7.0]],6.0,lift=.04),
       shine([[-5.4,-7.4],[-3.4,-8.6],[-0.6,-8.0],[2.6,-8.6],[4.4,-7.4],[2.6,-7.2],[-0.4,-6.6],[-3.4,-7.4]])]
    return back,h,{},[]
HAIR['flame']=flame
r=base(hair='6a1c18 c0401c f58a24 ffcc4c fff8c0',skin=SKIN['warm'],sash='2c0f22 6e2634 b4503a e88a4c ffd08a')
b=person('f7',ramps=r,hair='flame',eye=('#6a0c14','#d82c24','#ff9a3c'),scarf=False,line='#0e0a18',bones={**ob['bones'],'neck':[2.0,-73.0],'shoulder_n':[-20.0,-58.0],'shoulder_f':[27.0,-58.0],'head':18.0,'head_size':2.0})
b['far']=.55; b['ramps'].update(BR)
b['groups'].update({k:tr(ob['groups'][k],.94,.80,0,0,.95) for k in ['belly','bands','door','pipes']})
for k in ['upper','lower','hand','thigh','shin','foot']: b['groups'][k]=ob['groups'][k]
L='#1c1028'; c={'L':L,'w':'#ffffff','D':'#6a0c14','I':'#d82c24','i':'#ff9a3c','h':'#ffffff','b':'#8a3418'}
b['groups']['eyes']={'on':'head','parts':[
 dict(stamp=['bbb.....','.bbbbb..','LL..bbb.','LLLLL...','.LLLLLLL','..wwDDDL','..wwDDhh','..wwIIhh','..wIIII.','...iiii.'],at=[-1.6,-1.6],colours=c),
 dict(stamp=['...bbb','.bbbb.','bb..LL','..LLLL','LLLLL.','wwDDL.','wwDhh.','wwIhh.','.IIII.','.iii..'],at=[5.4,-1.6],colours=c),
 dict(stamp=['n.','nn'],at=[4.7,4.2],colours={'n':'#c8744c'}),dict(stamp=['mmmmmm','.wwww.'],at=[2.4,6.0],colours={'m':'#7a2424','w':'#fff4ea'})]}
for p in b['groups']['head']['parts']: p['round']=p.get('round',3)*(1.7 if p.get('ramp')=='skin' else 1.15)
b['groups']['collar']={'on':'trunk','parts':[P('iron',[[-20,-72],[-10,-78],[4,-74],[16,-78],[26,-71],[22,-64],[3,-60],[-17,-64]],5.0),P('skin',[[-5,-78],[9,-78],[9,-70],[-5,-70]],4.0,lift=-.2)][::-1]}
done('rs_boiler',b,['upper_f','lower_f','hand_f']+LIMB_F+['pipes','hair_b','belly','bands','door','collar','head','eyes']+LIMB_N+['upper_n','lower_n','hand_n'],['tails','under'])

MOV={'sa_foe':('DrwFoeMoves.ALL','q_side-action'),'ca_foe':('DrwFoeMoves.ALL','q_castle'),'ca_flyer':('GameFlap.ALL','q_castle'),'rs_foe':('GameFoeMoves.KETTLE','q_run-shoot'),'rs_flyer':('GameFoeMoves.WINGS','q_run-shoot'),'rs_stove':('GameFoeMoves.STOVE','q_run-shoot'),'rs_boiler':('GameFoeMoves.BIG','q_run-shoot')}
def write():
    for n,b in FOE.items():
        m,d=MOV[n]; t='extends RefCounted\nconst BODY: Dictionary = {\n\t"moves": %s, "poses": DrwFoeMoves.POSES,\n'%m+',\n'.join('\t%s: %s'%(json.dumps(k),json.dumps(v)) for k,v in b.items())+'}\n'
        open(S+d+'/anime/'+n+'.gd','w').write(t)
if __name__=='__main__': write()
