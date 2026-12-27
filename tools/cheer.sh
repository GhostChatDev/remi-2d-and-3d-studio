S=/tmp/claude-0/s/105609512597/scratchpad; export PYTHONPATH=/root/.local/share/remi-tools/blender-5.3.1; cd $S/wtArmory/tools/pictures/arcade; mkdir -p $S/bf/cheer
echo remi wanderer tin nettle mira bram ysa | tr ' ' '\n' | xargs -P 3 -I{} sh -c 'python3.13 -B bake.py {} '$S'/hb/cheer.json '$S'/bf/cheer clips=cheer 2>&1 | grep -E "rror|part"'; touch $S/bf/cheer.done
