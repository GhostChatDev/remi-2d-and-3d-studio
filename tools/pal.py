import sys,io
from PIL import Image
for f in sys.argv[1:]:
    r=Image.open(f).convert('RGBA'); c=r.getcolors(1<<20)
    if len(c)>256: print('too many',f); continue
    pal=[k for _,k in c]; idx={k:n for n,k in enumerate(pal)}
    p=Image.new('P',r.size); p.putdata([idx[k] for k in r.get_flattened_data()]); p.putpalette(sum([list(k[:3]) for k in pal],[]))
    p.save(f,'PNG',optimize=True,transparency=bytes(k[3] for k in pal))
    assert Image.open(f).convert('RGBA').tobytes()==r.tobytes(); print(f,'same pixels')
