S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtArmory; K="$*"; rm -rf $S/s2; mkdir -p $S/s2
one() { timeout 280 godot --headless -s tools/studio.gd -- new $1 $S/s2/$1 "T" > $S/s2_$1.log 2>&1; grep -E "RED|SCRIPT ERROR" $S/s2_$1.log | head -3; bash $S/testS.sh $S/s2/$1 | sed "s/^/$1 /" | grep -v "PASS (" | cut -c1-240; echo "$1 done"; }
for k in $K; do one $k; done
