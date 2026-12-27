S=/tmp/claude-0/s/105609512597/scratchpad
s() { (cd $S/$1; timeout 50 godot --headless -s anime/see.gd -- bodies=$2 shots=$3 k=3 w=$4 h=$5 out=$S/sf_$6.png 2>&1 | grep -E "PROBLEM|ERROR|Error" | sort | uniq -c | head -8); }
s q_side-action sa_foe idle:4,walk_f:10,hook:16,hook:29,hit_mid:3,ko:12 116 120 1 &
s q_castle ca_foe idle:4,walk_f:10,hook:16,hook:29,hit_mid:3,ko:12 116 120 2 &
s q_castle ca_flyer idle:2,idle:8,flying_kick:20,flying_kick:40,hit_mid:2,dizzy:4 116 120 3 & wait
s q_run-shoot rs_foe,rs_stove idle:4,walk_f:10,hit_mid:3,launched:8,dizzy:10,ko:12 116 120 4 &
s q_run-shoot rs_flyer idle:2,idle:8,projectile:20,projectile:31,hit_mid:2,ko:8 116 120 5 &
s q_run-shoot rs_boiler idle:4,walk_f:12,overhead:25,overhead:46,projectile:42,super_pose:41 216 230 6 & wait
