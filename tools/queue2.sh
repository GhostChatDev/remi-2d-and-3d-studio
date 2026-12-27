S=/tmp/claude-0/s/105609512597/scratchpad; cd $S; while pgrep -f "[b]ake.py [a-z]* /tmp" >/dev/null; do sleep 2; done; [ $(ls $S/bf/raider_sa_foe/*.pkl | wc -l) = 4 ] && touch $S/bf/raider_sa_foe.done
q() { [ -f $S/bf/$1_$2$4.done ] || { bash $S/full.sh $1 $2 $3 > $S/bf/$1_$2$4.log 2>&1; touch $S/bf/$1_$2$4.done; }; }
q wanderer new clips=elbow,palm,high_kick,leg_sweep,axe_kick,back_kick,rising_knee,flying_kick,hold_guard,held_blow; q gunner rs_foe armed=1; q hollow ca_foe armed=1
