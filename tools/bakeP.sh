S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/ps; cp $S/wtM/starters/side-action/game/*.gd game/; cp $S/wtM/starters/side-action/tests/*.gd tests/; cp $S/wtM/proof/arcade/kit/draw/*.gd kit/draw/
b() { timeout 200 godot --headless -s kit/draw/tools/draw.gd -- body=res://game/$1_body.gd out=res://art/$1 clips=$2 2>&1 | grep -E "DRAW|ERROR" | sort | uniq -c | head -4; python3 $S/pal.py art/$1.png >/dev/null; cp art/$1.png art/$1.json $S/wtM/starters/side-action/art/; }
b hero $1 & b foe $2 & wait; timeout 60 godot --headless --import 2>&1 | grep -E "SCRIPT" | head -3
