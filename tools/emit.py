import json,re,sys
S='/tmp/claude-0/s/105609512597/scratchpad/'
exec(open(S+'mk.py').read())
R=S+'wtK/'
def remap(b,m):
    for g in b['groups'].values():
        for p in g['parts']:
            r=p.get('ramp')
            if r in m:
                to,l=m[r]; p['ramp']=to
                if l: p['lift']=round(p.get('lift',0.0)+l,2)
    used={p.get('ramp') for g in b['groups'].values() for p in g['parts']}
    b['ramps']={k:v for k,v in b['ramps'].items() if k in used}
    return b
SAY={'coat':'the coat: the colour one remembers from afar','sash':'scarf and collar: much lighter or darker than the coat','hair':'hair','skin':'face and hands; its darkest tone is soft, or the cheek looks cut','shirt':'what is pale under the coat','legs':'trousers, and the shirt under the coat','boot':'boots, cuffs, grip of the blade','gold':'buckle and hilt','steel':'the blade; the colours of its light: FEEL in game/data.gd','lining':'inside of the coat','trim':'cuffs','straw':'the hat'}
GSAY={'mane':'long hair that flies','hair_b':'hair behind the head','head':'face, ear, then the hair strand by strand: each a part of its own, so that a dark line lies between them','eyes':'painted over the hair, or the fringe swallows them. Letters are single px: L lash, w white, D I i the eye from dark to light, h its spark, n nose, m mouth, b blush','tails':'the skirt of the coat, or the cape','under':'the far side of the coat','sash':'the scarf','coat':'open in front: one part behind, one narrow part before'}
def emit(path,b,top,own='',say={},bones=''):
    say={**SAY,**say}; j=lambda v: json.dumps(v)
    o=top.rstrip()+'\n\nconst BODY: Dictionary = {\n'+own+'\t"line": %s,                  # round everything: dark, but never black\n'%j(b['line'])+'\t"head_still": %s,      # the same face in every picture, px for px; only a real fall turns the head\n'%j(b['head_still'])
    B=b['bones']
    o+='\t"bones": {\n\t\t"thigh": %s, "shin": %s,       # longer legs: bigger steps, a slimmer hero. Every move fits by itself\n\t\t"upper": %s, "lower": %s,      # the two parts of an arm\n\t\t"neck": %s, "shoulder_n": %s, "shoulder_f": %s,      # how long the trunk is (the second number of neck), and how broad\n\t\t"head": %s, "head_size": %s,        # 1.3 is a child or a toy, 0.9 a tall grown-up\n%%EXTRA%%\t\t"reach": %s},                    # of the blade, from the fist: give the boxes in game/data.gd the same\n'%tuple(j(B[k]) for k in ['thigh','shin','upper','lower','neck','shoulder_n','shoulder_f','head','head_size','reach'])
    ex={k:v for k,v in B.items() if k not in ['thigh','shin','upper','lower','neck','shoulder_n','shoulder_f','head','head_size','reach']}
    o=o.replace('%EXTRA%','\t\t'+', '.join('%s: %s'%(j(k),j(v)) for k,v in ex.items())+',      # hips, soles, the far fist on the weapon\n' if ex else '')
    o+='\t# Five colours each, dark to light: line, shadow, body, light, edge. Shadows go towards blue or violet, never only darker.\n\t"ramps": {\n'
    ks=list(b['ramps'])
    for i,k in enumerate(ks): o+='\t\t%s: %s%s       # %s\n'%(j(k),j(b['ramps'][k]),'},' if i==len(ks)-1 else ',',say[k])
    ords=[j(x) for x in b['order']]; h=len(ords)//2
    o+='\t"order": ['+', '.join(ords[:h])+',      # back to front\n\t\t'+', '.join(ords[h:])+'],\n'
    if b['cloth']: o+='\t# What flies behind by itself: where it hangs, how long, in how many pieces.\n\t"cloth": {\n'+',\n'.join('\t\t%s: %s'%(j(k),j(v)) for k,v in b['cloth'].items())+'},\n'
    if 'apart' in b: o+='\t"apart": 0,      # beaten, a person stays whole; only the hat flies\n'
    if 'far' in b: o+='\t"far": %s,      # how much darker the far arm and leg are\n'%b['far']
    o+='\t"groups": {\n'
    gs=[]
    for k,g in b['groups'].items():
        c='\t\t# %s\n'%GSAY[k] if k in GSAY else ''
        if len(g['parts'])==1: gs.append(c+'\t\t%s: {"on": %s, "parts": [%s]}'%(j(k),j(g['on']),j(g['parts'][0])))
        else: gs.append(c+'\t\t%s: {"on": %s, "parts": [\n\t\t\t%s]}'%(j(k),j(g['on']),',\n\t\t\t'.join(j(p) for p in g['parts'])))
    o+=',\n'.join(gs)+'}}\n'
    open(R+path,'w').write(o)
