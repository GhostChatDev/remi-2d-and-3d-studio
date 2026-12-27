# bash pack.sh who [cheer] : everything painted of somebody -> $S/pk/<who>.png/.json ; hands: the newest painting wins
S=/tmp/claude-0/s/105609512597/scratchpad; w=$1; mkdir -p $S/pk/in_$w; rm -f $S/pk/in_$w/*.pkl; o=$S/bf/${w}_sa_hero; [ -f $S/bf/${w}_sa_hands.done ] && o=$S/bf/${w}_sa_hands
for i in 0 1 2 3; do ln -s $o/${w}_$i.pkl $S/pk/in_$w/a$i.pkl; ln -s $S/bf/${w}_arts/${w}_$i.pkl $S/pk/in_$w/b$i.pkl; done; b=all_hero; [ -n "$2" ] && { ln -s $S/bf/cheer/${w}_0.pkl $S/pk/in_$w/c.pkl; b=all_hero+; }
[ $w = wanderer ] && for f in $S/bf/wanderer_new/*.pkl; do ln -s $f $S/pk/in_$w/n$(basename $f); done
cd $S/wtArmory/tools/pictures/arcade; python3 sheet.py $S/pk/in_$w $S/hb/$b.json $S/pk/$w$2
