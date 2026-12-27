S=/tmp/claude-0/s/105609512597/scratchpad; cd $S/wtK
node web/remi/tools/build.js --out $S/pageK --work $S/pwK > $S/buildK.log 2>&1
sed -i 's/^g moves .*$/g project; echo GTDONE/' $S/gtK.sh; bash $S/gtK.sh > $S/gtK.log 2>&1
