import json,sys
S='/tmp/claude-0/s/105609512597/scratchpad/'
OUT=S+'tryS/anime/'
def ramp(s): return ['#'+x for x in s.split()]
def P(r,shape,rnd=2.4,**k): return dict(ramp=r,round=rnd,shape=shape,**k)

SKIN={'fair':'b4685c dc9678 f6c2a0 ffdfc2 fff0e0','warm':'a45a4c cc8464 eeb088 ffd2a6 ffe8cc'}

def eyes(col, soft=False, y=0.0, mouth='smile'):
    dark,mid,light=col; L='#1c1028'
    c={'L':L,'w':'#ffffff','D':dark,'I':mid,'i':light,'h':'#ffffff'}
    near=["LLLL","LwDD",".wIh",".iii"] if soft else ["LLLL",".wDD",".wIh",".iiI"]
    far=["LLL","wDL","wIh",".i."] if soft else ["LLL","wD.","wI.",".i."]
    out=[{'stamp':near,'at':[-0.6,y],'colours':c},{'stamp':far,'at':[4.9,y],'colours':c}]
    out+=[{'stamp':['n'],'at':[4.4,y+4.0],'colours':{'n':'#e0906e'}}]
    out+=[{'stamp':['mm'],'at':[3.2,y+5.9],'colours':{'m':'#a8453f'}}]
    if soft: out+=[{'stamp':['bb'],'at':[-0.8,y+3.9],'colours':{'b':'#f8a090'}}]
    return out

def face(): return [P('skin',[[-4.6,-4.4],[7.4,-4.6],[8.0,0.4],[7.9,3.4],[7.0,5.6],[5.4,6.9],[2.0,7.0],[-0.6,6.2],[-3.0,4.4],[-4.4,2.0]],3.0,lift=0.5,folds=[[[[-2,-2.0],[7.6,-2.2]],0.9,-0.34]])]
EAR=P('skin',[[-4.4,0.0],[-2.2,-0.4],[-1.9,2.4],[-3.4,3.4],[-4.6,2.0]],1.6,lift=0.1)

def shine(pts,w=0.8):
    return dict(ramp='hair',flat=0.95,seam=False,need=0.4,shape=pts)

# ---------- hair
def spiky():
    back=[P('hair',[[2,-9],[-6,-9.6],[-9.4,-5],[-12.6,0.6],[-9.2,0.6],[-11.6,5.0],[-7.6,4.4],[-8.0,8.6],[-4.6,6.6],[-1.4,7.4],[1,3]],3.4,lift=-0.34)]
    h=[P('hair',[[-1.8,-9.8],[-8.4,-8.6],[-13.0,-7.4],[-10.0,-5.2],[-13.4,-1.6],[-9.6,-1.8],[-10.4,2.6],[-6.8,0.6],[-4.6,-3]],3.0),
       P('hair',[[-3.6,-6.0],[-6.2,-1.0],[-6.0,3.2],[-4.4,7.6],[-2.8,3.6],[-2.2,0.0],[-1.0,-5.0]],2.2,lift=0.02),
       P('hair',[[5.0,-9.6],[8.8,-7.4],[10.4,-3.0],[9.2,1.6],[7.8,-0.6],[7.0,-2.6],[4.6,-5.2]],2.4,lift=0.1),
       P('hair',[[2.0,-10.6],[6.8,-8.2],[7.6,-3.6],[6.2,-0.4],[5.0,-3.0],[3.8,-0.8],[2.2,-3.4],[0.6,-8.0]],2.6,lift=0.1),
       P('hair',[[4.6,-10.4],[6.6,-13.2],[1.6,-12.0],[-0.4,-15.2],[-2.4,-12.0],[-7.2,-13.4],[-6.2,-10.0],[-6.6,-6.0],[-3.6,-3.0],[-2.4,0.8],[-0.6,-3.2],[1.0,0.0],[2.4,-4.2],[4.2,-7.0]],3.6,lift=0.04),
       shine([[-6.4,-7.4],[-3.8,-8.6],[-0.6,-8.0],[2.6,-8.4],[4.6,-7.2],[2.6,-7.0],[-0.4,-6.4],[-3.6,-7.2]])]
    return back,h,{},[]
