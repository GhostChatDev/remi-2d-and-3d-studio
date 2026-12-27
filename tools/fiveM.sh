S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtM
one() { rm -rf $S/m5/$1; mkdir -p $S/m5; timeout 200 godot --headless -s tools/studio.gd -- new $1 $S/m5/$1 "Try $1" > $S/new_$1.log 2>&1; grep -E "RED|SCRIPT ERROR" $S/new_$1.log | head -4; bash $S/testS.sh $S/m5/$1 | sed "s/^/$1 /" | cut -c1-170; }
one side-action & one duel & wait; echo HALF; one run-shoot & one castle & one endless-run & wait; echo ALLDONE
