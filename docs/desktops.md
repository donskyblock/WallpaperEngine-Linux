# Desktops

Each desktop has its own way to put something behind your windows. The app picks the right one for you.

## What is supported

| Desktop | How wallpapers are placed | Testing |
| --- | --- | --- |
| Hyprland, Niri, Sway, River, COSMIC, mango, labwc, Wayfire | The layer-shell background layer | Tested with headless Sway |
| XFCE, Cinnamon, MATE, LXQt and X11 window managers | An X11 desktop window | Tested with Openbox |
| KDE Plasma | A Plasma plugin for video, KWin for the rest | Needs testers |
| GNOME on Wayland | A GNOME Shell extension | Needs testers |

Run `wpectl env` to see what the app detected on yours.

If you use Plasma or GNOME, [tell us how it goes](https://github.com/donskyblock/WallpaperEngine-Linux/issues), including when it works.

## KDE Plasma

Open **Settings → Components** and install the **Plasma wallpaper plugin**. Videos then play as a normal Plasma wallpaper, so your desktop icons and widgets stay where they are.

Native, Scene and Web wallpapers run in a window that KWin keeps below everything else. That window can cover your desktop icons.

## GNOME

Open **Settings → Components**, install the **GNOME Shell extension**, then log out and back in once. The extension supports GNOME 45 to 49.

Still images use GNOME's own background setting, so they work without the extension and cover all displays.

## XFCE

Set the desktop background style to **None** in XFCE's desktop settings, or it can draw over animated wallpapers. Desktop icons may be covered.

## Other X11 window managers

i3, bspwm, Openbox, awesome and dwm work without setup. If a file manager draws your desktop, for example `pcmanfm --desktop`, turn that off.

## Start at login

The app needs to run in the background to restore your wallpapers.

### Hyprland

```ini
exec-once = wpe-linux --background
bind = SUPER, W, exec, wpectl random
```

### Niri

```text
spawn-at-startup "wpe-linux" "--background"

binds {
    Mod+W { spawn "wpectl" "random"; }
}
```

### Sway and i3

```text
exec wpe-linux --background
bindsym $mod+w exec wpectl random
```

### KDE Plasma, GNOME, XFCE and others

Desktops with an autostart setting read `~/.config/autostart`. Save this there as `wpe-linux.desktop`:

```ini
[Desktop Entry]
Type=Application
Name=Wallpaper Engine
Exec=wpe-linux --background
```

## Choose the placement yourself

If nothing shows up, or the wallpaper sits in front of your windows, try another option under **Settings → Placement**. **Wayland layer-shell** suits most Wayland compositors and **X11 desktop window** suits X11. Go back to **Automatic** if it does not help.
