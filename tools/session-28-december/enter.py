import pty,os,sys,time,select,tempfile
S='/tmp/claude-0/s/105609512597/scratchpad/'
def go(key):
    home=tempfile.mkdtemp(dir=S); pid,fd=pty.fork()
    if pid==0:
        os.environ['HOME']=home
        os.execvp('sh',['sh','-c','cat %swtCon/tools/connect.js | node - from=%senter.tgz no-godot cursor'%(S,S)])
    out=b'';sent=False;end=time.time()+40
    while time.time()<end:
        r,_,_=select.select([fd],[],[],1)
        if r:
            try: d=os.read(fd,4096)
            except OSError: break
            if not d: break
            out+=d
        if b'Enter:' in out and not sent: time.sleep(.3); os.write(fd,key); sent=True
    _,st=os.waitpid(pid,0); print(out.decode()); print('EXIT',os.waitstatus_to_exitcode(st),'made',os.path.exists(home+'/.cursor/mcp.json'),os.path.exists(home+'/.remi-studio')); print('-----')
go(b'\n'); go(b'no\n')
