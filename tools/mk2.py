# all things straight, without the CLI: mkthings.py <out> [names]
import json,os,subprocess,sys,tempfile
W='/tmp/claude-0/s/105609512597/scratchpad/wtArmory/'; out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for n in sys.argv[2:]:
    d=tempfile.mkdtemp(); json.dump({"do":"make","recipe":W+"things/%s.thing.json"%n,"to":out+"/%s.glb"%n,"sprite":out+"/%s.png"%n,"px":62,"turns":4,"fps":8,"desk":d,"roots":[]},open(d+"/in.json","w"))
    r=subprocess.run(["python3.13","-B",W+"tools/godot/blender/job.py",d],env={**os.environ,"PYTHONPATH":"/root/.local/share/remi-tools/blender-5.3.1"},capture_output=True,text=True)
    a=open(d+"/out.json").read() if os.path.exists(d+"/out.json") else r.stderr[-600:]; print(n,a[:420]); 
    if '"no"' in a: print(r.stderr[-900:])
