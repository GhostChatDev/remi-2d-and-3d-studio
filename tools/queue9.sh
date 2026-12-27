S=/tmp/claude-0/s/105609512597/scratchpad; rm -f $S/bf/queue9.*
q() { [ -f $S/bf/$1_$4.done ] || { mkdir -p $S/bf/$1_$4; O=$S/bf/$1_$4 bash $S/full9.sh $1 $2 $3 > $S/bf/$1_$4.log 2>&1; [ $(ls $S/bf/$1_$4/*.pkl | grep -v cheer | wc -l) = 4 ] && touch $S/bf/$1_$4.done; }; }
while pgrep -f "bake.py rook .*sa_hero.json" > /dev/null; do sleep 5; done
[ $(ls $S/bf/rook_sa_hero/rook_*.pkl | wc -l) = 4 ] && touch $S/bf/rook_sa_hero.done
q rook sa_hero "" sa_hero; q vesper sa_hero "" sa_hero; touch $S/bf/queue9.sa
for w in wanderer rook vesper remi mira bram ysa tin nettle; do q $w arts "" arts; done; touch $S/bf/queue9.arts
for w in wanderer remi mira bram ysa tin nettle; do q $w sa_hero "" sa_hands; done; touch $S/bf/queue9.hands
for w in remi rook vesper mira bram ysa tin nettle wanderer; do q $w du_hero clips=$(cat $S/hb/du_hero.clips) du_hands; done; touch $S/bf/queue9.du
for w in remi rook vesper mira bram ysa tin nettle wanderer; do q $w rs_hero "" rs_hands; done; touch $S/bf/queue9.end
