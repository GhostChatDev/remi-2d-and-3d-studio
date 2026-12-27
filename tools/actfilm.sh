# bash actfilm.sh who arm acts
S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/gp_$1; cp $S/filmA.gd .; [ -d fr ] && mv fr fr_old_$RANDOM; [ -f .in ] || { timeout 80 godot --headless --import 2>&1 | grep -E "SCRIPT|Parse"; touch .in; }
ARM=$2 ACTS=$3 timeout ${4:-85} xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s filmA.gd 2>&1 | grep -E "SCRIPT|Parse|at: .*(game|film)" | sort | uniq -c | head -5; ls fr | sed 's/.*_//' | sort | uniq -c | tr '\n' ' '
