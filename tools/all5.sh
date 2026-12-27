S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtM; mkdir -p $S/five
for k in side-action castle run-shoot endless-run duel; do
  rm -rf $S/five/$k; echo "== $k"
  timeout 200 godot --headless -s tools/studio.gd -- new $k $S/five/$k "Try $k" 2>&1 | grep -E "RED|SCRIPT ERROR|can be played" | head -5
  ls $S/five/$k/GUIDE.md 2>/dev/null
  (cd $S/five/$k && for t in tests/test_*.gd; do echo "-- $t"; timeout 200 godot --headless --fixed-fps 60 -s $t 2>&1 | grep -E "^FAIL|SCRIPT ERROR|RESULT" | cut -c1-260 | head -6; done)
done; echo ALLDONE
