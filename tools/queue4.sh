S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade; O=$S/bf/rival_du_foe; mkdir -p $O
for i in 0 1 2 3; do (nice python3.13 -B bake.py rival $S/hb/du_foe.json $O part=$i/4 armed=1 clips=$(cat $S/hb/du_foe.clips) 2>&1 | grep -E "rror|part") & done; wait; touch $S/bf/rival_du_foe.done
