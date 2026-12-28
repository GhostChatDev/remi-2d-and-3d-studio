# bash g5.sh kind test ... : makes the start anew and runs these tests beside each other
S=/tmp/claude-0/s/105609512597/scratchpad; k=$1; shift; cd $S/wtFix; D=$S/g5/$k; mkdir -p $S/g5/old; [ -d $D ] && mv $D $S/g5/old/${k}_$RANDOM; timeout 100 godot --headless -s tools/studio.gd -- new $k $D "T" 2>&1 | grep -E "RED|SCRIPT|FAIL" | head -5; cd $D
for t in "$@"; do (timeout 100 godot --headless --fixed-fps 60 -s tests/$t.gd 2>&1 | grep -E "^FAIL|SCRIPT ERROR|RESULT|at: .*(game|tests)/" | cut -c1-230 | head -14 | sed "s/^/$k $t /") & done; wait
