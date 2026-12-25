#!/usr/bin/env python3
"""Static resource audit for Shadows of Sanctuary. Python 3, no dependencies.
Usage: python3 tools/check_project_assets.py [project_directory]
Exit code 1 when referenced local res:// files are missing.
"""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[1]).resolve()
if not (root / 'project.godot').is_file():
    print(f'ERROR: project.godot not found in {root}')
    sys.exit(2)

# Only literal resource references can be checked statically. Dynamic paths need runtime testing.
pattern = re.compile(r'res://([^"\'\s\)\],;]+)')
source_exts = {'.gd', '.tscn', '.tres', '.godot', '.cfg', '.gdshader', '.shader', '.material'}
refs = {}
scanned = 0
for source in root.rglob('*'):
    if not source.is_file() or source.suffix.lower() not in source_exts or '.godot' in source.parts:
        continue
    scanned += 1
    try:
        text = source.read_text(encoding='utf-8-sig')
    except UnicodeError:
        continue
    for match in pattern.finditer(text):
        target = match.group(1).rstrip('\\')
        # uid:// and generated or dynamic paths are intentionally not included.
        refs.setdefault(target, set()).add(str(source.relative_to(root)))

missing = []
for target, sources in sorted(refs.items()):
    if not (root / target).exists():
        missing.append((target, sources))
print(f'Scanned {scanned} text files; found {len(refs)} distinct literal res:// paths.')
print(f'Missing referenced resources: {len(missing)}')
for target, sources in missing:
    print(f'  MISSING res://{target} (referenced in {", ".join(sorted(sources)[:4])})')
print('Note: .import files do not replace the original PNG/GLB/audio files.')
print('Note: this check cannot validate dynamic paths, imports, scripts, Android plugins or game startup.')
sys.exit(1 if missing else 0)
