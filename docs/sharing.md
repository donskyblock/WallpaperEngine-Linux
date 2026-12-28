# Share a wallpaper

Put a wallpaper you made in the catalogue, so everyone can find it in the app and [on the website](https://wpe.donsb.xyz/wallpapers).

Your files stay on your own hosting. The catalogue only stores links to them, with their size and a checksum.

## Steps

1. **Upload your files** somewhere with direct HTTPS links that will last. A GitHub or Codeberg repository or release works well, and so does your own site. Google Drive pages and Discord attachments do not work.
2. **Fill in the form**: [Share a wallpaper](https://github.com/donskyblock/WallpaperEngine-Linux/issues/new?template=wallpaper.yml). You need a GitHub account.
3. **Wait for the review.** The files are checked and a maintainer looks at the wallpaper. If something needs fixing, the issue tells you. Once it is approved it shows up in the app and on the website within a few minutes.

## What to link

| Type | Link |
| --- | --- |
| Image or video | The file itself |
| Made in Creator | Its `wallpaper.json`, with the images, videos and fonts it uses next to it |

To find the files of a Creator wallpaper, right-click it in **My Library** and choose **Open folder**. Upload everything in there.

Add a preview image: PNG, JPEG or WebP, 16:9, at most 2 MiB. You can leave it out if the wallpaper is an image smaller than that.

## Rules

- Share only what you made, or what its licence lets you share. Credit the creator if it was someone else.
- Nothing sexual, hateful or illegal.
- No Python, Lua, Node or shell elements, because those run outside the sandbox. JavaScript widgets are fine, and are read during the review.
- At most 128 files, 256 MiB for each file and 1 GiB together.

If a file changes after it was approved, the app refuses to install it, because the checksum no longer matches. Share the new version again to update it. To take a wallpaper down, open an issue.

## Use another catalogue

Anyone can publish a catalogue. To add one, open **Community → ⋮ → Your own catalogue…** and paste its HTTPS address. Its wallpapers appear next to the main ones.

Nobody from this project has checked those wallpapers, so only add a catalogue you trust. To make one, see the [catalogue format](native-wallpapers.md#catalogue-format).
