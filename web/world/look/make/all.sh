#!/bin/bash
# make/all.sh [from]: builds everything in made/ from nothing. from: the first step to do again (get layers signs sky tree props rooms cars street pier light).
# Needs python3 with numpy, Pillow, shapely, scipy and bpy (Blender as a Python module, only a tool here: nothing of it goes into the game).
set -e; cd "$(dirname "$0")/.."; export PYTHONPATH="$PWD/make:$PYTHONPATH"; mkdir -p made raw shots; touch raw/.gdignore shots/.gdignore make/.gdignore
[ -f project.godot ] || cat >project.godot <<'END'
config_version=5
[application]
config/name="street"
config/features=PackedStringArray("4.7")
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
lights_and_shadows/directional_shadow/soft_shadow_filter_quality=3
lights_and_shadows/positional_shadow/soft_shadow_filter_quality=1
textures/vram_compression/import_s3tc_bptc=true
textures/vram_compression/import_etc2_astc=false
reflections/reflection_atlas/reflection_count=2
reflections/reflection_atlas/reflection_size=256
[importer_defaults]
texture={"compress/mode":2,"mipmaps/generate":true,"detect_3d/compress_to":0}
END
go=${1:-get}; on=0; step() { [ "$1" = "$go" ] && on=1; [ $on = 1 ]; }
step get && python3 make/get.py
step layers && python3 make/layers.py
step signs && python3 make/signs.py
step sky && python3 make/sky.py
step tree && python3 make/tree.py
step props && python3 make/props.py
step rooms && python3 make/rooms.py && python3 make/rooms.py pack
step cars && python3 make/car.py
step street && python3 make/street.py
step pier && python3 make/pier.py
if step light; then for j in "street day 24" "street night 40" "pier sunset 48"; do set -- $j; python3 make/light.py $1 $2 $3; python3 make/light_out.py $1 $2; done; fi
${GODOT:-godot} --headless --import
