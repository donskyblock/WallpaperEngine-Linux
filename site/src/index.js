// SPDX-License-Identifier: GPL-3.0-or-later
//
// Static assets are served by Cloudflare. This Worker only answers /install, which mirrors
// site/public/install.sh from the main branch so the script people run is the one on GitHub.

const RAW = "https://raw.githubusercontent.com/donskyblock/WallpaperEngine-Linux/main/site/public/install.sh";

// Never pipe an error page or half a file into someone's shell.
const complete = (text) => text.startsWith("#!/bin/sh\n") && text.trimEnd().endsWith('main "$@"');

async function fromGitHub() {
  try {
    const res = await fetch(RAW, {
      cf: { cacheEverything: true, cacheTtlByStatus: { "200-299": 300, "400-599": 0 } },
      signal: AbortSignal.timeout(4000),
    });
    if (!res.ok) return null;
    const text = await res.text();
    return complete(text) ? text : null;
  } catch {
    return null;
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname !== "/install" && url.pathname !== "/install.sh") return env.ASSETS.fetch(request);
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method not allowed\n", { status: 405, headers: { allow: "GET, HEAD" } });
    }

    let source = "github";
    let script = await fromGitHub();
    if (!script) {
      // GitHub is down or the file is not there: use the copy deployed with this Worker.
      source = "bundled";
      const res = await env.ASSETS.fetch(new URL("/install.sh", url));
      script = res.ok ? await res.text() : "";
      if (!complete(script)) return new Response("echo 'The installer is unavailable. Try again later.' >&2; exit 1\n", { status: 503 });
    }
    return new Response(request.method === "HEAD" ? null : script, {
      headers: {
        "content-type": "text/plain; charset=utf-8",
        "cache-control": "public, max-age=300",
        "x-content-type-options": "nosniff",
        "x-script-source": source,
      },
    });
  },
};
