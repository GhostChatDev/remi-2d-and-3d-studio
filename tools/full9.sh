S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/bakerepo/tools/pictures/arcade; date +%T
for i in 0 1 2 3; do (nice python3.13 -B bake.py ${1} $S/hb/$2.json $O part=$i/4 $3 2>&1 | grep -E "rror|part") & done; wait; date +%T
