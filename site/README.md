# wpe.donsb.xyz

The project site, the wallpaper catalogue and the one-line installer, on a Cloudflare Worker with static assets. No build step.

| Path | What it serves |
| --- | --- |
| `/install` | `site/public/install.sh` from `main` |
| `/catalog.json` | `catalog/catalog.json` from `main`, the feed the app loads |
| `/wallpapers`, `/changelog`, `/` | pages in `public/`, with the catalogue or `CHANGELOG.md` from `main` filled in |
| `/docs`, `/docs/<name>` | `docs/<name>.md` from `main`, turned into a page by `src/markdown.js` |
| `/thumb/<id>` | the preview of a catalogue entry, only if it still matches its SHA-256 |
| everything else | files in `public/` |

Files from `main` are cached for five minutes. If GitHub is unavailable the Worker uses the copies from its last deploy, and `/install` says which one you got in the `x-script-source` header.

```sh
cd site
npx wrangler dev      # local preview
npx wrangler deploy
```

A push to `main` updates the installer, the catalogue, the changelog and the text of the docs. Everything else needs a deploy.

To add a docs page, write `docs/<name>.md` and list it in `src/docs.js`. The first line is the title and the first paragraph is the summary. Link to other pages as `other.md#heading`, so the links work on GitHub too.

`/media/*` is cached for a day, so give a new video a new name.
