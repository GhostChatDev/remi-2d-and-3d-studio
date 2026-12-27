S=/tmp/claude-0/s/105609512597/scratchpad; while pgrep -f "[b]ake.py bram" >/dev/null; do sleep 3; done; [ $(ls $S/bf/bram_sa_hero/*.pkl | wc -l) = 4 ] && touch $S/bf/bram_sa_hero.done
q() { [ -f $S/bf/$1_$2.done ] || { bash $S/full.sh $1 $2 $3 > $S/bf/$1_$2.log 2>&1; [ $(ls $S/bf/$1_$2/*.pkl | wc -l) = 4 ] && touch $S/bf/$1_$2.done; }; }
for w in remi ysa tin nettle; do q $w sa_hero; done; touch $S/bf/queue7.sa
for w in remi mira bram ysa tin nettle; do q $w du_hero clips=$(cat $S/hb/du_hero.clips); done
for w in remi mira bram ysa tin nettle; do q $w rs_hero; done; touch $S/bf/queue7.end
