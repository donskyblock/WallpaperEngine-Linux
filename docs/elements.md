# Creator elements

Elements other than image, video, text, clock and JavaScript widget save the project as format version 3, which needs 0.3.0 or newer.

| Element | Notes |
| --- | --- |
| Image or GIF, video, sound | Files are copied into the project. Sound plays only when wallpaper audio is on in Settings. |
| Text, clock, date, countdown | Font file (TTF/OTF), outline or shadow, spacing and alignment. |
| Month calendar, upcoming events | Reads an `.ics` export. The file is a copy, so re-add it to refresh. Handles daily, weekly (with `BYDAY`), monthly and yearly repeats; not exceptions or "second Tuesday" rules. |
| Now playing | Any MPRIS player over D-Bus. |
| Audio visualiser, react to bass | Needs `parec` (`pulseaudio-utils` or `libpulse`); works with PipeWire's PulseAudio service. |
| System meter | CPU, memory, disk, battery and network from `/proc` and `/sys`. |
| Shapes, gradient, particles | No extra requirements. |

## Python, Lua, Node and shell

Add the **Python, Lua, Node or shell** element and pick a `.py`, `.lua`, `.js` or `.sh` file, then use **Review and allow script**. These are unsandboxed programs running as you. Approval is tied to the file's content, so any change asks again, including for downloaded wallpapers.

The script runs from a private temporary folder as a single file. It receives one JSON line per second on stdin (`media`, `system`, `audio`) and prints one JSON line per update:

```python
import json, sys
for line in sys.stdin:
    ctx = json.loads(line)
    cpu = ctx["system"].get("cpu", 0)
    print(json.dumps({"text": f"CPU {cpu:.0%}", "color": "#8b7cf6"}), flush=True)
```

`system` is filled in only when the wallpaper also has a system meter, and `audio` only with a visualiser.

`text`, `color` and `background` are used. Plain text output works too.

## Space sky

A C++ port of a Minecraft mod's sky (galaxy, nebulae, star system, aurora), with its settings. The first run at each detail level bakes the background and caches it in `~/.cache/wpe-linux` (16 to 64 MB per size); the element is plain dark until then. It needs GPU rendering. Lower **Render resolution** or **Frames per second** if it uses too much GPU.

The maths is ported from the mod. The two shaders in `src/shared/shaders` are new, because the mod's own were not available.