def longhair():
    back=[P('hair',[[3,-9.6],[-6,-10],[-10,-5],[-10.6,2],[-9.4,9],[-4.6,10],[-1,8],[1,2]],3.8,lift=-0.32)]
    h=[P('hair',[[4.8,-9.8],[9.0,-7.0],[10.4,-2.0],[10.0,3.8],[8.8,7.4],[8.0,3.0],[7.4,-1.8],[5.0,-5.4]],2.4,lift=0.08),
       P('hair',[[-1.6,-11.0],[-7.4,-9.8],[-10.4,-5.0],[-10.0,1.0],[-8.8,6.0],[-6.0,5.0],[-3.6,1.0],[-3.0,-5]],3.4,lift=-0.02,folds=[[[[-6.0,-8.0],[-7.4,3.0]],0.4,-0.5]]),
       P('hair',[[-3.6,-6.4],[-5.4,-1.0],[-5.4,5.0],[-4.6,11.6],[-2.8,10.0],[-2.0,4.0],[-2.0,0.0],[-1.0,-5.4]],2.0,lift=0.06),
       P('hair',[[1.0,-11.2],[6.2,-9.4],[8.4,-4.6],[7.4,-0.8],[6.0,-1.6],[5.2,-0.4],[3.6,-1.8],[2.4,-5]],2.8,lift=0.08),
       P('hair',[[3.4,-11.0],[0.6,-11.8],[-3.8,-11.4],[-6.0,-8.0],[-4.0,-4.0],[-2.6,-0.4],[-1.0,-1.8],[0.6,-0.2],[2.0,-1.8],[3.2,-0.8],[3.4,-5.0],[2.6,-8.0]],3.2,lift=0.04),
       P('hair',[[-0.6,-11.2],[0.4,-14.6],[3.4,-15.4],[1.6,-13.6],[1.2,-11.2]],1.2),
       shine([[-6.6,-6.6],[-3.8,-8.0],[-0.4,-7.4],[3.0,-8.0],[6.4,-6.4],[3.2,-6.6],[-0.2,-5.8],[-3.8,-6.6]]),
       P('gold',[[-6.6,-8.6],[-9.4,-11.4],[-10.2,-7.6],[-7.2,-6.8]],1.4,lift=0.1),P('gold',[[-6.4,-8.0],[-3.8,-11.0],[-3.0,-7.4],[-5.8,-6.4]],1.4,lift=0.1)]
    cloth={'mane':{'on':'head','at':[-6.6,3.0],'long':34.0,'pieces':4,'weight':1.3,'out':[-0.55,1.0],'stiff':0.16}}
    g=[('mane',{'on':'mane','parts':[dict(ramp='hair',ribbon=[4.6,5.4,5.4,4.0,1.0],round=3.4,lift=-0.1,folds=[[0.35,-0.45],[-0.3,-0.4]])]})]
    return back,h,cloth,g
