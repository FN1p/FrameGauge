#!/usr/bin/env python3
"""Source checks; optional actual Godot import and test runs."""
import argparse, pathlib, re, subprocess, sys, shutil, tempfile, uuid, xml.etree.ElementTree as ET, os
root=pathlib.Path(__file__).resolve().parents[1]
addon=root/'addons/pft_benchmark'
parser=argparse.ArgumentParser(); parser.add_argument('--godot'); parser.add_argument('--gui', action='store_true', help='run graphical smoke tests (display required)'); parser.add_argument('--renderer', choices=['gl_compatibility','mobile','forward_plus'], default='gl_compatibility'); args=parser.parse_args()
if args.gui and not args.godot: parser.error('--gui requires --godot')
errors=[]
def check(ok,msg):
    if not ok: errors.append(msg)
for p in root.rglob('*'):
    if set(p.relative_to(root).parts) & {'.godot', '.git', 'verification', '__pycache__'}: continue
    if p.suffix not in ('.gd','.tscn','.godot','.cfg'): continue
    s=p.read_text(encoding='utf-8')
    for path in re.findall(r'res://[^"\s]+',s):
        check((root/path[6:]).exists(), f'{p.name}: missing {path}')
    if p.suffix=='.gd':
        for alias in re.findall(r'^const (\w+) = preload\(',s,re.M):
            check(alias.startswith('FG'), f'{p.name}: unprefixed script alias {alias}')
        names=re.findall(r'^(?:static )?func (\w+)\(',s,re.M)
        check(len(names)==len(set(names)), f'{p.name}: duplicate method')
        check('PFT / BENCHMARK' not in s and 'FREE  0.5.0' not in s, f'{p.name}: old visible brand')
metric=(addon/'metric_config.gd').read_text(encoding='utf-8'); runtime=(addon/'runtime.gd').read_text(encoding='utf-8')
ids=set(re.findall(r'^\s*"(\w+)": \["[^"\n]+", "[^"\n]*", [012]\]',metric,re.M))
check(len(ids)==25,'expected 25 metric IDs')
visibility=runtime.split('_metric_nodes = {',1)[1].split('}',1)[0]
check(ids==set(re.findall(r'"(\w+)":',visibility)),'runtime metric mapping mismatch')
check(set(re.findall(r'_wanted\("(\w+)"\)',runtime))<=ids,'unknown metric')
check('name="FrameGauge Free"' in (addon/'plugin.cfg').read_text(encoding='utf-8'),'plugin name')
version_match = re.search(r'^version="([^"\n]+)"', (addon/'plugin.cfg').read_text(encoding='utf-8'), re.M)
check(version_match is not None, 'plugin version')
if version_match:
    for script in ('runtime.gd', 'session_recorder.gd', 'settings_dock.gd'):
        check(version_match.group(1) in (addon/script).read_text(encoding='utf-8'), script + ': inconsistent version')
check('PFTBenchmark="*res://addons/pft_benchmark/runtime.gd"' in (root/'project.godot').read_text(encoding='utf-8'),'autoload compatibility')
check('user://pft_benchmark_appearance.cfg' in runtime,'local config compatibility')
check(not (root/'addons/framegauge').exists(), 'duplicate addon directory')
check('AUTO_TRANSLATE_MODE_DISABLED' in runtime, 'runtime English translation isolation')
check('AUTO_TRANSLATE_MODE_DISABLED' in (addon/'settings_dock.gd').read_text(encoding='utf-8'), 'dock English translation isolation')
check(not any(re.search(r'[\u0400-\u04ff]', p.read_text(encoding='utf-8')) for p in addon.glob('*.gd')), 'Cyrillic in addon source')
ET.parse(addon/'icon.svg')
if errors:
    print('\n'.join(errors)); sys.exit(1)
print('Source checks passed (NOT an engine parser).')
if args.godot:
    executable = pathlib.Path(args.godot).expanduser()
    godot = str(executable.resolve()) if executable.is_file() else shutil.which(args.godot)
    if not godot:
        sys.exit('Godot executable not found.')
    if os.name == 'nt' and not godot.lower().endswith('_console.exe'):
        console = pathlib.Path(godot).with_name(pathlib.Path(godot).stem + '_console.exe')
        if console.is_file(): godot = str(console)
    version = subprocess.run([godot, '--version'], capture_output=True, text=True, errors='replace', timeout=30)
    version_text = version.stdout.strip()
    print('Godot version: '+version_text, flush=True)
    if version.returncode or not re.match(r'^(?:4\.7\.2|4\.8)\.stable(?:\.|$)', version_text):
        sys.exit('Release gate requires stable Godot 4.7.2 or 4.8; select the console executable on Windows.')
    # Tests may modify project and user settings. Never run against the user's actual project.
    with tempfile.TemporaryDirectory(prefix='framegauge-test-') as tmp:
        isolated = pathlib.Path(tmp) / 'project'
        shutil.copytree(root, isolated, ignore=shutil.ignore_patterns('.godot', '.git', '__pycache__', 'verification'))
        project = isolated / 'project.godot'
        project.write_text(re.sub(r'^config/name=.*$', 'config/name="FrameGauge QA '+uuid.uuid4().hex+'"', project.read_text(encoding='utf-8'), flags=re.M), encoding='utf-8')
        def run(cmd, graphical=False):
            print('RUN: '+ ' '.join(cmd), flush=True)
            result=subprocess.run([godot, *([] if graphical else ['--headless']), '--path', str(isolated), *cmd], capture_output=True, text=True, errors='replace', timeout=180)
            output=result.stdout+'\n'+result.stderr
            print(output)
            if result.returncode or re.search(r'SCRIPT ERROR|Parse Error|Failed to load script|(?:^|\n)\s*ERROR:', output, re.I):
                sys.exit(1)
        run(['--editor','--import','--quit'])
        for p in sorted(isolated.rglob('*.gd')):
            if '.godot' in p.parts: continue
            run(['--check-only','--script','res://'+p.relative_to(isolated).as_posix()])
        for p in sorted((isolated/'tests').glob('test_*.gd')):
            run(['--script','res://tests/'+p.name])
        if args.gui:
            for smoke in ['gui_runtime_smoke', 'spike_results_smoke', 'workspace_dialog_smoke']:
                # Separate game user-data directory for every smoke scenario.
                project.write_text(re.sub(r'^config/name=.*$', 'config/name="FrameGauge QA '+uuid.uuid4().hex+'"', project.read_text(encoding='utf-8'), flags=re.M), encoding='utf-8')
                run(['--rendering-method',args.renderer,'--audio-driver','Dummy','--resolution','1100x700','res://tests/'+smoke+'.tscn'], graphical=True)
            for scene in ['demo/main.tscn','demo/scene_3d.tscn']:
                run(['--rendering-method',args.renderer,'--audio-driver','Dummy','--quit-after','180','res://'+scene], graphical=True)
    print('Requested engine checks passed; manual interaction, export, and performance checks remain required.')
else:
    print('Godot tests not run (no --godot specified).')
