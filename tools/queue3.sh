S=/tmp/claude-0/s/105609512597/scratchpad; cd $S; while [ ! -f $S/bf/hollow_ca_foe.done ]; do sleep 2; done
q() { [ -f $S/bf/$1_$2.done ] || { bash $S/full.sh $1 $2 $3 > $S/bf/$1_$2.log 2>&1; touch $S/bf/$1_$2.done; }; }
q wanderer rs_hero; q wanderer du_hero clips=$(cat $S/hb/du_hero.clips); q rival du_foe clips=$(cat $S/hb/du_foe.clips)
