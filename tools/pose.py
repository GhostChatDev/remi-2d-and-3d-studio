import sys,re
p='/tmp/claude-0/s/105609512597/scratchpad/wtP/starters/duel/game/steps.gd';t=open(p).read()
for l in sys.stdin.read().split('\n'):
    if not l.strip(): continue
    k=re.match(r'\s*"(\w+)"',l).group(1)
    n=re.compile(r'^\t"%s": .*$'%k,re.M); assert len(n.findall(t))==1,(k,len(n.findall(t)))
    t=n.sub(lambda m:'\t'+l.strip(),t)
open(p,'w').write(t)
