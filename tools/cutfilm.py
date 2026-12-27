import glob,subprocess
from PIL import Image,ImageDraw,ImageFont
S='/tmp/claude-0/s/105609512597/scratchpad/'; F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',34); f2=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22)
R=[('vesper','break','VESPER','three blows thrown back, then the Last Word',1),('vesper','lean','VESPER','lean back, then strike',1),('vesper','rush','VESPER','dash of shadows',1),('vesper','cut','VESPER','light combo',1),
('rook','throw','ROOK','throw',1),('rook','ground','ROOK','ground punch',1),('rook','weave','ROOK','duck, then strike',1),('rook','draw','ROOK','draw cut',1),('rook','wheel','ROOK','wheel kick',1),('rook','sign','ROOK','thunder fan',1),('rook','fury','ROOK','Eye of the Storm',1)]
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','-','-c:v','libx264','-crf','19','-preset','veryfast','-pix_fmt','yuv420p','-movflags','+faststart',S+'out/35_new_moves.mp4'],stdin=subprocess.PIPE); n=0
for w,a,who,what,_ in R:
    fr=sorted(glob.glob(S+'gp_%s/fr/*_%s.png'%(w,a)))
    if a=='break': fr=fr[:]
    top={'wheel':60}.get(a,190)
    for f in fr:
        im=Image.open(f).convert('RGB').crop((190,top,830,top+360)).resize((1280,720),0); d=ImageDraw.Draw(im,'RGBA'); d.rectangle((0,640,1280,720),fill=(12,16,32,215)); d.text((36,658),who,font=F,fill=(255,197,102)); d.text((220,667),what,font=f2,fill=(240,240,232)); p.stdin.write(im.tobytes()); n+=1
    for _ in range(8): p.stdin.write(im.tobytes())
p.stdin.close(); p.wait(); print(n)
