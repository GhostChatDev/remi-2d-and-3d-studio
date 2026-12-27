S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtK
g() { rm -rf $S/pwK_$1; cp -r $S/pwK $S/pwK_$1; timeout 900 node web/remi/tests/godot.js --work $S/pwK_$1 --only $1 > $S/gtK_$1.log 2>&1; echo "$1 exit $? $(grep -cE 'PASS:' $S/gtK_$1.log) pass"; grep -E "FAIL|SCRIPT ERROR|RED" $S/gtK_$1.log | head -6 | cut -c1-300; rm -rf $S/pwK_$1; }
g picture & g remi & g moves & wait; g eyes & g castle & g duel & wait; g project; echo GTDONE
