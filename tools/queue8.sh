S=/tmp/claude-0/s/105609512597/scratchpad; rm -f $S/bf/queue8.*
q() { [ -f $S/bf/$1_$2.done ] || { bash $S/full.sh $1 $2 $3 > $S/bf/$1_$2.log 2>&1; [ $(ls $S/bf/$1_$2/*.pkl | wc -l) = 4 ] && touch $S/bf/$1_$2.done; }; }
export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade
for w in rook vesper; do python3.13 -B bake.py $w $S/hb/cheer.json $S/bf/cheer clips=cheer > $S/bf/cheer_$w.log 2>&1 & done; wait
for w in rook vesper; do q $w sa_hero; done; touch $S/bf/queue8.sa
for w in remi rook vesper mira bram ysa tin nettle; do q $w du_hero clips=$(cat $S/hb/du_hero.clips); done; touch $S/bf/queue8.du
for w in remi rook vesper mira bram ysa tin nettle; do q $w rs_hero; done; touch $S/bf/queue8.end
