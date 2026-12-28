# Using the app

What each page does, how displays work, and what the settings change.

## Community

The wallpaper catalogue: official wallpapers made for this project, and ones people have shared. Search by name, creator or tag, or filter by type.

Click a wallpaper to see its licence, size and description. **Add to library** downloads it and checks every file. **Apply wallpaper** puts it on the display chosen in the bottom bar.

The **⋮** menu reloads the catalogue, opens it on the website, and adds [your own catalogue](sharing.md#use-another-catalogue).

## My Library

Everything you have added. Click a card to apply it, or right-click for more:

- **Edit in Creator**, for native wallpapers
- **Open folder**
- **Move to bin…**, which you can undo from your file manager

Add your own files with **Import media…** or by dropping them on the window. The app makes a copy, so you can move or delete the original.

| Type | Formats |
| --- | --- |
| Images | PNG, JPEG, WebP, GIF, BMP, AVIF |
| Videos | MP4, WebM, MKV, MOV, M4V, AVI |

What plays depends on the image and video codecs installed on your system.

## Creator

Build a wallpaper from layers. It has [a guide of its own](creator.md).

## Steam Workshop

Optional. Browse and download Wallpaper Engine items from Steam. See [Steam Workshop](steam-workshop.md).

## Displays

The bottom bar shows what is playing. Use **Display** to pick where the next wallpaper goes: one display, or all of them. The buttons next to it stop the wallpaper or play a random one from your library.

On GNOME, a still image always covers every display, because GNOME has one background setting for all of them.

## Settings

| Setting | What it does |
| --- | --- |
| Theme | Dark, light, or the same as your desktop |
| Updates | Look for a new version, install it, or read what changed |
| Placement | How wallpapers get behind your windows. Leave it on **Automatic** unless they do not show up |
| Steam | Web API key and account for the Workshop |
| Download folder | Where your library lives |
| Audio | Sound from wallpapers, off by default |
| Scene FPS limit | For Steam Scene and Web wallpapers. Lower uses less power |
| Restore on login | Bring back the last wallpapers when the app starts |
| Components | Which optional parts are installed, with buttons to add the missing ones |

The Steam, folder, playback and placement settings take effect when you press **Save**.

## Keyboard shortcuts

| Keys | Action |
| --- | --- |
| `Ctrl+1` to `Ctrl+5` | Community, My Library, Creator, Steam Workshop, Settings |
| `Ctrl+F` | Search the current page |

Creator has [more of its own](creator.md#keyboard-shortcuts). To switch wallpapers from anywhere, bind [`wpectl`](wpectl.md) to a key.

## Where files are kept

| Path | Contents |
| --- | --- |
| `~/.local/share/wpe-linux/wallpapers` | Your library, unless you chose another folder |
| `~/.config/wpe-linux` | Settings |
| `~/.cache/wpe-linux` | Thumbnails, the last copy of the catalogue and the baked Space sky. Safe to delete |
| `~/.local/state/wpe-linux` | Which wallpaper was on which display |

`~/.config/wpe-linux/settings.json` contains your Steam API key if you added one, so do not post it in a bug report.
