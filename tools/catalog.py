#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Maintain the wallpaper catalogue. Standard library only, Python 3.9+.

  catalog.py build                 write catalog/catalog.json from catalog/official and catalog/community
  catalog.py check                 fail if anything is invalid or catalog.json is out of date
  catalog.py links                 download every community file again and compare size and SHA-256
  catalog.py submission EVENT DIR  check a GitHub issue (used by the workflow); writes DIR/comment.md and,
                                   when it passes, DIR/entry.json

Nothing a creator links to is stored in this repository: entries hold links, sizes and hashes.
"""
import argparse
import datetime
import hashlib
import ipaddress
import json
import re
import socket
import sys
import urllib.error
import urllib.request
from pathlib import Path
from urllib.parse import quote, unquote, urljoin, urlsplit

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / 'catalog'
OUTPUT = CATALOG / 'catalog.json'
RAW = 'https://raw.githubusercontent.com/donskyblock/WallpaperEngine-Linux/main/catalog/official/'
THUMBS = 'https://wpe.donsb.xyz/thumb/'
MAX_FILE, MAX_PROJECT, MAX_PREVIEW = 256 << 20, 1 << 30, 2 << 20
IMAGES, VIDEOS = ('png', 'jpg', 'webp', 'gif'), ('mp4', 'webm', 'mkv')
LICENCES = ('CC0-1.0', 'CC-BY-4.0', 'CC-BY-SA-4.0', 'CC-BY-NC-4.0', 'CC-BY-NC-SA-4.0', 'MIT', 'GPL-3.0-or-later')
LAYERS = {'image', 'video', 'text', 'clock', 'widget', 'shape', 'analogclock', 'countdown', 'calendar', 'agenda',
          'nowplaying', 'visualizer', 'meter', 'particles', 'sound', 'process', 'space'}
ID = re.compile(r'[a-z0-9][a-z0-9-]{0,38}\.[a-z0-9][a-z0-9-]{0,48}')
HASH = re.compile(r'[0-9a-f]{64}')


class Problem(Exception):
    """Something the submitter or maintainer has to fix."""


# ---- validation -------------------------------------------------------------------------

def need(ok, message):
    if not ok:
        raise Problem(message)


def text(entry, key, limit, required=True):
    value = entry.get(key, '')
    need(isinstance(value, str) and len(value) <= limit, f'"{key}" must be text of at most {limit} characters.')
    need(value.strip() or not required, f'"{key}" is missing.')
    need(not re.search(r'[\x00-\x1f\x7f]', value), f'"{key}" contains control characters.')


def https(url):
    parts = urlsplit(url)
    return parts.scheme == 'https' and bool(parts.hostname) and not parts.username and not parts.password and len(url) <= 2000


def safe_path(path):
    return (isinstance(path, str) and 0 < len(path) <= 200 and not re.search(r'[\\:\x00-\x1f]', path) and not path.startswith('/')
            and all(part not in ('', '.', '..') for part in path.split('/')) and not path.split('/')[-1].startswith('.wpe-'))


def check_file(item, limit):
    need(isinstance(item, dict) and isinstance(item.get('url'), str) and https(item['url']), 'File links must be HTTPS without a username or password.')
    need(isinstance(item.get('bytes'), int) and 0 < item['bytes'] <= limit, f'{item["url"]} is empty or larger than {limit >> 20} MiB.')
    need(isinstance(item.get('sha256'), str) and HASH.fullmatch(item['sha256']), f'{item["url"]} has no valid SHA-256.')


def check_entry(entry):
    need(ID.fullmatch(entry.get('id', '')), f'Invalid id: {entry.get("id")!r}')
    text(entry, 'title', 60)
    text(entry, 'author', 60)
    text(entry, 'license', 40)
    text(entry, 'description', 300, required=False)
    if entry.get('homepage'):
        need(https(entry['homepage']), 'The homepage must be an HTTPS link.')
    tags = entry.get('tags', [])
    need(isinstance(tags, list) and len(tags) <= 6 and all(isinstance(t, str) and re.fullmatch(r'[a-z0-9][a-z0-9 -]{0,23}', t) for t in tags),
         'Use at most 6 tags of letters, digits, spaces and dashes.')
    need(re.fullmatch(r'\d{4}-\d\d-\d\d', entry.get('added', '')), '"added" must be a date.')
    need(entry.get('type') in ('native', 'image', 'video'), 'The type must be native, image or video.')
    files = entry.get('files')
    need(isinstance(files, list) and 0 < len(files) <= 128, 'A wallpaper needs between 1 and 128 files.')
    for item in files:
        check_file(item, MAX_FILE)
        need(safe_path(item.get('path')), f'Invalid file path: {item.get("path")!r}')
    paths = [f['path'] for f in files]
    need(len(set(paths)) == len(paths), 'Two files have the same path.')
    need(sum(f['bytes'] for f in files) <= MAX_PROJECT, 'The wallpaper is larger than 1 GiB.')
    if entry['type'] == 'native':
        need('wallpaper.json' in paths, 'A native wallpaper needs its wallpaper.json.')
    else:
        need(entry.get('entry') in paths and not {'wallpaper.json', 'project.json'} & set(paths), 'The entry file is missing.')
    need(isinstance(entry.get('preview'), dict), 'A preview image is missing.')
    check_file(entry['preview'], MAX_PREVIEW)


def native_assets(document, community):
    """Every file a native document refers to. The app does the full validation when it installs."""
    need(isinstance(document, dict) and document.get('format') == 'wpe-native' and document.get('version') in (1, 2, 3), 'wallpaper.json is not a native wallpaper this app can open.')
    layers = document.get('layers')
    need(isinstance(layers, list) and 0 < len(layers) <= 64 and all(isinstance(l, dict) for l in layers), 'wallpaper.json needs between 1 and 64 layers.')
    assets = []
    for layer in layers:
        kind = layer.get('type')
        need(kind in LAYERS, f'Unknown layer type: {kind!r}')
        need(not (community and kind == 'process'), 'Wallpapers with Python, Lua, Node or shell elements are not accepted here, because they run as unsandboxed programs. JavaScript widgets are fine.')
        for key in ('source', 'fontFile'):
            value = layer.get(key) or ''
            if key == 'source' and kind not in ('image', 'video', 'sound', 'process', 'calendar', 'agenda'):
                continue
            if not value:
                need(kind in ('calendar', 'agenda') or key == 'fontFile', f'A {kind} layer has no file.')
                continue
            need(safe_path(value), f'Invalid asset path in wallpaper.json: {value!r}')
            if value not in assets:
                assets.append(value)
    return assets


# ---- building ---------------------------------------------------------------------------

def describe(path, url):
    data = path.read_bytes()
    return dict(url=url, bytes=len(data), sha256=hashlib.sha256(data).hexdigest())


def official(folder):
    meta = json.loads((folder / 'entry.json').read_text())
    base = RAW + folder.name + '/'
    document = json.loads((folder / 'wallpaper.json').read_text())
    names = ['wallpaper.json'] + native_assets(document, community=False)
    files = [dict(path=name, **describe(folder / name, base + quote(name))) for name in names]
    return dict(id='wpe.' + folder.name, title=document['title'], **meta, type='native', source='official', files=files,
                preview=describe(folder / 'preview.jpg', base + 'preview.jpg'))


def build():
    entries = []
    for folder in sorted(p for p in (CATALOG / 'official').iterdir() if p.is_dir()):
        entries.append((folder, official(folder)))
    for path in sorted((CATALOG / 'community').glob('*.json')):
        entry = json.loads(path.read_text())
        need(path.stem == entry.get('id'), f'{path.name} must be named after its id.')
        need(not entry['id'].startswith('wpe.'), f'{path.name}: "wpe." ids are for official wallpapers.')
        entry['source'] = 'community'
        entries.append((path, entry))
    seen = set()
    for path, entry in entries:
        try:
            check_entry(entry)
            need(entry['id'] not in seen, 'This id is already used.')
        except Problem as problem:
            raise Problem(f'{path.relative_to(ROOT)}: {problem}') from None
        seen.add(entry['id'])
    need(len(entries) <= 2000, 'The app reads at most 2000 entries.')
    ordered = sorted((e for _, e in entries), key=lambda e: e['id'])
    ordered.sort(key=lambda e: e['added'], reverse=True)
    result = json.dumps(dict(version=1, name='Wallpaper Engine for Linux', thumbs=THUMBS, wallpapers=ordered), indent=1, ensure_ascii=False) + '\n'
    need(len(result.encode()) < 4 << 20, 'The app reads at most 4 MiB.')
    return result


# ---- fetching creators' links -------------------------------------------------------------

def public_host(url):
    need(https(url), f'Not an HTTPS link: {url[:200]}')
    try:
        found = {info[4][0] for info in socket.getaddrinfo(urlsplit(url).hostname, 443, proto=socket.IPPROTO_TCP)}
    except (OSError, UnicodeError):
        raise Problem(f'Cannot find the server for {url[:200]}') from None
    need(all(ipaddress.ip_address(a.split('%')[0]).is_global for a in found), f'{url[:200]} is not on the public internet.')


class Redirects(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, request, response, code, message, headers, target):
        public_host(target)
        return super().redirect_request(request, response, code, message, headers, target)


def fetch(url, limit, keep=False):
    """Returns (first bytes or everything, size, sha256) without ever holding a big file in memory."""
    public_host(url)
    host = urlsplit(url).hostname
    need(host not in ('cdn.discordapp.com', 'media.discordapp.net'), 'Discord attachment links stop working after a day. Please host the file somewhere permanent.')
    need(host not in ('drive.google.com', 'www.dropbox.com', 'mega.nz', 'imgur.com'), f'{host} links open a web page instead of the file. Please use a direct link.')
    digest, size, head = hashlib.sha256(), 0, bytearray()
    try:
        request = urllib.request.Request(url, headers={'User-Agent': 'wpe-linux-catalogue'})
        with urllib.request.build_opener(Redirects).open(request, timeout=30) as response:
            while chunk := response.read(1 << 20):
                size += len(chunk)
                need(size <= limit, f'{url[:200]} is larger than {limit >> 20} MiB.')
                digest.update(chunk)
                if keep or len(head) < 64:
                    head += chunk
    except Problem:
        raise
    except urllib.error.HTTPError as error:
        raise Problem(f'{url[:200]} answered with HTTP {error.code}.') from None
    except (OSError, ValueError) as error:
        raise Problem(f'Could not download {url[:200]} ({type(error).__name__}).') from None
    need(size, f'{url[:200]} is empty.')
    return bytes(head), size, digest.hexdigest()


def sniff(head):
    if head.startswith(b'\x89PNG\r\n\x1a\n'): return 'png'
    if head.startswith(b'\xff\xd8\xff'): return 'jpg'
    if head[:6] in (b'GIF87a', b'GIF89a'): return 'gif'
    if head[:4] == b'RIFF' and head[8:12] == b'WEBP': return 'webp'
    if head[4:8] == b'ftyp': return 'mp4'
    if head.startswith(b'\x1a\x45\xdf\xa3'): return 'webm' if b'webm' in head else 'mkv'
    return None


# ---- submissions ------------------------------------------------------------------------

def form(body):
    """GitHub issue forms arrive as '### Label' followed by the answer."""
    parts = re.split(r'^### +(.+?)\s*$', body.replace('\r\n', '\n'), flags=re.M)
    answers = {label.strip().lower(): value.strip() for label, value in zip(parts[1::2], parts[2::2])}
    return {k: '' if v == '_No response_' else v for k, v in answers.items()}


def slug(value):
    return re.sub(r'[^a-z0-9]+', '-', value.lower()).strip('-')[:48].strip('-')


def links(value):
    return [l.strip().strip('<>') for l in value.splitlines() if l.strip()]


def submission(issue):
    answers = form(issue.get('body') or '')
    login = issue['user']['login']
    title = answers.get('title', '')
    need(login.lower() != 'wpe', 'This name is reserved.')
    need(slug(title), 'The title needs some letters or digits.')
    given = links(answers.get('file links', ''))
    need(given, 'Add at least one file link.')
    need(len(given) <= 128, 'A wallpaper can have at most 128 files.')
    need('[x]' in answers.get('confirm', '').lower() and '[ ]' not in answers.get('confirm', ''), 'Please tick every box at the end of the form.')
    kind = {'image': 'image', 'video': 'video'}.get(answers.get('type', '').lower().split(' ')[0], 'native')
    need(answers.get('licence') in LICENCES, 'Pick a licence from the list.')
    entry = dict(id=f'{login.lower()}.{slug(title)}', title=title, author=answers.get('creator name') or login, license=answers['licence'],
                 description=' '.join(answers.get('description', '').split()), homepage=answers.get('homepage', ''),
                 tags=[t for t in (' '.join(t.lower().split()) for t in answers.get('tags', '').split(',')) if t],
                 added=datetime.date.today().isoformat(), type=kind)
    if not entry['homepage']:
        del entry['homepage']
    notes, files = [], []
    if kind == 'native':
        manifest = [u for u in given if unquote(urlsplit(u).path).endswith('/wallpaper.json')]
        need(len(manifest) == 1, 'A Creator wallpaper needs exactly one link ending in wallpaper.json.')
        raw, size, digest = fetch(manifest[0], 1 << 20, keep=True)
        try:
            document = json.loads(raw)
        except ValueError:
            raise Problem('wallpaper.json is not valid JSON.') from None
        files.append(dict(path='wallpaper.json', url=manifest[0], bytes=size, sha256=digest))
        others = {unquote(urlsplit(u).path).rsplit('/', 1)[-1]: u for u in given if u != manifest[0]}
        for asset in native_assets(document, community=True):
            # Files may sit next to wallpaper.json, or anywhere if their own link is given.
            url = others.get(asset.split('/')[-1]) or urljoin(manifest[0], quote(asset))
            _, size, digest = fetch(url, MAX_FILE)
            files.append(dict(path=asset, url=url, bytes=size, sha256=digest))
        scripts = sum('script' in layer for layer in document['layers'])
        if scripts:
            notes.append(f'Contains {scripts} JavaScript widget(s). They are sandboxed, but read them before approving.')
        if document.get('dbusSources'):
            notes.append('Reads D-Bus properties. Check which ones.')
    else:
        need(len(given) == 1, 'An image or video wallpaper is a single file, so give one link.')
        head, size, digest = fetch(given[0], MAX_FILE)
        found = sniff(head)
        need(found in (IMAGES if kind == 'image' else VIDEOS), f'That link is not {"an image" if kind == "image" else "a video"} the app can play. Make sure it points straight at the file.')
        name = f'{slug(title)}.{found}'
        files.append(dict(path=name, url=given[0], bytes=size, sha256=digest))
        entry['entry'] = name
    entry['files'] = files
    preview = links(answers.get('preview image', ''))
    if not preview and kind == 'image' and files[0]['bytes'] <= MAX_PREVIEW:
        preview = [files[0]['url']]
    need(len(preview) == 1, 'Add one link to a preview image (PNG, JPEG or WebP, at most 2 MiB).')
    head, size, digest = fetch(preview[0], MAX_PREVIEW)
    need(sniff(head) in ('png', 'jpg', 'webp'), 'The preview must be a PNG, JPEG or WebP image.')
    entry['preview'] = dict(url=preview[0], bytes=size, sha256=digest)
    check_entry(entry)
    path = CATALOG / 'community' / f'{entry["id"]}.json'
    if path.exists():
        entry['added'] = json.loads(path.read_text())['added']
        notes.append('This replaces the version already in the catalogue.')
    return entry, notes


def code(value):
    return '`' + re.sub(r'[`\r\n|]', ' ', str(value)) + '`'


def report(entry, notes):
    rows = '\n'.join(f'| {code(f["path"])} | {f["bytes"] / (1 << 20):.1f} MiB | {code(f["sha256"][:16])} | {code(f["url"])} |' for f in entry['files'] + [dict(entry['preview'], path='preview')])
    lines = ['**This passed the automatic checks.** A maintainer will look at it next.', '',
             f'It will be listed as {code(entry["title"])} by {code(entry["author"])}, licence {code(entry["license"])}, id {code(entry["id"])}.', '',
             '| File | Size | SHA-256 | Link |', '| --- | --- | --- | --- |', rows, '']
    lines += [f'- {n}' for n in notes]
    lines += ['', 'The files stay on your hosting. If you change them later, edit this issue or open a new one, because the app refuses files that no longer match.', '',
              '<sub>Maintainers: open the links, check the licence is believable, then add the `approved` label.</sub>', f'<!-- digest:{fingerprint(entry)} -->']
    return '\n'.join(lines)


def fingerprint(entry):
    return hashlib.sha256(json.dumps({k: v for k, v in entry.items() if k != 'added'}, sort_keys=True).encode()).hexdigest()


# ---- commands ---------------------------------------------------------------------------

def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest='command', required=True)
    for name in ('build', 'check', 'links'):
        commands.add_parser(name)
    sub = commands.add_parser('submission')
    sub.add_argument('event', type=Path)
    sub.add_argument('out', type=Path)
    args = parser.parse_args()
    try:
        if args.command == 'build':
            OUTPUT.write_text(build())
            print(f'{len(json.loads(OUTPUT.read_text())["wallpapers"])} wallpapers in {OUTPUT.relative_to(ROOT)}')
        elif args.command == 'check':
            need(OUTPUT.read_text() == build(), 'catalog.json is out of date. Run: python3 tools/catalog.py build')
            print('The catalogue is valid.')
        elif args.command == 'links':
            broken = 0
            for path in sorted((CATALOG / 'community').glob('*.json')):
                entry = json.loads(path.read_text())
                for item in entry['files'] + [entry['preview']]:
                    try:
                        _, size, digest = fetch(item['url'], MAX_FILE)
                        need((size, digest) == (item['bytes'], item['sha256']), f'{item["url"]} has changed.')
                    except Problem as problem:
                        broken += 1
                        print(f'{entry["id"]}: {problem}')
            need(not broken, f'{broken} link(s) need attention.')
            print('Every link still matches.')
        else:
            args.out.mkdir(parents=True, exist_ok=True)
            try:
                entry, notes = submission(json.loads(args.event.read_text())['issue'])
            except Problem as problem:
                (args.out / 'comment.md').write_text(f'**This needs a change before it can be listed.**\n\n{code(problem)}\n\nEdit the issue and the check runs again.\n')
                print(f'Rejected: {problem}')
                return
            (args.out / 'comment.md').write_text(report(entry, notes))
            (args.out / 'entry.json').write_text(json.dumps(entry, indent=2, ensure_ascii=False) + '\n')
            (args.out / 'digest').write_text(fingerprint(entry))
            print(f'Accepted: {entry["id"]}')
    except Problem as problem:
        sys.exit(f'Error: {problem}')


if __name__ == '__main__':
    main()
