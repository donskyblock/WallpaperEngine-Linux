# Creator

Build a wallpaper from layers: a background, a clock, your music, a visualiser, and anything else from the [element list](elements.md).

## Make your first one

1. Open **Creator** and pick a **Template**, or click an element in the list on the left. **Find an element…** searches it.
2. Drag the element where you want it and pull its corner to resize it. Edges snap to other layers and to the middle. Hold `Alt` to turn that off.
3. Change its look in the panel on the right: colours, fonts, size, motion and more.
4. Press **Apply**. This saves the wallpaper to your library and puts it on your display.

The preview is drawn by the same code as your desktop, so what you see is what you get.

To start from an existing wallpaper, right-click it in **My Library** and choose **Edit in Creator**. Saving always makes a new copy, so the original stays as it was.

## Layers

The list at the bottom left shows your layers, with the top one first. Use the arrows below it to move a layer forwards or back. You can also duplicate or remove it.

**Hidden** takes a layer out of the picture without deleting it. **Locked** stops you from moving it by accident, which helps with full-screen backgrounds.

A wallpaper can have 64 layers.

## Motion

Every layer has these settings at the end of the panel:

- **Rotation**, in degrees
- **Animation**: float, pulse, breathe, sway or spin, with its own speed
- **React to bass**: how much the layer grows with the music, from 0 to 1

For anything more, add a [scripted widget](scripted-widgets.md).

## Clock formats

Clocks and dates use these letters:

| Write | To get |
| --- | --- |
| `hh:mm` | 21:41 |
| `hh:mm:ss` | 21:41:07 |
| `h:mm AP` | 9:41 PM |
| `dddd` | Monday |
| `d MMMM yyyy` | 28 December 2026 |
| `ddd d MMM` | Mon 28 Dec |

Put other text in single quotes, as in `'Today is' dddd`.

## Keyboard shortcuts

| Keys | Action |
| --- | --- |
| `Ctrl+Z`, `Ctrl+Shift+Z` | Undo, redo |
| `Ctrl+D` | Duplicate the layer |
| `Delete` | Remove the layer |
| Arrow keys | Move the layer a little |
| `Ctrl+S` | Save to your library |

These work while no text box has focus, apart from saving.

## Share what you made

After saving, **Open folder** shows the files. The folder has everything you added, including calendars, so check it first. Then see [Share a wallpaper](sharing.md).
