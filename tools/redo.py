import json,re
S='/tmp/claude-0/s/105609512597/scratchpad'
L='/root/.claude/projects/-home-user-remi-2d-and-3d-studio/94a35372-9807-5dfa-9bc6-e75661602a56.jsonl'
code=None
for line in open(L):
    if '"r1_wind' in line or 'r1_wind' in line:
        d=json.loads(line)
        for c in (d.get('message',{}).get('content') or []):
            if isinstance(c,dict) and c.get('type')=='tool_use' and 't_all if False' in c['input'].get('command','') and 'redo.py' not in c['input']['command']: code=c['input']['command']
py=code[code.index("t=open('steps.gd').read()"):code.index("+t_all if False else ''")]
py=py.replace("t=t[:-1].rstrip()+","NEW=t[:-1].rstrip()+",1)
ns={}
import os
os.chdir(S+'/wtP/starters/duel/game')
old=open('steps.gd').read()
tail=old[old.index('const ALL: Dictionary = {')+len('const ALL: Dictionary = {\n'):]
exec(py,ns)
open('steps.gd','w').write(ns['NEW']+tail)