def parted():
    back=[P('hair',[[2,-9],[-6,-9.6],[-9.6,-4],[-9.8,2.4],[-7.6,7.0],[-4.0,6.4],[-1,5]],3.4,lift=-0.34)]
    h=[P('hair',[[-3,-10.6],[6,-10.6],[8.4,-6],[5.4,-2.6],[4.2,-0.6],[2.8,-3.6],[1.6,-1.4],[0.2,-4.2],[-3,-4]],2.8,lift=-0.12),
       P('hair',[[-0.6,-10.8],[-6.6,-10.2],[-10.2,-6.0],[-10.4,-0.8],[-8.6,3.4],[-6.2,2.0],[-4.0,-2.0]],3.4),
       P('hair',[[-3.4,-6.0],[-5.4,-1.4],[-5.2,2.8],[-3.6,5.8],[-2.4,2.4],[-1.8,-1.6],[-0.8,-5.0]],2.0,lift=0.02),
       P('hair',[[2.0,-10.6],[6.6,-10.4],[10.2,-6.4],[10.6,-1.4],[9.0,3.2],[8.0,0.4],[6.8,-3.0],[4.0,-5.8],[2.0,-7.6]],2.8,lift=0.08),
       P('hair',[[3.0,-10.4],[0.0,-12.4],[-4.0,-11.6],[-6.6,-8.2],[-5.0,-4.0],[-2.8,-0.6],[-1.2,-3.4],[1.0,-5.6],[2.8,-7.6]],3.0,lift=0.06),
       P('hair',[[1.6,-11.0],[3.6,-13.8],[6.4,-13.0],[4.4,-12.2],[3.4,-10.0]],1.2),
       shine([[-6.4,-7.2],[-3.8,-8.4],[-0.8,-8.2],[-3.6,-7.0]]),shine([[4.6,-8.4],[7.4,-6.6],[8.6,-4.4],[6.6,-5.8]])]
    return back,h,{},[]
def hatted():
    back=[P('hair',[[2,-8],[-6,-8],[-9.4,-3],[-9.4,3],[-6.0,7.0],[-2,6]],3.4,lift=-0.3)]
    h=[P('hair',[[-2.0,-8.0],[-8.6,-6.6],[-9.4,-0.6],[-7.4,4.0],[-5.0,2.0],[-3.4,-2.0]],3.0),
       P('hair',[[-3.4,-6.0],[-5.2,-1.0],[-5.2,4.6],[-4.0,9.6],[-2.6,4.6],[-2.0,0.0],[-1.0,-5.0]],2.0,lift=0.06),
       P('hair',[[5.0,-7.0],[8.8,-6.0],[9.8,-1.6],[9.0,4.4],[7.8,0.8],[7.0,-2.0]],2.2,lift=0.08),
       P('hair',[[-3.0,-7.0],[7.4,-7.0],[7.0,-2.4],[5.6,-0.4],[4.4,-2.6],[2.4,-0.2],[1.0,-2.6],[-1.4,0.2],[-3.0,-3.0]],2.6,lift=0.1),
       P('straw',[[-15.4,-2.8],[-6.0,-10.6],[0.4,-16.0],[7.0,-10.8],[15.8,-4.0],[14.4,-2.6],[4.0,-5.2],[-5.0,-4.6],[-14.2,-1.6]],3.4,lift=0.05,folds=[[[[-1.0,-14.5],[-9.0,-5.4]],0.5,-0.35],[[[0.6,-14.5],[0.0,-4.6]],0.5,-0.35],[[[2.0,-14.5],[9.0,-5.0]],0.5,-0.35]])]
    cloth={'mane':{'on':'head','at':[-7.4,1.0],'long':32.0,'pieces':4,'weight':1.2,'out':[-0.8,0.8],'stiff':0.14}}
    g=[('mane',{'on':'mane','parts':[dict(ramp='hair',ribbon=[1.8,3.6,3.8,2.8,0.6],round=3.0,lift=0.08,folds=[[0.3,-0.4]])]})]
    return back,h,cloth,g

HAIR=dict(spiky=spiky,long=longhair,parted=parted,hat=hatted)

