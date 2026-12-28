# Elements

Everything you can add in [Creator](creator.md), and what each one needs.

| Element | Notes |
| --- | --- |
| Space sky | A live galaxy, planets and aurora. [More below](#space-sky) |
| Image or GIF | Copied into the wallpaper. Fill, fit, stretch or tile |
| Video | Copied into the wallpaper. Always loops, with an adjustable speed |
| Sound | MP3, OGG, Opus, FLAC, WAV or M4A. Plays only when **Audio** is on in Settings |
| Text | Your own TTF or OTF font, outline or shadow, spacing and alignment |
| Digital clock, Date | See [clock formats](creator.md#clock-formats) |
| Analogue clock | Pick the colours |
| Countdown | Counts to a date and time you set |
| Month calendar | Can show events from an `.ics` file |
| Upcoming events | The next events from an `.ics` file |
| Now playing | Title, artist, album art and progress from any player that supports MPRIS, which most do |
| Audio visualiser | Bars, mirror, wave or radial. Needs `parec` |
| System meter | CPU, memory, disk, battery, download or upload, as a bar or a ring |
| Rectangle, Gradient overlay | Solid, gradient or ellipse |
| Particles | Snow, rain or bubbles |
| JavaScript widget | Your own code, sandboxed. See [scripted widgets](scripted-widgets.md) |
| Python, Lua, Node or shell | Your own program, not sandboxed. [More below](#python-lua-node-and-shell) |

## Audio

The visualiser and **React to bass** listen to whatever your computer is playing. They need `parec`, which comes with `pulseaudio-utils`, or `libpulse` on Arch. It works with PipeWire. The installer adds it for you.

## Calendars

Export a calendar as `.ics` from your calendar app and choose it in the element's settings. The wallpaper keeps its own copy, so choose the file again when your calendar changes.

Daily, weekly, monthly and yearly repeats work. Exceptions and rules such as "second Tuesday" do not.

## Space sky

A galaxy, nebulae, a star system and an aurora, worked out in C++ and drawn by shaders. It is based on the sky from a Minecraft mod by @thekingofderp_ on Discord.

The background is made the first time you use each detail level. The element stays dark while that runs, then the result is kept in `~/.cache/wpe-linux` (16 to 64 MB for each level).

| Setting | What it changes |
| --- | --- |
| Look direction, Look up, Field of view | Where the camera points and how much it sees |
| Orbit speed | How fast the planets move. 0 stops them |
| Stars, Nebulas, Brightness | How busy and how bright the sky is |
| Aurora look | Curtains, Pillars or Rays |
| Storm strength, Twist, Movement | How lively the aurora is |
| Oxygen, Nitrogen and the other gases | The colours in the aurora |
| Render resolution, Frames per second | Quality against GPU use |

If it makes your GPU work too hard, lower **Render resolution** first, then **Frames per second**.

## Python, Lua, Node and shell

> [!WARNING]
> These are ordinary programs that run as you. They can read your files and use the network. Only allow a script you have read and trust.

Pick a `.py`, `.lua`, `.js`, `.mjs` or `.sh` file, then press **Review and allow script…**. Your approval belongs to that exact file. If it changes, or comes with a wallpaper someone else made, you are asked again.

The script gets one line of JSON every second on its standard input, with `media`, `system` and `audio`. It prints one line of JSON for each update:

```python
import json, sys

for line in sys.stdin:
    data = json.loads(line)
    cpu = data["system"].get("cpu", 0)
    print(json.dumps({"text": f"CPU {cpu:.0%}", "color": "#8b7cf6"}), flush=True)
```

You can set `text`, `color` and `background`. Plain text works too, if text is all you need.

`system` is only filled in when the wallpaper has a system meter, `audio` only with a visualiser or a layer that reacts to bass, and `media` only with a now playing element. A widget with the matching [capability](scripted-widgets.md#capabilities) turns them on as well.

Each script is run as a single file from a private temporary folder, so it cannot load other files from next to it.
