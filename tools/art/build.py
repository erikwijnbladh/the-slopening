"""blender -b -t 4 --factory-startup --python-exit-code 1 -P tools/art/build.py -- shop"""
import importlib
from pathlib import Path
import sys
import bpy

sys.path.insert(0,str(Path(__file__).resolve().parent))
bpy.ops.wm.read_factory_settings(use_empty=True)
names = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
for name in names or ["shop","vacuum","coast","finds","seaside","resort","inn","bird","miniatures"]:
    importlib.import_module(name).build()