ALLB={}
def make(name,ramps,hair,eye,soft=False,coat='coat',skirt=False,cape=False,scarf=True,guard=False,line='#24102c',own=True,moves='GameMoves',bones={},wide=1.0):
    back,h,cl,hg=HAIR[hair]()
    r={k:ramp(v) for k,v in ramps.items()}
    b={'thigh':19.0,'shin':18.5,'upper':10.5,'lower':10.5,'neck':[0.4,-16.5],'shoulder_n':[-1.8,-13.6],'shoulder_f':[2.8,-13.8],'head':9.2,'head_size':1.1,'reach':45.0}; b.update(bones)
    cloth={}
    if scarf: cloth.update({'sash':{'on':'trunk','at':[-3.4,-15.2],'long':28.0,'pieces':4,'weight':1.2,'out':[-1.0,0.35],'stiff':0.08},'sash_end':{'on':'trunk','at':[-2.8,-15.8],'long':19.0,'pieces':3,'weight':1.0,'out':[-1.0,0.0],'stiff':0.10}})
    if cape: cloth['tails']={'on':'trunk','at':[-4.0,-13.0],'long':38.0,'pieces':3,'weight':2.4,'out':[-0.5,1.0],'stiff':0.30}
    else: cloth.update({'tails':{'on':'trunk','at':[-3.0,-1.6],'long':28.0,'pieces':2,'weight':8.0,'out':[0.4,1.0],'stiff':0.5},'under':{'on':'trunk','at':[1.8,-1.0],'long':25.0,'pieces':2,'weight':8.0,'out':[0.8,1.0],'stiff':0.5}})
    cloth.update(cl)
    g={}
    if scarf:
        g['sash']={'on':'sash','parts':[dict(ramp='sash',ribbon=[1.8,2.4,2.8,2.8,1.4],round=2.4,lift=0.04,folds=[[0.6,-0.3]])]}
        g['sash_end']={'on':'sash_end','parts':[dict(ramp='sash',ribbon=[1.6,2.0,2.2,1.2],round=2.2,lift=-0.35)]}
    for k,v in hg: g[k]=v
    g['tails']={'on':'tails','parts':[dict(ramp='lining' if cape else 'coat',ribbon=[3.6,5.6,7.4,7.8] if cape else [3.2,5.4,6.8],round=5.0,folds=[[0.3,-0.45],[-0.45,-0.3]])]}
    if not cape: g['under']={'on':'under','parts':[dict(ramp='lining',ribbon=[2.8,4.4,5.2],round=4.4,folds=[[0.3,-0.3]])]}
    g['upper']={'on':'upper','parts':[dict(ramp='coat',limb=[3.1,2.7,0.3],round=2.6)]}
    g['lower']={'on':'lower','parts':[dict(ramp='coat',limb=[2.7,3.5,0.0],round=2.6),P('trim',[[7.2,-3.6],[9.6,-3.5],[9.6,3.5],[7.2,3.6]],1.8)]}
    g['hand']={'on':'hand','parts':[P('skin',[[-2.2,-1.8],[2.0,-1.8],[2.6,-0.4],[2.2,1.4],[-2.0,1.8]],2.0,lift=0.25)]}
    g['thigh']={'on':'thigh','parts':[dict(ramp='legs',limb=[3.9*wide,3.1,0.5],round=3.2)]}
    g['foot']={'on':'foot','parts':[P('boot',[[-3.2,-3.0],[1.6,-3.2],[4.6,-1.4],[7.4,0.0],[8.0,2.9],[-3.0,2.9],[-3.6,0.4]],2.6,lift=0.08)]}
    g['shin']={'on':'shin','parts':[P('legs',[[-2.0,-3.0],[3.0,-3.4],[9.0,-2.9],[9.0,2.4],[2.6,2.9],[-2.0,3.0]],2.8),P('boot',[[7.4,-3.1],[1,1,-2.6],[1,1,2.6],[7.4,2.8]],2.6),P('trim',[[6.0,-4.0],[8.8,-4.1],[8.8,3.8],[6.0,3.7]],1.8,lift=0.1)]}
    g['trunk']={'on':'trunk','parts':[P('skin',[[-2.0,-22.5],[3.6,-22.5],[3.8,-14],[-2.0,-14]],2.4,lift=-0.12),P('shirt',[[-3.6,-15.0],[3.4,-15.4],[5.0,-11.0],[3.6,-5.4],[4.4,0],[4.6,3.4],[0.6,4.2],[-3.8,3.0],[-3.4,-5]],4.4),P('gold',[[-3.6,-4.2],[4.0,-4.6],[4.4,-2.4],[-3.6,-2.0]],1.4)]}
    if skirt:
        g['skirt']={'on':'trunk','parts':[P('shirt',[[-3.8,-3.4],[4.2,-3.8],[6.2,1.6],[9.6,10.6,-0.4,0],[6.0,12.2,-0.5,0],[2.0,11.2,-0.5,0],[-2.0,12.4,-0.6,0],[-6.8,10.8,-0.6,0],[-5.2,2.0]],4.4,folds=[[[[-1.0,0],[-2.2,11]],0.6,-0.55],[[[2.8,0],[4.8,11]],0.6,-0.55]]),P('gold',[[-4.0,-4.8],[4.4,-5.2],[4.8,-2.6],[-4.0,-2.2]],1.4)]}
    g['coat']={'on':'trunk','parts':[P('coat',[[-4.8,-14.2],[-1.0,-16.2],[1.8,-15.6],[2.4,-10.6],[0.6,-5.4],[1.6,1.4],[-1.2,2.6],[-5.4,1.6],[-3.8,-5.4],[-5.0,-9.6]],4.6,folds=[[[[-1.0,-11],[-1.8,-3]],0.6,-0.4]]),P('coat',[[4.0,-15.0],[5.9,-12.2],[4.8,-5.4],[6.2,1.6],[4.4,1.8],[3.2,-5.2],[4.2,-10.6]],2.0,lift=0.15)]}
    if guard: g['guard']={'on':'upper_n','parts':[P('coat',[[-3.6,-4.4],[2.4,-5.4],[5.8,-3.4],[6.0,3.2],[2.0,4.6],[-3.4,3.8]],4.2,lift=0.14),P('gold',[[4.8,-4.0],[6.4,-3.4],[6.6,3.4],[5.0,3.8]],1.2)]}
    g['collar']={'on':'trunk','parts':[P('sash',[[-5.0,-18.0],[-2.4,-19.2],[1.0,-17.4],[4.8,-18.4],[6.2,-16.0],[4.6,-13.4],[0.6,-12.4],[-4.0,-13.2],[-5.8,-15.4]],2.8,lift=0.06,folds=[[[[-3.8,-15.8],[1.0,-14.4],[5.2,-15.6]],0.5,-0.4]])]}
    g['hair_b']={'on':'head','parts':back}
    g['head']={'on':'head','parts':face()+[EAR]+h}
    g['eyes']={'on':'head','parts':eyes(eye,soft)}
    if hair=='hat':      # the hat lies over the lashes
        hat=g['head']['parts'].pop(); g['hat']={'on':'head','parts':[hat]}
    g['weapon']={'on':'weapon','parts':[P('boot',[[-6.5,-1.4],[3,-1.4],[3,1.4],[-6.5,1.4]],1.8),dict(ramp='gold',round=1.8,shapes=[{'circle':[-7.6,0,1.9]}]),P('steel',[[3,-1.7],[16,-2.0],[31,-3.2],[38,-4.2],[45,1.2],[30,2.2],[14,1.6],[3,1.7]],2.6,lift=0.2),P('gold',[[1.6,-3.8],[3.6,-3.8],[3.6,3.8],[1.6,3.8]],1.8)]}
    o=(['sash_end','sash'] if scarf else [])+(['mane'] if 'mane' in cloth else [])+(['tails'] if cape else ['under'])+['hair_b','upper_f','lower_f','hand_f','thigh_f','foot_f','shin_f','trunk','thigh_n','foot_n','shin_n']+(['skirt'] if skirt else [])+([] if cape else ['tails'])+['coat','collar','head','eyes']+(['hat'] if hair=='hat' else [])+['weapon','upper_n']+(['guard'] if guard else [])+['lower_n','hand_n']
    body={'line':line,'head_still':{'at':4,'till':30,'step':45,'px':[0.16,0.97],'lies':[-48,66]},'bones':b,'ramps':r,'order':o,'cloth':cloth,'groups':g}
    ALLB[name]=json.loads(json.dumps(body))
    head='extends RefCounted\nconst BODY: Dictionary = {\n'+('\t"own_moves": GameMoves.ALL, "own_poses": GameMoves.POSES,\n' if own else '')
    lines=[]
    for k,v in body.items():
        if isinstance(v,dict): lines.append('\t%s: {\n'%json.dumps(k)+',\n'.join('\t\t%s: %s'%(json.dumps(a),json.dumps(c)) for a,c in v.items())+'}')
        else: lines.append('\t%s: %s'%(json.dumps(k),json.dumps(v)))
    open(OUT+name+'.gd','w').write(head+',\n'.join(lines)+'}\n')

