cd /tmp/claude-0/s/105609512597/scratchpad/wtArmory
for n in wanderer bram ysa; do timeout 200 python3 tools/pictures/people.py people/$n.json game=/tmp/claude-0/s/105609512597/scratchpad/pdraw faces=15000 glb=web/remi/godot3d/people/$n.glb clips=idle,run,jump,fall,land,dash,hurt,flung_down,sword_1,sword_2,sword_3,lift_light; done &
for n in mira wanderer bram ysa; do timeout 200 python3 tools/pictures/people.py people/$n.json game=/tmp/claude-0/s/105609512597/scratchpad/pdraw look=/tmp/claude-0/s/105609512597/scratchpad/pt/$n.png at=idle:0 px=900 ground=#e6f5de clips=idle; done &
wait; echo PEOPLEDONE
