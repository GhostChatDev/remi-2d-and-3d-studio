S=/tmp/claude-0/s/105609512597/scratchpad; cd ${1:-$S/tryS}
for t in tests/test_*.gd; do (timeout 100 godot --headless --fixed-fps 60 -s $t > /tmp/claude-0/s/105609512597/scratchpad/t_$(basename $PWD)_$(basename $t .gd).log 2>&1; echo "$t: $(grep -E '^FAIL|SCRIPT ERROR|RESULT|the bot:' -A1 $S/t_$(basename $PWD)_$(basename $t .gd).log | grep -v '^PASS\|^--' | cut -c1-230 | head -8)") & done; wait