def top(first): return '''extends RefCounted
## THE LOOK OF THE HERO: %s. Made to be changed: colours, proportions, parts.
## See it at once, no screen needed (each step three times as big, below it the black shape):
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd look=shots/look.png clips=idle,run,sword_1
## Bake it for the game, about a minute, then import:
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd out=res://art/hero
##   godot --headless --import
## Points are px on their bone, [x, y], the body looks right, y goes down. All words: kit/draw/drw_body.gd. All moves: kit/draw/drw_moves.gd.'''%first
a=remap(ALLB['a'],{'lining':('coat',-.42),'trim':('boot',.12),'shirt':('legs',-.1)})
W='the wanderer, wild blue hair, a long open coat and a white scarf'
emit('starters/side-action/game/hero_body.gd',a,top(W))
emit('starters/run-shoot/game/hero_body.gd',a,top(W),'\t"own_moves": GameAims.ALL,               # how he shoots: aims.gd\n')
emit('starters/duel/game/hero_body.gd',a,top(W).replace('art/hero','art/hero'),'\t"own_moves": GameSteps.ALL, "own_poses": GameSteps.POSES,      # guard, low cut, throw, falling and getting up: steps.gd\n')
b=remap(ALLB['b'],{'lining':('coat',-.42),'trim':('shirt',0),'gold':('sash',0)})
emit('web/remi/godot/heroes/nettle.gd',b,top('Nettle, long silver hair with a green bow, an open violet coat over a pale dress'),say={'sash':'scarf, bow, buckle and hilt','shirt':'the dress and the cuffs','legs':'stockings','boot':'boots, grip of the blade'})
c=remap(ALLB['c'],{'lining':('sash',0),'trim':('gold',0),'shirt':('boot',0)})
emit('web/remi/godot/heroes/tin.gd',c,top('Tin, a young knight, fair hair, light armour and a red cape'),say={'coat':'jacket and shoulder of iron','sash':'cape and collar: the colour one remembers from afar','legs':'trousers','boot':'boots, what he wears under the jacket','gold':'cuffs, buckle, hilt'})
d=ALLB['d']; d['bones']['reach']=48.0; d['bones'].update(upper=11.0,lower=11.0)
d['groups']['weapon']['parts'][2]=P('steel',[[3,-2.4],[18,-3.6],[34,-6.4],[44,-6.0],[48,1.0],[40,4.0],[20,3.4],[3,2.4]],2.8,lift=.2)
d['groups']['weapon']['parts'].insert(3,P('steel',[[3,1.0],[20,1.6],[40,1.8],[48,1.0],[40,4.2],[20,3.6],[3,2.5]],2.4,seam=False,flat=0.0))
emit('starters/duel/game/foe_body.gd',d,'''extends RefCounted
## THE LOOK OF THE RIVAL: a keeper of the gate, black hair under a wide straw hat, a crimson coat, a heavy blade. Made to be changed, like hero_body.gd (its top
## says how to see and to bake; here body=res://game/foe_body.gd out=res://art/foe). As a black shape he must be another one than the hero: hat, long hair, blade.''','\t"own_moves": GameSteps.ALL, "own_poses": GameSteps.POSES,      # guard, low cut, throw, falling and getting up: steps.gd\n',say={'steel':'the blade; its light: RIVAL_LIGHT in bout.gd','legs':'trousers','shirt':'under the coat','boot':'boots, grip'})
for n,x in dict(a=a,b=b,c=c,d=d).items(): print(n,len(x['ramps']),list(x['ramps']))
