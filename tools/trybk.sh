# bash trybk.sh who book clips take   : every take-th picture, four at a time
S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade; mkdir -p $S/bk; mv $S/bk/$1_*.pkl $S/bk/old/ 2>/dev/null
for i in 0 1 2 3; do (timeout 75 python3.13 -B bake.py $1 $S/hb/$2.json $S/bk part=$((i*$4))/$(( $4*4 )) clips=$3 2>&1 | grep -vE "Saved|Fra|Time" | tail -5) & done; wait; python3 $S/seebk.py $1 18
