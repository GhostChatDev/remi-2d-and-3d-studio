S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtFix/proof/arcade
printf '%s\n' starters_castle starters_endless_run starters_duel starters_run_shoot from_remi | xargs -P 2 -I{} sh -c 'timeout 580 godot --headless --fixed-fps 60 -s tests/test_{}.gd > '$S'/fx_{}.log 2>&1'; touch $S/fx.done
