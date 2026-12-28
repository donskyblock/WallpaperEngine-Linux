# Troubleshooting

Start with these two commands. They show what the app detected and what it thinks is playing:

```sh
wpectl env
wpectl status
```

## The wallpaper does not show up

- **KDE Plasma:** install the plugin under **Settings → Components**.
- **GNOME:** install the extension there, then log out and back in. It supports GNOME 45 to 49.
- **XFCE:** set the desktop background style to **None**.
- **Another wallpaper program:** quit `swww`, `hyprpaper`, `swaybg`, `mpvpaper` or anything similar. Two of them fight over the same place.
- **Something else:** try a different option under **Settings → Placement**.

## Everything is gone after a restart

The app has to run for wallpapers to come back. Add it to your autostart, as shown in [Start at login](desktops.md#start-at-login), and check that **Settings → Restore on login** is on.

## A video does not play

Your system may not have the codec. Install the FFmpeg build with full codec support from your distro, or RPM Fusion on Fedora. To check that it is the codec, try a WebM file.

## There is no sound

Wallpaper sound is off by default. Turn it on under **Settings → Playback**, press **Save** and apply the wallpaper again.

## The visualiser does not move

It needs `parec`. Install `pulseaudio-utils`, or `libpulse` on Arch, and play something. It listens to your default output, so check that is the one in use.

## It uses too much power

- Space sky is the heaviest element. Lower its **Render resolution** and **Frames per second**.
- For Steam scenes, lower **Settings → Scene FPS limit**.
- A video in 4K takes more work than one that matches your display.
- `wpectl stop` stops everything, which is handy before a game or on battery.

## Space sky stays dark

The first use of each detail level takes a moment to prepare. If it stays dark, your session may not have GPU rendering, which it needs.

## A Steam scene does not start

Look at **Settings → Components**. Scenes need both `linux-wallpaperengine` and Wallpaper Engine's assets. If both are found, try the scene in `linux-wallpaperengine` on its own. If it fails there too, it is a problem in the renderer.

## Community does not load

The app shows the last copy it had when it cannot reach the catalogue. Check that [the catalogue](https://wpe.donsb.xyz/catalog.json) opens in your browser, then press **Try again**.

## Commands say the app cannot be reached

`wpectl` needs a D-Bus session bus. That is there in a normal desktop session, but not over plain SSH or in a root shell.

## Report a problem

[Open an issue](https://github.com/donskyblock/WallpaperEngine-Linux/issues) with:

- what you did, what you expected and what happened
- your distribution, desktop and app version (`wpe-linux --version`)
- the output of `wpectl env`

To see the app's messages, quit it with `wpectl quit` and run `wpe-linux` in a terminal. Leave out your `settings.json`, because it can contain your Steam API key.
