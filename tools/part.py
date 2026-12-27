import re,sys
g=sys.argv[1]
t=open('game/foe_body.gd').read()
t=re.sub(r'"%s": \{"on": "[a-z_]+", "parts": \[.*?\]\},?\n(?=\t\t"|\}|\t\t\w)'%g,'"%s": {"on": "%s", "parts": []},\n'%(g,{'mantle':'trunk'}.get(g,g)),t,count=1,flags=re.S)
open('game/x_%s.gd'%g,'w').write(t)
