# Independent wallpapers

Steam, a Steam API key, Wallpaper Engine assets and linux-wallpaperengine are **optional**.
Use **My Library → Import media** for images/videos, **Creator** for layered native
wallpapers, or **Community** for the wallpaper catalogue. Media is copied into
`<download_dir>/local/<uuid>/`, so moving the original file will not break playback.
Existing Workshop content remains supported through its existing renderer.

## Creator and player

Add image, video, text and clock layers, select a layer, drag to position, and adjust
its relative position, size, opacity, font and colour. Layers are drawn bottom to top;
Raise moves a selected layer toward the front. Clock text uses Qt date/time formats
(e.g. `hh:mm`, `dddd, d MMMM`). Save to library, then Apply to the selected output.
Open `wallpaper.json` to edit an existing project; saving makes a new library copy.
The folder button opens the saved project for sharing. Share the entire folder.

The bundled Qt host plays native projects and uses the **same NativeCanvas component**
as the editor preview. Existing video playback is reused for plain videos. Native
projects do not go through linux-wallpaperengine and do not load Steam assets.
Version 2 adds custom JavaScript widgets, read-only D-Bus/MPRIS data, and pointer
animations. See [scripted widgets](scripted-widgets.md) for the API and examples.
Wallpaper Engine scene compatibility and third-party QML plugins are not implemented.
Clock widgets update once per second.

`wallpaper.json` is a data-only document:

```json
{
  "format": "wpe-native",
  "version": 1,
  "title": "Mountain clock",
  "background": "#101820",
  "layers": [
    {"type": "image", "source": "mountain.jpg", "x": 0, "y": 0, "width": 1, "height": 1},
    {"type": "clock", "text": "hh:mm", "x": 0.2, "y": 0.2, "width": 0.6, "height": 0.2,
     "fontSize": 96, "color": "#ffffff", "opacity": 0.9}
  ]
}
```

Coordinates, dimensions and opacity are fractions from 0 to 1. Font sizes use a
1080-pixel reference display height. Assets must be local relative paths inside the
project; missing assets, traversal and symlinks outside the project are rejected.
Both versions permit up to 64 layers and a 1 MiB manifest. Version 1 remains
data-only; version 2 supports the constrained JavaScript widget API. No custom QML
is loaded.

## Catalogue format

[`catalog/catalog.json`](../catalog/catalog.json) is the catalogue the app and the website
use. `tools/catalog.py build` generates it from:

- `catalog/official/<name>/`: wallpapers made for this project. Their files are in this
  repository and served by GitHub.
- `catalog/community/<id>.json`: one entry per shared wallpaper. Only links, sizes and
  SHA-256 hashes. The files stay with their creators.

`tools/catalog.py check` validates everything, and `tools/catalog.py links` downloads every
community file again to find links that died or changed. GitHub Actions runs the first on
each change and the second every week. The app loads `https://wpe.donsb.xyz/catalog.json`,
which mirrors the file on `main`.

You can publish a catalogue of your own in the same format and load it under
**Community → ⋮ → Your own catalogue**:

```json
{
  "version": 1,
  "wallpapers": [{
    "id": "creator.mountain-clock",
    "title": "Mountain clock",
    "author": "Creator",
    "license": "CC-BY-4.0",
    "description": "A mountain photo and clock.",
    "type": "native",
    "files": [
      {"path": "wallpaper.json", "url": "https://cdn.example/mountain/wallpaper.json",
       "bytes": 123, "sha256": "REPLACE_WITH_64_HEX_DIGITS"},
      {"path": "mountain.jpg", "url": "https://cdn.example/mountain/mountain.jpg",
       "bytes": 456, "sha256": "REPLACE_WITH_64_HEX_DIGITS"}
    ]
  }]
}
```

The example sizes and hashes are placeholders. For an image or video, set `type` to
`image` or `video` and `entry` to its file name, and include that file in `files`. Native
entries need `wallpaper.json` and every file it uses. `description`, `tags`, `homepage` and
`preview` (an object with `url`, `bytes` and `sha256`, at most 2 MiB) are optional.

This prints a real entry for a folder you are about to upload, ready for `wallpapers`:

```sh
python3 tools/catalog-entry.py PROJECT_DIR HTTPS_BASE_URL --id creator.name --author NAME --license LICENSE
```

Downloads need HTTPS. A catalogue can be 4 MiB with 2000 entries, a wallpaper 128 files and
1 GiB, and a file 256 MiB. Files download one at a time and each must match its size and
SHA-256. A wallpaper is checked in a temporary folder and moved into the library only when
everything is right, so a failed install leaves nothing behind. An entry with a mistake is
skipped and the others still show. Hashes prove a file is the one the catalogue lists. They
do not prove that a catalogue you added yourself is trustworthy.

## Validation status

Core tests cover catalog installation and hash-mismatch cleanup using a simulated
network, portable imports, native save/open/resave, classification,
path traversal/symlink rejection, failed-save cleanup and Steam-free onboarding.
An offscreen UI test adds image/clock layers, checks rendered image pixels, saves
and reopens the portable project.
Real compositor placement, audio/video backend behaviour and live CDN installations
must also be checked on the target desktop; headless checks cannot prove those.
