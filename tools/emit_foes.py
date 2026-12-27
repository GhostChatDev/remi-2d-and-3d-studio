import json
S='/tmp/claude-0/s/105609512597/scratchpad/'
src=open(S+'emit.py').read(); exec(src[:src.index("a=remap(ALLB['a']")])
exec(open(S+'mk_foes.py').read().split("if __name__")[0])
SAY.update(wood='barrel and mallet',iron='iron: bucket, hoops, handle, pipes',paint='the ring on the barrel',sack='straps, handle of the mallet',brass='key, buttons, pendulum',dial='the dial in her hair',glow='what burns inside',cloth='wings and ears',copper='kettle, lid, bands',tin='the egg',plate='the plates of iron',coat='sleeves and dress',sash='scarf',trim='cuffs',shirt='what is pale: apron, cap, cuffs',legs='trousers or stockings',gold='buckle')
GSAY.update(helm='what sits on the head and flies off when it is hit: "fly"',weapon='give the box of its blow in the data the same reach',barrel='armour: an old barrel with straps',belly='armour, and what cooks in it',egg='half a tea egg for a dress',box='the stove that is driven',dress='a clock case as a dress, with a pendulum',wing_u='the wings hang on the arms, so they beat with them')
B0='''extends RefCounted
## THE LOOK OF %s. Made to be changed, like hero_body.gd (its top says how
## to see and to bake; here body=res://game/%s_body.gd out=res://art/%s). %s'''
T={'sa_foe':('side-action','foe','THE FOE: a brawler who wears a barrel as armour, a bucket for a hat, and a mallet','Moves: the foe library, kit/draw/drw_foe_moves.gd.'),
'ca_foe':('castle','foe','THE WALKER: the maid of the clock, a dial in her hair, a pendulum at her dress, and the key that winds it as a club','Moves: the foe library, kit/draw/drw_foe_moves.gd.'),
'ca_flyer':('castle','flyer','THE ONE THAT FLIES: a small bat girl, her wings are the cloth and the ribs of an old umbrella','Its wings hang on its arms and beat with them (game/flap.gd).'),
'rs_foe':('run-shoot','foe','THE KETTLE: a cook inside a copper kettle, the lid for a hat, a long spout before him','Its moves: foe_moves.gd. The others: flyer_body.gd, stove_body.gd, boiler_body.gd.'),
'rs_flyer':('run-shoot','flyer','THE ONE THAT FLIES: a tea fairy in half a tea egg, with two spoons for wings','Its moves: foe_moves.gd.'),
'rs_stove':('run-shoot','stove','THE STOVE THAT CHARGES: low, of iron, a fire behind its teeth, and a driver with goggles in it','Its moves: foe_moves.gd.'),
'rs_boiler':('run-shoot','boiler','THE BIG ONE AT THE END: a stoker as high as two heroes, hair like a flame, a boiler as armour with the fire in it, iron fists','Its moves: foe_moves.gd.')}
for n,(k,f,a,m) in T.items():
    mv=MOV[n][0]
    emit('starters/%s/game/%s_body.gd'%(k,f),FOE[n],B0%(a,f,f,m),'\t"moves": %s, "poses": DrwFoeMoves.POSES,\n'%mv)
