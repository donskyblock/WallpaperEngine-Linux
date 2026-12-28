#!/usr/bin/env python3
"""Print a catalogue entry for a folder you are about to upload. Nothing is uploaded or contacted."""
import argparse
import json
from pathlib import Path
from urllib.parse import quote, urlsplit

from catalog import MAX_FILE, MAX_PROJECT, Problem, describe, native_assets

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('project', type=Path, help='a wallpaper folder from your library, or one image or video')
parser.add_argument('base_url', help='the HTTPS folder the files will be in')
parser.add_argument('--id', required=True, help='unique, for example alex.mountain-clock')
parser.add_argument('--author', required=True)
parser.add_argument('--license', required=True)
args = parser.parse_args()

url = urlsplit(args.base_url)
if url.scheme != 'https' or not url.netloc or url.username or url.query or url.fragment:
    parser.error('the base URL must be an HTTPS folder without credentials, query or fragment')
root = args.project.resolve()
try:
    if root.is_file():
        doc = dict(title=root.stem, file=root.name)
        kind, names, root = 'image' if root.suffix.lower() in ('.png', '.jpg', '.jpeg', '.webp', '.gif', '.bmp') else 'video', [root.name], root.parent
    elif (root / 'wallpaper.json').is_file():
        doc = json.loads((root / 'wallpaper.json').read_text())
        kind, names = 'native', ['wallpaper.json'] + native_assets(doc, community=False)
    else:
        doc = json.loads((root / 'project.json').read_text())
        kind, names = str(doc['type']).lower(), [doc['file']]
        if kind not in ('image', 'video'):
            parser.error('only native, image and video wallpapers can be in a catalogue')
    files = []
    for name in names:
        path = (root / name).resolve()
        if not path.is_relative_to(root) or not path.is_file():
            parser.error(f'missing or outside the folder: {name}')
        if not 0 < path.stat().st_size <= MAX_FILE:
            parser.error(f'empty or larger than 256 MiB: {name}')
        files.append(dict(path=name) | describe(path, args.base_url.rstrip('/') + '/' + quote(name, safe='/')))
except (OSError, KeyError, ValueError, Problem) as error:
    parser.error(str(error) or type(error).__name__)
if len(files) > 128 or sum(f['bytes'] for f in files) > MAX_PROJECT:
    parser.error('a wallpaper can have 128 files and 1 GiB')
entry = dict(id=args.id, title=doc['title'], author=args.author, license=args.license, type=kind, files=files)
if kind != 'native':
    entry['entry'] = files[0]['path']
print(json.dumps(entry, indent=2, ensure_ascii=False))
