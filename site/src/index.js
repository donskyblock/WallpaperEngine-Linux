// SPDX-License-Identifier: GPL-3.0-or-later
//
// Static assets are served by Cloudflare. This Worker answers two things:
// - /install mirrors site/public/install.sh from the main branch, so the script people run is
//   the one on GitHub.
// - /media/*.mp4 adds byte ranges, which static assets do not support and Safari needs for video.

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

async function video(request, env) {
  const range = request.headers.get("range");
  const plain = new Headers(request.headers);
  plain.delete("range");
  const res = await env.ASSETS.fetch(new Request(request.url, { method: request.method, headers: plain }));
  const headers = new Headers(res.headers);
  headers.set("accept-ranges", "bytes");
  const match = /^bytes=(\d*)-(\d*)$/.exec(range ?? "");
  const stale = request.headers.has("if-range") && request.headers.get("if-range") !== res.headers.get("etag");
  if (res.status !== 200 || request.method !== "GET" || stale || !match || (!match[1] && !match[2])) {
    return new Response(res.body, { status: res.status, headers });
  }

  const body = await res.arrayBuffer();
  const size = body.byteLength;
  const start = match[1] ? Number(match[1]) : Math.max(0, size - Number(match[2]));
  const end = match[1] && match[2] ? Math.min(Number(match[2]), size - 1) : size - 1;
  headers.delete("content-length");
  if (start > end) {
    headers.set("content-range", `bytes */${size}`);
    return new Response(null, { status: 416, headers });
  }
  headers.set("content-range", `bytes ${start}-${end}/${size}`);
  return new Response(body.slice(start, end + 1), { status: 206, headers });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname.endsWith(".mp4")) return video(request, env);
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
