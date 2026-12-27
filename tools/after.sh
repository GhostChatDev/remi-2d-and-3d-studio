S=/tmp/claude-0/s/105609512597/scratchpad; while pgrep -f "tools/build.js" >/dev/null; do sleep 2; done
sed -i 's/^g picture.*$/g moves \& g remi \& g picture \& wait; g eyes \& g duel \& g castle \& wait; g project; echo GTDONE/' $S/gtK.sh; bash $S/gtK.sh > $S/gtK.log 2>&1
