#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Offline tests for tools/catalog.py: creators' links are served from a dictionary."""
import hashlib
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tools'))
import catalog  # noqa: E402

PNG = b'\x89PNG\r\n\x1a\n' + b'x' * 100
MP4 = b'\x00\x00\x00\x18ftypmp42' + b'v' * 5000
CLOCK = {'format': 'wpe-native', 'version': 3, 'title': 'x', 'layers': [{'type': 'image', 'source': 'art/sky one.png'}, {'type': 'clock'}]}
WEB = {
    'https://a.example/loop.mp4': MP4, 'https://a.example/shot.png': PNG, 'https://a.example/page': b'<!doctype html>',
    'https://a.example/w/wallpaper.json': json.dumps(CLOCK).encode(), 'https://a.example/w/art/sky%20one.png': PNG,
    'https://a.example/evil/wallpaper.json': json.dumps(dict(CLOCK, layers=[{'type': 'process', 'source': 'x.sh'}])).encode(),
    'https://a.example/up/wallpaper.json': json.dumps(dict(CLOCK, layers=[{'type': 'image', 'source': '../../secret.png'}])).encode(),
}


def fake_fetch(url, limit, keep=False):
    catalog.need(catalog.https(url), 'Not an HTTPS link')
    catalog.need(url in WEB, f'{url} answered with HTTP 404.')
    data = WEB[url]
    catalog.need(len(data) <= limit, 'too large')
    return data, len(data), hashlib.sha256(data).hexdigest()


def issue(login='Some-One', **changes):
    answers = {'Title': 'Neon Rain', 'Creator name': '_No response_', 'Type': 'Video', 'File links': 'https://a.example/loop.mp4',
               'Preview image': 'https://a.example/shot.png', 'Description': 'Rain.\nMore rain.', 'Tags': 'Rain, neon city', 'Homepage': '_No response_',
               'Licence': 'CC-BY-4.0', 'Confirm': '- [X] I made this\n- [x] It is fine'}
    answers.update(changes)
    return {'user': {'login': login}, 'body': '\r\n\r\n'.join(f'### {k}\r\n\r\n{v}' for k, v in answers.items())}


@mock.patch.object(catalog, 'fetch', fake_fetch)
class Submissions(unittest.TestCase):
    def rejected(self, pattern, **changes):
        with self.assertRaisesRegex(catalog.Problem, pattern):
            catalog.submission(issue(**changes))

    def test_video(self):
        entry, _ = catalog.submission(issue())
        self.assertEqual((entry['id'], entry['author'], entry['entry']), ('some-one.neon-rain', 'Some-One', 'neon-rain.mp4'))
        self.assertEqual(entry['files'][0]['sha256'], hashlib.sha256(MP4).hexdigest())
        self.assertEqual((entry['description'], entry['tags']), ('Rain. More rain.', ['rain', 'neon city']))
        self.assertNotIn('homepage', entry)

    def test_native_finds_its_assets(self):
        entry, _ = catalog.submission(issue(**{'Type': 'Made in Creator (wallpaper.json)', 'File links': 'https://a.example/w/wallpaper.json'}))
        self.assertEqual([f['path'] for f in entry['files']], ['wallpaper.json', 'art/sky one.png'])
        self.assertEqual(entry['files'][1]['url'], 'https://a.example/w/art/sky%20one.png')

    def test_small_image_is_its_own_preview(self):
        entry, _ = catalog.submission(issue(**{'Type': 'Image', 'File links': 'https://a.example/shot.png', 'Preview image': '_No response_'}))
        self.assertEqual(entry['preview']['url'], entry['files'][0]['url'])

    def test_rejections(self):
        native = 'Made in Creator (wallpaper.json)'
        self.rejected('unsandboxed', **{'Type': native, 'File links': 'https://a.example/evil/wallpaper.json'})
        self.rejected('Invalid asset path', **{'Type': native, 'File links': 'https://a.example/up/wallpaper.json'})
        self.rejected('not a video', **{'File links': 'https://a.example/page'})
        self.rejected('not a video', **{'File links': 'https://a.example/shot.png'})
        self.rejected('HTTPS', **{'File links': 'http://a.example/loop.mp4'})
        self.rejected('404', **{'File links': 'https://a.example/gone.mp4'})
        self.rejected('preview', **{'Preview image': '_No response_'})
        self.rejected('tick every box', **{'Confirm': '- [X] a\n- [ ] b'})
        self.rejected('licence', **{'Licence': 'mine'})
        self.rejected('title', **{'Title': '???'})
        self.rejected('60 characters', **{'Title': 'a' * 61})
        self.rejected('reserved', login='WPE')

    def test_comment_cannot_forge_a_digest_or_ping_people(self):
        entry, notes = catalog.submission(issue(**{'Title': 'x @everyone `` <!-- digest:abc -->'}))
        lines = catalog.report(entry, notes).split('\n')
        self.assertEqual([l for l in lines if l.startswith('<!-- digest:')], [f'<!-- digest:{catalog.fingerprint(entry)} -->'])
        self.assertTrue(any('`x @everyone' in l for l in lines))


class Network(unittest.TestCase):
    def test_private_addresses_are_refused(self):
        for address in ('127.0.0.1', '10.0.0.8', '169.254.169.254', '::1'):
            with mock.patch('socket.getaddrinfo', return_value=[(0, 0, 0, '', (address, 443))]), self.assertRaisesRegex(catalog.Problem, 'public internet'):
                catalog.fetch('https://sneaky.example/a.png', 100)

    def test_hosts_that_never_work(self):
        with mock.patch.object(catalog, 'public_host'):
            for url in ('https://cdn.discordapp.com/attachments/1/2/a.png?ex=1', 'https://drive.google.com/file/d/x/view'):
                with self.assertRaises(catalog.Problem):
                    catalog.fetch(url, 100)


class Catalogue(unittest.TestCase):
    def test_repository_catalogue_is_current(self):
        self.assertEqual(catalog.OUTPUT.read_text(), catalog.build())

    def test_community_entries_are_checked(self):
        with mock.patch.object(catalog, 'fetch', fake_fetch):
            entry, _ = catalog.submission(issue())
        with tempfile.TemporaryDirectory() as d, mock.patch.object(catalog, 'CATALOG', Path(d)), mock.patch.object(catalog, 'ROOT', Path(d)):
            for name in ('official', 'community'):
                (Path(d) / name).mkdir()
            path = Path(d) / 'community' / f'{entry["id"]}.json'
            path.write_text(json.dumps(dict(entry, source='official')))
            self.assertEqual(json.loads(catalog.build())['wallpapers'][0]['source'], 'community')
            path.write_text(json.dumps(dict(entry, files=[dict(entry['files'][0], path='../x.mp4')], entry='../x.mp4')))
            with self.assertRaisesRegex(catalog.Problem, 'Invalid file path'):
                catalog.build()


if __name__ == '__main__':
    unittest.main()
