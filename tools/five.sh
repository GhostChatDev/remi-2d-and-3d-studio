S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtM
one() { rm -rf $S/five/$1; timeout 200 godot --headless -s tools/studio.gd -- new $1 $S/five/$1 "Try $1" > $S/new_$1.log 2>&1; grep -E "RED|SCRIPT ERROR" $S/new_$1.log | head -4; bash $S/testS.sh $S/five/$1 | sed "s/^/$1 /"; }
one castle & one run-shoot & wait; one endless-run & one duel & wait; echo ALLDONE
