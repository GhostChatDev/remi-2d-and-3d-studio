S=/tmp/claude-0/s/105609512597/scratchpad; C=$(sed -n 's/^C=//p' $S/bakeD.sh)
cl() { python3 -c "import json;print(','.join(json.load(open('$S/wtK/starters/$1/art/hero.json'))['clips']))"; }
b() { (cd $S/n_$1; timeout 200 godot --headless -s kit/draw/tools/draw.gd -- body=res://game/$2_body.gd out=res://art/$2 clips=$3 2>&1 | grep -E "DRAW|rror" | sed "s/^/$1 /"; python3 $S/pal.py art/$2.png >/dev/null; cp art/$2.png art/$2.json $S/wtK/starters/$1/art/); }
b side-action hero $(cl side-action) & b run-shoot hero $(cl run-shoot) & b duel hero $C & b duel foe $C & wait; echo BAKED; bash $S/fiveK.sh; echo ALL
