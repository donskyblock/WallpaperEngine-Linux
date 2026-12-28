# Changelog

Everything that changed in Wallpaper Engine for Linux, newest first. The app shows this file under
**Settings → What's new**, the website at [wpe.donsb.xyz/changelog](https://wpe.donsb.xyz/changelog),
and each release uses its section as the release notes.

## 0.3.1 — 2026-12-28

### Added

- **Wallpaper catalogue.** Community now opens on wallpapers you can install straight away: 12 official ones, plus anything the community shares.
- **Share your own.** Fill in a form on GitHub with links to your files. A bot checks the submission and a maintainer approves it. Your files stay on your own hosting.
- The same catalogue is on the website at [wpe.donsb.xyz/wallpapers](https://wpe.donsb.xyz/wallpapers).
- `wpectl install <id>` adds a catalogue wallpaper to your library and applies it.
- **What's new.** The app shows this list once after an update, and any time from Settings.
- My Library: sort by newest or name, drop files in to import them, and right-click to edit, open the folder or move a wallpaper to the bin.

### Improved

- New look for the whole app: modern controls, sidebar icons and clearer cards. KDE Plasma keeps its own style when the theme follows the desktop.
- Video and native wallpapers now have thumbnails in My Library.
- The bottom bar shows the title and preview of what is playing.
- Settings keeps Save and Revert in view while you have unsaved changes.
- Your own catalogue address still works, and is now shown next to the main catalogue.

### Fixed

- Particle elements started as one clump and fell as a line. They now fill the screen from the first frame.
- One bad entry in a catalogue no longer hides all the others.

## 0.3.0 — 2026-12-25

### Added

- **Space sky** background with a galaxy, nebulae, a star system and aurora, based on Java source from a Minecraft mod shared by @thekingofderp_ on Discord.
- New Creator elements: sound, date, countdown, analogue clock, month calendar, upcoming events, now playing, audio visualiser, system meter, shapes, gradients and particles.
- Script elements that run Python, Lua, Node or shell. They are not sandboxed, so each one needs your permission.
- Templates: Deep space, Calm clock, Music desk and Dashboard.
- Custom fonts, and `audio` and `system` data for JavaScript widgets.
- Dark theme by default, with light and follow-desktop options.
- Updates from GitHub releases, checked against their published checksums.

### Improved

- Creator gained undo and redo, snapping, resizing, keyboard shortcuts, and duplicate, hide, lock and rename for layers.

## 0.2.0 — 2026-11-21

Released as V1.

### Added

- First native version, written in C++20 and Qt 6. It replaces the earlier Tauri and React app.
- Import and play your own images and videos without Steam.
- Creator, for wallpapers made of images, videos, text, clocks and JavaScript widgets.
- Community catalogues, with every download checked against its size and SHA-256.
- `wpectl`, a tray icon, and wallpapers that come back at login.
- KDE Plasma and GNOME components for desktops that need them.
