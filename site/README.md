# wpe.donsb.xyz

The project site and the one-line installer, on a Cloudflare Worker with static assets.

- `public/` is the site. No build step.
- `public/install.sh` is the installer. `src/index.js` serves `/install` from this file on the `main` branch, cached for five minutes, and falls back to the deployed copy if GitHub is unavailable. The `x-script-source` header says which one you got.

```sh
cd site
npx wrangler dev      # local preview
npx wrangler deploy
```

A push to `main` updates the installer. Everything else needs a deploy.
