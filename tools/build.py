"""Rebuild local desktop packages with the official Godot engine; never uploads."""
import argparse
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--godot', default=shutil.which('godot'))
parser.add_argument('--templates', type=pathlib.Path)
parser.add_argument('--mac', action='store_true')
args = parser.parse_args()
if not args.godot:
    parser.error('Pass --godot with the path to Godot 4.7.2.')
release = ROOT.parent / 'SteamRelease'
(release / 'windows').mkdir(parents=True, exist_ok=True)
preset = ROOT / 'export_presets.cfg'
original = preset.read_text()

def run(extra):
    result = subprocess.run([args.godot, '--headless', '--path', str(ROOT), *extra],
                            capture_output=True, text=True)
    print(result.stdout)
    print(result.stderr, file=sys.stderr)
    bad = any(term in result.stdout + result.stderr for term in
              ['SCRIPT ERROR:', 'Project export for preset', 'Cannot export project'])
    if result.returncode or bad:
        raise SystemExit(result.returncode or 1)

try:
    if args.templates:
        win = (args.templates / 'windows_release_x86_64.exe').resolve().as_posix()
        mac = (args.templates / 'macos.zip').resolve().as_posix()
        parts = original.split('[preset.1]')
        parts[0] = re.sub(r'custom_template/release="[^"]*"',
                          'custom_template/release="'+win+'"', parts[0])
        parts[1] = re.sub(r'custom_template/(debug|release)="[^"]*"',
                          lambda m: 'custom_template/'+m.group(1)+'="'+mac+'"', parts[1])
        preset.write_text('[preset.1]'.join(parts))
    run(['--editor', '--import', '--quit'])
    run(['--script', 'res://tests/smoke.gd', '--', '--smoke-test'])
    run(['--editor', '--export-release', 'Windows Desktop',
         str(release / 'windows' / 'SnowboundStation.exe')])
    if args.mac:
        run(['--editor', '--export-release', 'macOS',
             str(release / 'SnowboundStation-macOS.zip')])
finally:
    preset.write_text(original)
print('Local packages created. No upload or deployment was performed.')
