import json,os
import PIL.Image as I
S='/tmp/claude-0/s/105609512597/scratchpad/cmp/'
a=json.load(open(S+'pc_hero.json'));b=json.load(open(S+'page_hero.json'))
print('order same',list(a['clips'])==list(b['clips']),len(a['clips']))
for k in a:
    if a[k]!=b.get(k) and k!='clips':
        if isinstance(a[k],dict): print(k,[c for c in set(a[k])|set(b[k]) if a[k].get(c)!=b[k].get(c)][:12])
        else: print(k,str(a[k])[:160],'|',str(b.get(k))[:160])
x=I.open(S+'pc_hero.png').convert('RGBA');y=I.open(S+'page_hero.png').convert('RGBA');print(x.size,y.size)
bad={}
for c in a['clips']:
    for p in a['clips'][c]:
        for i,(f,g) in enumerate(zip(a['clips'][c][p],b['clips'][c][p])):
            F=x.crop((f[0],f[1],f[0]+f[2],f[1]+f[3]));G=y.crop((g[0],g[1],g[0]+g[2],g[1]+g[3]))
            if f[2:]!=g[2:] or F.tobytes()!=G.tobytes():
                n=-1 if F.size!=G.size else sum(p!=q for p,q in zip(F.getdata(),G.getdata()))
                bad.setdefault(c,[]).append((p,i,f[2:],g[2:],n))
print({c:(len(v),v[:4]) for c,v in bad.items()})
