# bash full.sh who book : the whole sheet, four at a time -> $S/bf/<who>_<book>
S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade; O=$S/bf/$1_$2; mkdir -p $O; date +%T
for i in 0 1 2 3; do (nice python3.13 -B bake.py ${1} $S/hb/$2.json $O part=$i/4 $3 2>&1 | grep -E "rror|part") & done; wait; date +%T
