# Getting started

Install the app, put your first wallpaper on the desktop, and make it come back at login.

## Install

```sh
curl -fsSL https://wpe.donsb.xyz/install | sh
```

The script does three things:

1. Installs the Qt 6 libraries the app needs with your package manager. It asks for your password through `sudo` or `doas`.
2. Downloads the latest [GitHub release](https://github.com/donskyblock/WallpaperEngine-Linux/releases) and checks its SHA-256.
3. Installs to `/usr/local`. If the prebuilt binary does not fit your system, it builds the same release from source, which takes a few minutes.

[Read the script](https://wpe.donsb.xyz/install) before you run it if you like. It is tested on these systems:

| System | What you get |
| --- | --- |
| Fedora 45 | Prebuilt binary |
| Arch Linux | Built from source |
| Ubuntu 26.04 | Built from source |
| Debian 13 | Built from source |

It also knows openSUSE's package manager, but that has not been tested. It does not work on NixOS or on image-based systems such as Silverblue. [Build it yourself](#build-it-yourself) there.

### Installer options

Put options after `sh -s --`:

```sh
curl -fsSL https://wpe.donsb.xyz/install | sh -s -- --source
```

| Option | What it does |
| --- | --- |
| `--source` | Builds from source even if the binary would work |
| `--prefix DIR` | Installs somewhere other than `/usr/local` |
| `--uninstall` | Removes the app and keeps your wallpapers and settings |

## Your first wallpaper

1. Open **Wallpaper Engine** from your application menu, or run `wpe-linux`. A short welcome shows which desktop it found. You can skip the Steam steps.
2. **Community** opens on the wallpaper catalogue. Click one, then **Add to library**, then **Apply wallpaper**.
3. To use your own image or video, open **My Library** and click **Import media…**, or drop the file on the window. Then click its card.

On KDE Plasma and GNOME, install the add-on under **Settings → Components** first. [Desktops](desktops.md) explains why.

Closing the window keeps your wallpaper running and leaves an icon in the tray. **Quit** in the tray menu stops it.

## Start it when you log in

The app restores your last wallpapers when it starts, so it only needs to run in the background:

```sh
wpe-linux --background
```

How you do that depends on your desktop. [Start at login](desktops.md#start-at-login) has a line to copy for each one.

## Update

The app checks GitHub for new releases and shows a button in the sidebar when there is one. Nothing is downloaded or installed until you click. You can turn the check off under **Settings → Updates**.

If the app was built from source or comes from a distro package, the button only tells you about the new version. Run the installer again to update a copy that the installer built.

## Uninstall

```sh
curl -fsSL https://wpe.donsb.xyz/install | sh -s -- --uninstall
```

This keeps your files. To remove those too, delete `~/.local/share/wpe-linux`, `~/.config/wpe-linux`, `~/.cache/wpe-linux` and `~/.local/state/wpe-linux`. The first one holds your wallpapers.

## Build it yourself

You need a C++20 compiler, CMake 3.21 or newer, Ninja, pkg-config and the Qt 6.4 or newer development packages for Base, Declarative, Multimedia and Shader Tools. Wayland compositors with layer-shell also need the Qt 6 build of layer-shell-qt, and X11 needs the XCB development package.

| Distribution | Layer-shell package |
| --- | --- |
| Arch Linux | `layer-shell-qt` |
| Fedora and Void Linux | `layer-shell-qt-devel` |
| Debian and Ubuntu | `liblayershellqtinterface-dev` |

```sh
git clone https://github.com/donskyblock/WallpaperEngine-Linux.git
cd WallpaperEngine-Linux
./build.sh
ctest --test-dir build --output-on-failure
sudo ./install.sh
```

Pass `-DCMAKE_INSTALL_PREFIX=/path` to `./build.sh` to install somewhere else. If your desktop does not use layer-shell and you do not have layer-shell-qt, add `-DWPE_REQUIRE_LAYER_SHELL=OFF`.
