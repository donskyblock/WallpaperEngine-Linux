# Scripted widgets

Write your own widget in JavaScript, or animate any other layer with a few lines. Scripts are sandboxed: they get no files, network or commands.

## Try it

1. In **Creator**, add a **JavaScript widget** and press **Edit JavaScript…**.
2. Tick the data it needs, such as **System stats**.
3. Paste this and press **Apply script**:

```js
function(ctx) {
    const cpu = Math.round((ctx.system.cpu || 0) * 100);
    return {
        text: 'CPU ' + cpu + '%',
        rotation: Math.sin(ctx.time * 2) * 4,
        background: cpu > 80 ? '#7a1f1f' : '#243449',
        radius: 24
    };
}
```

Errors appear below the preview. [`examples/widgets/wallpaper.json`](../examples/widgets/wallpaper.json) is a bigger example, with a media card, a progress bar, pointer animation and a battery readout. Open it with **Open…** in Creator.

In a `wallpaper.json` the code goes in a layer's `script` field, with `"version": 2` or higher. It works on any layer, so you can also move an image or fade a video.

## How it runs

Your script is one function expression. It is called about 30 times a second while the wallpaper is visible, and returns what to draw.

To remember something between calls, wrap it in another function:

```js
(function() {
    let angle = 0;
    return function(ctx) {
        angle += ctx.delta * 20;
        return {rotation: angle, text: 'Rotating'};
    };
})()
```

Each layer has its own engine, so scripts cannot see each other. Editing the wallpaper starts them again from scratch.

## What you can read

| Field | Meaning |
| --- | --- |
| `ctx.time`, `ctx.delta` | Seconds since the start, and since the last call |
| `ctx.date` | The local date and time, as in `2026-12-28T21:41:00` |
| `ctx.width`, `ctx.height` | Size of the wallpaper in pixels |
| `ctx.mouse` | `x` and `y` from 0 to 1, `available`, `inside` and `pressed` |
| `ctx.media` | What is playing, or `{}` |
| `ctx.system` | How busy the computer is |
| `ctx.audio` | What the computer is playing, as numbers |
| `ctx.dbus` | Values from your [D-Bus sources](#read-a-d-bus-property) |

`ctx.media` has `title`, `artist`, `album`, `artUrl`, `status`, `playing`, `position`, `duration` and `service`. Times are in seconds. It is updated about once a second. If there are several players, the one that is playing wins.

`ctx.system` has `cpu`, `memory`, `disk` and `battery` from 0 to 1, `charging`, and `download` and `upload` in bytes per second. `battery` is missing on a computer without one.

`ctx.audio` has `level` and `bass` from 0 to 1, `bands` with 32 values from low to high, and `available`.

## What you can return

Leave a field out to keep what the layer already has. Numbers outside the range are clamped.

| Field | Range |
| --- | --- |
| `x`, `y` | Part of the screen, from -2 to 2 |
| `width`, `height` | Part of the screen, from 0.001 to 4 |
| `opacity` | 0 to 1 |
| `rotation` | Degrees |
| `scale` | 0.001 to 10 |
| `text` | Up to 8192 characters |
| `color`, `background` | Colours, as `#rrggbb` or `#aarrggbb` |
| `fontSize`, `radius` | Up to 512, for a display 1080 pixels high |
| `elements` | Up to 128 shapes, for widget layers |

Each of the `elements` has `type: 'rect'` or `type: 'text'` and the same fields, apart from `scale`. Their position and size are part of the widget, not the screen. The first is drawn at the bottom:

```js
function(ctx) {
    const bands = ctx.audio.bands || [];
    return {
        elements: bands.map((v, i) => ({
            type: 'rect', x: i / bands.length, y: 1 - v,
            width: 0.8 / bands.length, height: Math.max(0.01, v), background: '#8bdcec'
        }))
    };
}
```

A script cannot change which file a layer shows, or load one from the internet.

## Capabilities

A wallpaper lists the data its scripts read. Creator does this for you when you tick the boxes. In the file it looks like this:

```json
"capabilities": ["media", "system", "audio", "pointer", "dbus"]
```

Anything not listed stays empty.

### Read a D-Bus property

With `dbus` you can read up to 16 properties from other programs, once a second:

```json
"dbusSources": [{
  "id": "battery",
  "bus": "system",
  "service": "org.freedesktop.UPower",
  "path": "/org/freedesktop/UPower/devices/DisplayDevice",
  "interface": "org.freedesktop.UPower.Device",
  "property": "Percentage"
}]
```

This one shows up as `ctx.dbus.battery`. `bus` is `session` unless you say `system`. Scripts can only read properties. They cannot call methods or change anything. A value that could not be read is missing, so plan for that.

## The mouse

On X11 the wallpaper follows the pointer everywhere, even over other windows. On Wayland it only sees the pointer over empty parts of the desktop, because compositors do not share it otherwise. Clicks still reach your desktop on X11.

## Limits

- A script that takes longer than 12 ms for one call is stopped. The other layers carry on.
- 64 KiB of code for each layer, and 1 MiB for the whole `wallpaper.json`.
- There is no limit on memory, so a badly written script can still crash the wallpaper.

If you need files, the network or another program, use a [Python, Lua, Node or shell element](elements.md#python-lua-node-and-shell) instead.
