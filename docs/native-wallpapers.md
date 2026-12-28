# Wallpaper format

A native wallpaper is a folder with a `wallpaper.json` and the files it uses. [Creator](creator.md) writes these for you. This page is for making them by hand or with a script.

## An example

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

Put it on your desktop with `wpectl set /path/to/the/folder`. The [official wallpapers](../catalog/official) are good examples to copy from.

## The document

| Field | Meaning |
| --- | --- |
| `format` | Always `wpe-native` |
| `version` | 1, 2 or 3. See below |
| `title` | Shown in the library. Required |
| `background` | Colour behind all layers |
| `layers` | Up to 64 layers, the bottom one first |
| `capabilities`, `dbusSources` | What [scripted widgets](scripted-widgets.md#capabilities) may read |

Use the lowest version that has what you need, so that older copies of the app can open the wallpaper:

| Version | Adds |
| --- | --- |
| 1 | `image`, `video`, `text` and `clock` layers |
| 2 | `widget` layers, and a `script` on any layer |
| 3 | `space`, `sound`, `shape`, `analogclock`, `countdown`, `calendar`, `agenda`, `nowplaying`, `visualizer`, `meter`, `particles` and `process` layers. Needs app version 0.3.0 |

## Layers

These fields work on every layer:

| Field | Meaning |
| --- | --- |
| `type` | One of the types above |
| `x`, `y`, `width`, `height` | Position and size as part of the screen, from 0 to 1 |
| `opacity` | From 0 to 1 |
| `source` | The file for media, calendars and scripts |
| `text` | Text, or the format of a clock |
| `color`, `background`, `accent` | Colours as `#rrggbb` or `#aarrggbb` |
| `fontSize`, `fontFile`, `fontFamily`, `bold`, `italic`, `align`, `letterSpacing`, `effect` | Text style |
| `radius`, `borderColor`, `borderWidth` | The box around the layer |
| `rotation`, `animation`, `animationSpeed`, `audioReact` | Motion |
| `name`, `hidden`, `locked` | For Creator |

Sizes such as `fontSize` and `radius` are for a display 1080 pixels high and scale with yours. `fontSize` goes from 1 to 512.

The easiest way to find the other settings of an element is to add it in Creator, change something, save, and look at the file.

## Files

Paths are relative to the folder. A file that is missing, uses `..`, or is a link to somewhere outside is refused. `wallpaper.json` can be 1 MiB.

Native wallpapers do not load QML or Steam assets, and they are not the same as Wallpaper Engine scenes.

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
**Community → ⋮ → Your own catalogue…**:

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
