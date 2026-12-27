from PIL import Image
import glob,sys
TOP={"drop":90,"air":60,"fury":180}
S='/tmp/claude-0/s/105609512597/scratchpad/ga2/side-action/fr_'; w=sys.argv[1]; acts=sys.argv[2].split(','); o=Image.new('RGB',(1920,len(acts)*270))
for j,a in enumerate(acts):
    f=sorted(glob.glob(S+w+'/*_%s.png'%a)); lo,hi=(float(v) for v in (sys.argv[3].split(':')[j].split('-') if len(sys.argv)>3 else (0.12,0.75)))
    for i in range(5): im=Image.open(f[min(int(len(f)*(lo+(hi-lo)*i/4)),len(f)-1)]).convert("RGB").crop((230,TOP.get(a,206),614,TOP.get(a,206)+270)); o.paste(im,(i*384,j*270))
o.save('/tmp/claude-0/s/105609512597/scratchpad/v.png')
