#!/usr/bin/env python3
"""Validate the redistributable pack without downloading anything."""
import json
from pathlib import Path
import uuid
repo = Path(__file__).resolve().parent.parent
root = repo / 'Resources' / 'StarterPack'
scenes = json.loads((root / 'manifest.json').read_text())
assert len(scenes) >= 1, 'Expected at least one original starter scene'
assert len({s['id'] for s in scenes}) == len(scenes)
for scene in scenes:
    uuid.UUID(scene['id'])
    assert scene['attribution']['license'] == 'CC0-1.0'
    assert scene['duration'] > 0
    for field in ['movie', 'poster']:
        name = scene[field]
        assert Path(name).name == name and (root / name).stat().st_size > 0
    slug = Path(scene['movie']).stem
    keyframe = repo / 'scripts' / 'starter-pack' / 'keyframes' / f'{slug}.png'
    assert keyframe.is_file(), f'Missing keyframe for {slug}'
assert (root / 'LICENSE.txt').is_file()
print(f'Verified: {len(scenes)} original CC0 starter scenes, posters, IDs and provenance.')
for script in ['generate-alley.sh', 'generate-scenes.sh', 'animate-scenes.cpp', 'keyframes/prompts.txt']:
    assert (repo / 'scripts' / 'starter-pack' / script).is_file(), f'Missing {script}'
