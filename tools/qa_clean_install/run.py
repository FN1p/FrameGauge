"""Run after installing Godot 4.7.2, with a display (or xvfb-run on Linux)."""
from pathlib import Path
import tempfile, shutil, subprocess, sys, uuid, re
here=Path(__file__).resolve().parent
engine=str(Path(sys.argv[1]).resolve())
with tempfile.TemporaryDirectory(prefix='framegauge-clean-') as d:
 p=Path(d); (p/'addons').mkdir(); shutil.copytree(here.parents[1]/'addons/pft_benchmark',p/'addons/pft_benchmark')
 for a,b in [('runtime.gd.txt','test.gd'),('runtime.tscn.txt','test.tscn')]: shutil.copyfile(here/a,p/b)
 project=p/'project.godot'; project.write_text('config_version=5\n[application]\nconfig/name="FrameGauge QA '+uuid.uuid4().hex+'"\nrun/main_scene="res://test.tscn"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
 def run(*args):
  r=subprocess.run([engine,'--path',d,*args],capture_output=True,text=True,errors='replace',timeout=90); output=r.stdout+'\n'+r.stderr; print(output,flush=True)
  if r.returncode or re.search(r'(?m)^\s*(?:ERROR:|SCRIPT ERROR:|FAIL:)', output): raise SystemExit(1)
 run('--headless','--editor','--import','--quit')
 a=p/'addons/audit'; a.mkdir(); shutil.copyfile(here/'editor.gd.txt',a/'audit.gd'); shutil.copyfile(here/'plugin.cfg.txt',a/'plugin.cfg')
 project.write_text(project.read_text()+'\n[editor_plugins]\nenabled=PackedStringArray("res://addons/audit/plugin.cfg")\n')
 run('--headless','--editor')
 run('--audio-driver','Dummy','--resolution','800x600','res://test.tscn')
 print('Clean installation audit passed.')