STEEL='1d2a5e 3f6fb8 86c4ec dcf6ff ffffff'
make('a',dict(coat='4a1230 9a2c34 dd6428 f99b38 ffd987',lining='2a1030 54203c 7c3040 a84a44 d07a54',trim='3a1428 6c2c34 a04c3c d07c4c f4b87c',sash='4a4674 8d8fb8 c9cfe2 f4f1ea ffffff',hair='15112f 28265c 3f4f9e 6388d0 c4ecfa',skin=SKIN['fair'],shirt='1a1430 2c2850 464874 6c749c a4b0cc',legs='17122c 28264a 3e4068 5e6690 94a2c0',boot='24101e 4c2230 7c3c38 ac6444 dca06c',gold='7a3a1c c07a2c f0b848 ffe28a fff6cc',steel=STEEL),'spiky',('#12345e','#2878c8','#5cd0f4'))
make('b',dict(coat='26104a 52308c 8450c0 b684e2 ecc8ff',lining='1c1236 34205a 563a84 7e5caa b090d0',trim='3c3a5c 8a84b0 c8c6dc f2f0f4 ffffff',sash='2c4a4a 5f9a7c a6d69a e2f6c0 ffffff',hair='4a3a6e 8d7cb8 c4b6e4 eee6fc ffffff',skin=SKIN['fair'],shirt='3c3a5c 7c7aa4 bcbed4 ececf0 ffffff',legs='17122c 2c2448 463a66 6a5a8c a08cc0',boot='1a0e2a 382050 5c3a78 8a629e c49ad0',gold='2c5a3a 4e9a5c 8cd884 ccf8b0 ffffff',steel=STEEL),'long',('#1c4a34','#3aa060','#9cf08c'),soft=True,skirt=True,line='#1e1236',bones={'shoulder_n':[-1.4,-13.2],'shoulder_f':[2.4,-13.4]},wide=0.95)
make('c',dict(coat='14243c 2f5470 5c8ea4 a3cdd0 ecfbf0',lining='4a1030 8c2440 cc4048 f27a5e ffc09a',trim='5a3a1c a87030 e4b050 ffe08c fff8d0',sash='4a1030 a02c44 e4564a ff9a6a ffd8a8',hair='5a2c24 a8683a e4ac50 fbdc88 fffbe0',skin=SKIN['fair'],shirt='14182e 2c3a56 4e6a84 86a6b2 cfe6de',legs='1a1c3c 34406a 56689a 8ea4c8 d0e0ee',boot='14182e 2f4660 5c8498 9cc4c8 e4f6ec',gold='7a3a1c c07a2c f0b848 ffe28a fff6cc',steel=STEEL),'parted',('#5a2410','#c8641c','#ffc04c'),cape=True,scarf=False,guard=True,line='#161a30')
make('d',dict(coat='2e0a20 6c1830 a82c3a d8584c f6a07c',lining='14142a 26304a 3c5464 648890 a4c8c0',trim='14242c 28505a 488688 86c0b0 d0f0d8',sash='14242c 28505a 488688 86c0b0 d0f0d8',hair='0e0a1c 221c42 40366a 6e6098 b8acd8',skin=SKIN['warm'],shirt='1c0e1e 3a2234 5c3c48 8c6464 c8a08c',legs='160e20 2e2238 4c3c50 78626c b09c94',boot='120e1a 2a2230 4a3a44 7a5e5c b49078',straw='4a2a24 8f5c34 cc9848 f0cc74 fff0b4',gold='7a3a1c c07a2c f0b848 ffe28a fff6cc',steel='281a34 5a4458 a08088 e0c8b8 ffffff'),'hat',('#4a0c1c','#c42838','#ff8468'),line='#180c1c')
