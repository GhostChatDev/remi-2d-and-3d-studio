import json,os,subprocess,sys,tempfile
W='/tmp/claude-0/s/105609512597/scratchpad/wtArmory/'; r,out,px,turns,fps=sys.argv[1:6]
d=tempfile.mkdtemp(); json.dump({"do":"make","recipe":r,"to":out+".glb","sprite":out+".png","px":int(px),"turns":int(turns),"fps":int(fps),"desk":d,"roots":[]},open(d+"/in.json","w"))
q=subprocess.run(["python3.13","-B",W+"tools/godot/blender/job.py",d],env={**os.environ,"PYTHONPATH":"/root/.local/share/remi-tools/blender-5.3.1"},capture_output=True,text=True)
print((open(d+"/out.json").read() if os.path.exists(d+"/out.json") else "none")[:700]); print(q.stderr[-700:])
