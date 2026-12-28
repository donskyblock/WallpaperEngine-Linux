# Steam Workshop

You can bring in wallpapers from Wallpaper Engine on Steam. This part is optional, and everything else works without a Steam account.

## What you need

| To do this | You need |
| --- | --- |
| Browse the Workshop | A free Steam Web API key |
| Download from it | `steamcmd`, and a Steam account that owns Wallpaper Engine |
| Play Video items | Nothing else |
| Play Scene and Web items | [linux-wallpaperengine](https://github.com/Almamu/linux-wallpaperengine) and Wallpaper Engine's assets |

**Settings → Components** shows which of these the app can find.

## Set it up

1. Get a key from [Steam's key page](https://steamcommunity.com/dev/apikey) and paste it under **Settings → Steam**. Press **Save**.
2. Install `steamcmd` from your distro or the AUR.
3. Click **Sign in…** under **Settings → Steam**. Enter your Steam Guard code if it asks for one.

Your password goes straight to `steamcmd` and is not stored by the app. `steamcmd` keeps its own login for later downloads. The API key is saved in `~/.config/wpe-linux/settings.json`, which only your user can read.

## Scenes and web wallpapers

These are not images or videos. They need Wallpaper Engine's own files and a separate renderer:

1. Install `linux-wallpaperengine` from your distro or the AUR. Web wallpapers need a build with CEF support.
2. Install Wallpaper Engine in Steam, or press **Download** next to **Wallpaper Engine assets** in **Settings → Components** to fetch only the part that is needed.

Not every scene works. The renderer is a separate project, so report scenes that look wrong [there](https://github.com/Almamu/linux-wallpaperengine/issues).

## Items you already have

Items you subscribed to in Steam show up in **My Library**. If one is missing, press **Rescan**.
