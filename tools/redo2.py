import json,os
S='/tmp/claude-0/s/105609512597/scratchpad'
L='/root/.claude/projects/-home-user-remi-2d-and-3d-studio/94a35372-9807-5dfa-9bc6-e75661602a56.jsonl'
code=None
for line in open(L):
    if 'first it throws him back' in line:
        d=json.loads(line)
        for c in (d.get('message',{}).get('content') or []):
            if isinstance(c,dict) and c.get('type')=='tool_use' and 'def pose(line)' in c['input'].get('command','') and 'redo2' not in c['input']['command']: code=c['input']['command']
py=code[code.index("import re\ndef ed("):code.index("\nE\nsed -i 's/hurt_high")]
a="# first it throws him back\n				return {\"clip\": \"hurt_great\", \"phase\": \"stun\", \"t\": body.t / 26.0}\n			return"
assert py.count(a)==1
py=py.replace(a,a.replace('\n','\\n'))
os.chdir(S+'/wtP/starters/duel')
exec(compile(py,'x','exec'),{})
