S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/tryD; mkdir -p $S/wtP/starters/duel/art
C=idle,on_guard,walk_f,crouch,jump,apex,fall,land,dash,backdash,block_high,block_low,row_1,row_2,row_3,row_4,row_5,thrust,great,low_cut,rising_cut,sword_air,throw,pass,repel_a,repel_b,recoil,clash,sway_under,sway_over,sway_aside,hurt_high,hurt_chin,hurt_turn,sink,pin,raise,hurt_mid,hurt_low,hurt_great,stagger,launched,knockdown,lie,get_up,win
for b in hero foe; do (timeout 115 godot --headless -s kit/draw/tools/draw.gd -- body=res://game/${b}_body.gd out=res://art/$b clips=$C 2>&1 | grep -E "DRAW|rror") & done; wait
godot --headless --import 2>&1 | grep -E "rror" | head -3; cp art/hero.png art/hero.json art/foe.png art/foe.json $S/wtP/starters/duel/art/; ls -la art/*.png
