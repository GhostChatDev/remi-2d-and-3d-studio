S=/tmp/claude-0/s/105609512597/scratchpad; while pgrep -f "web/remi/tools/build.js" >/dev/null; do sleep 3; done
q() { [ -f $S/bf/$1_$2.done ] || { bash $S/full.sh $1 $2 $3 > $S/bf/$1_$2.log 2>&1; [ $(ls $S/bf/$1_$2/*.pkl | wc -l) = 4 ] && touch $S/bf/$1_$2.done; }; }
for w in mira bram ysa tin nettle; do q $w sa_hero; done; touch $S/bf/queue5.end
