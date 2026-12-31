"""Runs a script of this folder in Blender's own Python, nothing to install.   blender -b --python-exit-code 1 --python blender.py -- viking.py out.glb"""
import os, runpy, sys
sys.argv = sys.argv[sys.argv.index('--') + 1:]
if not os.path.exists(sys.argv[0]): sys.argv[0] = os.path.join(os.path.dirname(os.path.abspath(__file__)), sys.argv[0])
runpy.run_path(sys.argv[0], run_name='__main__')
