#!/usr/bin/env python3
"""Validate the redistributable pack without downloading anything."""
import json
from pathlib import Path
import uuid
root = Path(__file__).resolve().parent.parent / 'Resources' / 'StarterPack'
scenes = json.loads((root / 'manifest.json').read_text())
assert len(scenes) == 3, 'Expected three original starter scenes'
assert len({s['id'] for s in scenes}) == len(scenes)
for scene in scenes:
    uuid.UUID(scene['id'])
    assert scene['attribution']['license'] == 'CC0-1.0'
    assert scene['duration'] == 6
    for field in ['movie', 'poster']:
        name = scene[field]
        assert Path(name).name == name and (root / name).stat().st_size > 0
assert (root / 'LICENSE.txt').is_file()
assert (root.parent.parent / 'scripts/GenerateStarterPack.swift').is_file()
print('Verified: three original CC0 starter scenes, posters, IDs and provenance.')
