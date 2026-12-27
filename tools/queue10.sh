S=/tmp/claude-0/s/105609512597/scratchpad; rm -f $S/bf/queue10.*
q() { [ -f $S/bf/$1_$4.done ] || { mkdir -p $S/bf/$1_$4; O=$S/bf/$1_$4 bash $S/full9.sh $1 $2 $3 > $S/bf/$1_$4.log 2>&1; [ $(ls $S/bf/$1_$4/*.pkl | wc -l) = 4 ] && touch $S/bf/$1_$4.done; }; }
for w in remi rook vesper mira bram ysa tin nettle; do q $w du_hero clips=$(cat $S/hb/du_hero.clips) du_hands; q $w rs_hero "" rs_hands; touch $S/bf/queue10.$w; done; touch $S/bf/queue10.kinds
for w in remi mira bram ysa tin nettle wanderer; do q $w sa_hero "" sa_hands; done; touch $S/bf/queue10.end
