# wpectl

`wpectl` controls the app from a terminal, a script or a keyboard shortcut. If the app is not running, it starts it in the background first.

## Commands

| Command | What it does |
| --- | --- |
| `wpectl set PATH` | Apply an image, a video or a wallpaper folder |
| `wpectl install ID` | Add a catalogue wallpaper to your library and apply it |
| `wpectl random` | Apply a random wallpaper from your library |
| `wpectl stop` | Stop wallpapers, on every display unless you name one |
| `wpectl restore` | Apply the last wallpapers again |
| `wpectl list` | List your displays, as JSON |
| `wpectl status` | Show what is playing where, as JSON |
| `wpectl env` | Show the detected desktop and how wallpapers are placed |
| `wpectl show` | Open the window |
| `wpectl quit` | Stop everything and quit the app |

## Pick a display

`set`, `install`, `random` and `stop` take `-o` with a display name from `wpectl list`:

```sh
wpectl set ~/Videos/loop.mp4 -o DP-1
wpectl random -o HDMI-A-1
wpectl random -o '*'
```

`'*'` means every display. Without `-o`, `stop` stops them all and the others use your main display.

## Install from the catalogue

Every wallpaper on [the website](https://wpe.donsb.xyz/wallpapers) shows its command. Official ones start with `wpe.`:

```sh
wpectl install wpe.quiet-snow
```

It waits until the download is finished and checked. If something goes wrong it prints the reason and exits with 1.

## Examples

A new wallpaper every hour, from a script or your compositor's startup:

```sh
while sleep 1h; do wpectl random; done
```

A different one for day and night, for example from a systemd user timer. Plain cron jobs cannot reach your desktop session:

```sh
if [ "$(date +%H)" -lt 18 ]; then
    wpectl set ~/Pictures/day.jpg
else
    wpectl set ~/Pictures/night.jpg
fi
```

Keyboard shortcuts for Hyprland, Niri and Sway are under [Start at login](desktops.md#start-at-login).

## D-Bus

`wpectl` is a small wrapper around a D-Bus service on the session bus, which you can call directly:

```sh
gdbus call --session --dest org.wpelinux.WallpaperEngine \
  --object-path /org/wpelinux/WallpaperEngine \
  --method org.wpelinux.WallpaperEngine1.Status
```

The methods are `SetWallpaper(path, type, output)`, `InstallCommunity(id, output)`, `Random(output)`, `Stop(output)`, `Restore()`, `Outputs()`, `Status()`, `Environment()`, `Show()` and `Quit()`. Pass an empty string for the type or display to use the default.
