S=/tmp/claude-0/s/105609512597/scratchpad; while pgrep -f "bake.py" >/dev/null; do sleep 2; done
q() { [ -f $S/bf/$1_$2.done ] || { bash $S/full.sh $1 $2 $3 > $S/bf/$1_$2.log 2>&1; [ $(ls $S/bf/$1_$2/*.pkl | wc -l) = 4 ] && touch $S/bf/$1_$2.done; }; }
q raider sa_foe armed=1; q gunner rs_foe armed=1; q hollow ca_foe armed=1
