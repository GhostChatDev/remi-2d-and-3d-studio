S=/tmp/claude-0/s/105609512597/scratchpad; W=${W:-wtM}; P=${P:-pwK}; cd $S/$W
g() { mkdir -p $S/gt_$P/$1; cp -r $S/$P/game $S/$P/project $S/gt_$P/$1/; timeout 900 node web/remi/tests/godot.js --work $S/gt_$P/$1 --only $1 > $S/gtK_$1.log 2>&1; echo "$1 exit $? $(grep -cE 'PASS:' $S/gtK_$1.log) pass"; grep -E "FAIL|SCRIPT ERROR|RED" $S/gtK_$1.log | head -6 | cut -c1-300; }
g project & (g remi; g duel; g picture) & (g moves; g castle; g eyes) & wait; echo GTDONE
