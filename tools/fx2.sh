S=/tmp/claude-0/s/105609512597/scratchpad; while [ ! -f $S/fx.done ]; do sleep 2; done; cd $S/wtFix/proof/arcade
for t in starters_endless_run starters_castle; do timeout 580 godot --headless --fixed-fps 60 -s tests/test_$t.gd > $S/fx_$t.log 2>&1; done; touch $S/fx2.done
