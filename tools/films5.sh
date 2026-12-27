S=/tmp/claude-0/s/105609512597/scratchpad; D=${D:-$S/tryS}; cd $D; cp $S/filmS.gd .
one() { rm -rf fr_$1; SCENE=$1 LEN=$2 timeout 100 xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --resolution 960x540 --fixed-fps 60 -s filmS.gd > $S/filmS_$1.log 2>&1; grep SCRIPT -A2 $S/filmS_$1.log | head -4; rm -rf $S/fr_s$1; cp -r fr_$1 $S/fr_s$1; }
for x in ${W:-row:96 guard:110 dash:90 win:110 lose:170}; do one ${x%:*} ${x#*:} & done; wait
