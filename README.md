<div align="center">
 
<img src="data/wpe-linux.png" alt="Wallpaper Engine for Linux icon" width="128">
 
# Wallpaper Engine for Linux
 
**Animated desktop wallpapers, native on Linux.**
 
Use your own images and videos, build layered wallpapers with clocks and widgets,<br>
or bring in compatible Steam Workshop wallpapers.
 
![C++20](https://img.shields.io/badge/C%2B%2B-20-00599C?logo=cplusplus&logoColor=white)
![Qt 6.4+](https://img.shields.io/badge/Qt-6.4%2B-41CD52?logo=qt&logoColor=white)
![Wayland and X11](https://img.shields.io/badge/Wayland%20%7C%20X11-supported-FFBC00?logo=linux&logoColor=black)
[![Licence: GPL-3.0-or-later](https://img.shields.io/badge/licence-GPL--3.0--or--later-blue)](LICENSE)
 
[Website](https://wpe.donsb.xyz) · [Docs](https://wpe.donsb.xyz/docs) · [Features](#-features) · [Installation](#-installation) · [Quick start](#-quick-start) · [Compatibility](#-desktop-compatibility) · [Catalogue](#-catalogue) · [Contributing](#-contributing) · [Attributions](#-attributions)
 
</div>
 
---
 
## ✨ Features
 
| | |
| --- | --- |
| 🖼️ **My Library** | Import local media and apply wallpapers to the selected display, where your desktop supports it. |
| 🎨 **Creator** | Layer [media, clocks, calendars, now playing, audio visualisers, system meters, effects and code](docs/elements.md), with templates, drag and resize, and undo. |
| 🌌 **Space sky** | A built-in night sky element with aurora, simulated in C++ and drawn with shaders. |
| 🧩 **Scripted widgets** | Write your own in [sandboxed JavaScript](docs/scripted-widgets.md). |
| 🌍 **Community** | Install official and community-made wallpapers with one click. |
| 🛠️ **Workshop** | Browse and download compatible Steam Workshop items. |
| ⌨️ **`wpectl`** | Switch wallpapers from a terminal, script or keyboard shortcut. |
| 🔄 **Updates** | Delivered through GitHub releases and installed only when you ask. |
 
> [!NOTE]
> Local media, Creator and Community all work without Steam.
 
## 📦 Installation
 
```sh
curl -fsSL https://wpe.donsb.xyz/install | sh
```
 
The script installs the Qt 6 libraries with your package manager, downloads the latest release, checks its SHA-256 and installs to `/usr/local`. If the prebuilt binary does not fit your system it builds the same release from source. [Read it first](site/public/install.sh) if you like. Tested on Fedora 45, Arch Linux, Ubuntu 26.04 and Debian 13. To remove the app, run the same command with `| sh -s -- --uninstall`.
 
### Build it yourself
 
Build with a C++20 compiler, CMake 3.21+, Ninja, pkg-config and Qt 6.4+ development packages, including Qt Base, Declarative and Multimedia. Install the Qt Wayland runtime for Wayland sessions and the XCB development package for X11 wallpaper placement.
 
For Wayland compositors that use layer-shell, install the **Qt 6** build of layer-shell-qt.
 
| Distribution | Layer-shell development package |
| --- | --- |
| Arch Linux | `layer-shell-qt` |
| Fedora and Void Linux | `layer-shell-qt-devel` |
| Debian and Ubuntu, where packaged | `liblayershellqtinterface-dev` |
 
```sh
git clone https://github.com/donskyblock/WallpaperEngine-Linux.git
cd WallpaperEngine-Linux
./build.sh
ctest --test-dir build --output-on-failure
sudo ./install.sh
```
 
The default install prefix is `/usr/local`. Pass `-DCMAKE_INSTALL_PREFIX=/path` to `./build.sh` to use a different prefix. Set `WPE_BUILD_DIR` for both scripts to use a different build directory. If your desktop uses another placement backend and layer-shell-qt is unavailable, configure with `./build.sh -DWPE_REQUIRE_LAYER_SHELL=OFF`.
 
Workshop browsing uses a Steam Web API key, downloads use `steamcmd`, and Scene and Web wallpapers use [linux-wallpaperengine](https://github.com/Almamu/linux-wallpaperengine). Web wallpapers require a renderer build with CEF support.
 
## 🚀 Quick start
 
1. Launch **Wallpaper Engine** from your application menu or run `wpe-linux`.
2. Open **My Library → Import media** and choose an image or video.
3. Select the wallpaper and a display, then click **Apply**. To build your own wallpaper, open **Creator** and save your project to the library.
 
Closing the window hides the app to the tray. **Quit** stops the app's wallpaper players. To restore your last wallpapers at login, add `wpe-linux --background` to your desktop or compositor's autostart.
 
```sh
wpectl list
wpectl set "$HOME/Videos/loop.mp4" -o DP-1
wpectl random
wpectl status
wpectl stop
```
 
Use a connector name from `wpectl list` in place of `DP-1`. Run `wpectl env` to see which desktop and placement strategy the app detected.

The [docs](https://wpe.donsb.xyz/docs) cover [every page of the app](docs/using-the-app.md), [`wpectl`](docs/wpectl.md), [Creator](docs/creator.md), [Steam Workshop setup](docs/steam-workshop.md) and [troubleshooting](docs/troubleshooting.md).
 
## 💻 Desktop compatibility
 
| Session | Wallpaper placement |
| --- | --- |
| Wayland with layer-shell, including Hyprland, Niri, Sway, River and COSMIC | The bundled host places images, videos and native projects on the desktop. Scene and Web wallpapers use the external renderer. |
| KDE Plasma | Uses Plasma's native image settings, the bundled wallpaper plugin for video and KWin window placement for Scene and Web wallpapers. |
| GNOME on Wayland | Uses the desktop background setting for images and the bundled Shell extension for live wallpaper placement. The image setting applies across displays. |
| X11, including XFCE, Cinnamon, MATE and EWMH window managers | Uses desktop settings where available and X11 desktop windows for live wallpapers. |
 
[Desktops](docs/desktops.md) has the setup and autostart lines for each one. On Plasma, install the wallpaper plugin from **Settings → Components**. On GNOME Wayland, install the Shell extension from the same panel and sign out and back in.
 
Layer-shell placement has been exercised with headless Sway and X11 placement with Openbox on Xvfb. Video playback depends on the Qt Multimedia backend. GNOME Shell and Plasma integrations still need verification in real desktop sessions.
 
## 🌍 Catalogue
 
**Community** in the app and [wpe.donsb.xyz/wallpapers](https://wpe.donsb.xyz/wallpapers) show the same catalogue: official wallpapers made for this project, and wallpapers shared by the community. Open one, click **Add to library**, then **Apply wallpaper**. From a terminal:
 
```sh
wpectl install wpe.quiet-snow
```
 
The app checks the size and SHA-256 of every file before it reaches your library.
 
### Share a wallpaper
 
1. Put your files somewhere with direct HTTPS links that last, such as a GitHub repository or release, or your own site. The catalogue only stores links, so your files stay on your own hosting.
2. Fill in the [Share a wallpaper](https://github.com/donskyblock/WallpaperEngine-Linux/issues/new?template=wallpaper.yml) form. The files are checked, and the issue tells you if something needs fixing.
3. A maintainer looks at it and approves it. It then shows up in the app and on the website.
 
Share only what you made or what its licence lets you share. Wallpapers with Python, Lua, Node or shell elements are not accepted, because those run outside the sandbox.
 
### Use another catalogue
 
Under **Community → ⋮ → Your own catalogue**, add the HTTPS address of any catalogue JSON file. Its wallpapers appear next to the main ones, marked as yours. Nobody from this project has checked them. To publish one, see the [catalogue format](docs/native-wallpapers.md#catalogue-format).
 
## 🤝 Contributing
 
Bug reports, compositor testing, fixes and documentation improvements are welcome. For a wallpaper you want to share, use the [Share a wallpaper](#share-a-wallpaper) steps.
 
- [Report a bug or propose a change](https://github.com/donskyblock/WallpaperEngine-Linux/issues).
- [Read the contribution guide](CONTRIBUTING.md) for the development workflow and what to include in a pull request.
- [Explore the native wallpaper format](docs/native-wallpapers.md) and the [widget API](docs/scripted-widgets.md).
 
## 🏷️ Releasing an update
 
The in-app updater reads the latest GitHub release. Bump `VERSION` in `CMakeLists.txt`, run `./release-maker.sh`, and attach all three files from `release/` to a new release. The version is read from the archive name, so the tag can be anything. Build on the oldest system you want to support: the updater refuses a build whose libraries do not load.
 
## 💜 Attributions
 
| Who | Contribution |
| --- | --- |
| **@thekingofderp_** (Discord) | Wrote the original Java source for the sky widget, which was then translated to C++ and built into the **Space sky** element. |
 
## 📄 Licence
 
Wallpaper Engine for Linux is licensed under [GPL-3.0-or-later](LICENSE). See [NOTICE](NOTICE) for copyright information.
 
