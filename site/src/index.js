// SPDX-License-Identifier: GPL-3.0-or-later
//
// Static assets are served by Cloudflare. This Worker answers what they cannot:
// - /install, /catalog.json and /changelog.md mirror files on the main branch, so an approved
//   wallpaper or a fixed installer is live without a deploy.
// - /, /wallpapers, /changelog and /docs are static pages with that content filled in.
// - /thumb/<id> serves the preview of a catalogue entry, so visitors never contact a creator's host.
// - /media/*.mp4 adds byte ranges, which static assets do not support and Safari needs for video.

import bundledCatalog from "../../catalog/catalog.json";
import bundledChangelog from "../../CHANGELOG.md";
import { bundledDoc, docPage, docsIndex, findDoc } from "./docs.js";
import { catalogCards, changelogHtml } from "./render.js";

const RAW = "https://raw.githubusercontent.com/donskyblock/WallpaperEngine-Linux/main/";
const MAX_PREVIEW = 2 * 1024 * 1024;

// The file on main, or null if GitHub is down or `valid` turns it down.
async function fromGitHub(path, valid) {
  try {
    const res = await fetch(RAW + path, {
      cf: { cacheEverything: true, cacheTtlByStatus: { "200-299": 300, "400-599": 0 } },
      signal: AbortSignal.timeout(4000),
    });
    if (!res.ok) return null;
    const text = await res.text();
    return valid(text) ? text : null;
  } catch {
    return null;
  }
}

function isCatalog(text) {
  try {
    const c = JSON.parse(text);
    return c.version === 1 && Array.isArray(c.wallpapers) && c.wallpapers.length > 0;
  } catch {
    return false;
  }
}
const isChangelog = (text) => /^## \d/m.test(text);
// Never pipe an error page or half a file into someone's shell.
const isScript = (text) => text.startsWith("#!/bin/sh\n") && text.trimEnd().endsWith('main "$@"');

const catalogText = async () => (await fromGitHub("catalog/catalog.json", isCatalog)) ?? JSON.stringify(bundledCatalog);
const catalog = async () => JSON.parse(await catalogText()).wallpapers;
const changelog = async () => (await fromGitHub("CHANGELOG.md", isChangelog)) ?? bundledChangelog;

function text(body, type, extra = {}) {
  return new Response(body, {
    headers: { "content-type": `${type}; charset=utf-8`, "cache-control": "public, max-age=300", "x-content-type-options": "nosniff", ...extra },
  });
}

async function install(url, env) {
  let source = "github";
  let script = await fromGitHub("site/public/install.sh", isScript);
  if (!script) {
    // GitHub is down or the file is not there: use the copy deployed with this Worker.
    source = "bundled";
    const res = await env.ASSETS.fetch(new URL("/install.sh", url));
    script = res.ok ? await res.text() : "";
    if (!isScript(script)) return new Response("echo 'The installer is unavailable. Try again later.' >&2; exit 1\n", { status: 503 });
  }
  return text(script, "text/plain", { "x-script-source": source });
}

// A static page with `fill()` applied: {selector: html} sets what is inside, {selector: (element) => …} does anything else.
async function page(request, env, fill) {
  const res = await env.ASSETS.fetch(request);
  if (res.status !== 200) return res;
  const headers = new Headers(res.headers);
  headers.delete("etag"); // it describes the file, not what we are about to add
  headers.delete("content-length");
  headers.set("cache-control", "public, max-age=120");
  let rewriter = new HTMLRewriter();
  for (const [selector, value] of Object.entries(await fill())) {
    rewriter = rewriter.on(selector, { element: typeof value === "function" ? value : (el) => el.setInnerContent(value, { html: true }) });
  }
  return rewriter.transform(new Response(res.body, { status: 200, headers }));
}

async function docs(name, url, method, env) {
  const load = async () => (await fromGitHub(`docs/${name}.md`, (t) => t.startsWith("# "))) ?? bundledDoc(name);
  // Every docs page uses the same template.
  return page(new Request(new URL("/docs", url), { method }), env, async () => {
    const doc = name ? docPage(name, await load()) : docsIndex();
    const set = (attribute, value) => (el) => el.setAttribute(attribute, value);
    return {
      ...doc.html,
      'meta[name="description"], meta[property="og:description"]': set("content", doc.description),
      'meta[property="og:title"]': set("content", doc.title),
      'meta[property="og:url"]': set("content", url.origin + doc.path),
      'link[rel="canonical"]': set("href", url.origin + doc.path),
    };
  });
}

function imageType(b) {
  if (b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return "image/jpeg";
  if (b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return "image/png";
  const ascii = (from, to) => String.fromCharCode(...b.slice(from, to));
  if (ascii(0, 4) === "RIFF" && ascii(8, 12) === "WEBP") return "image/webp";
  return null;
}

async function readAtMost(res, limit) {
  const parts = [];
  let size = 0;
  for await (const part of res.body) {
    size += part.byteLength;
    if (size > limit) return null;
    parts.push(part);
  }
  return new Uint8Array(await new Blob(parts).arrayBuffer());
}

// Only previews listed in the catalogue, and only the exact picture that was reviewed.
async function thumb(id, url, ctx) {
  const missing = () => new Response("Not found\n", { status: 404, headers: { "cache-control": "public, max-age=60" } });
  const entry = (await catalog()).find((e) => e.id === id);
  if (!entry?.preview?.url?.startsWith("https://")) return missing();
  const { url: source, sha256 } = entry.preview;
  const key = new Request(`${url.origin}/thumb/${encodeURIComponent(id)}?sha256=${sha256}`);
  const hit = await caches.default.match(key);
  if (hit) return hit;
  try {
    const res = await fetch(source, { signal: AbortSignal.timeout(10000), headers: { "user-agent": "wpe.donsb.xyz thumbnails" } });
    if (!res.ok) return missing();
    const bytes = await readAtMost(res, MAX_PREVIEW);
    const type = bytes && imageType(bytes);
    if (!type) return missing();
    const digest = new Uint8Array(await crypto.subtle.digest("SHA-256", bytes));
    if ([...digest].map((b) => b.toString(16).padStart(2, "0")).join("") !== sha256.toLowerCase()) return missing();
    const out = new Response(bytes, {
      headers: { "content-type": type, "cache-control": "public, max-age=86400", "x-content-type-options": "nosniff", "content-security-policy": "default-src 'none'" },
    });
    ctx.waitUntil(caches.default.put(key, out.clone()));
    return out;
  } catch {
    return missing();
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

async function answer(request, env, ctx) {
  const url = new URL(request.url);
  const path = url.pathname;
  if (path.endsWith(".mp4")) return video(request, env);
  if (path === "/install" || path === "/install.sh") return install(url, env);
  if (path === "/catalog.json") return text(await catalogText(), "application/json");
  if (path === "/changelog.md") return text(await changelog(), "text/plain");
  if (path.startsWith("/thumb/")) {
    let id;
    try { id = decodeURIComponent(path.slice(7)); } catch { id = ""; }
    return thumb(id, url, ctx);
  }
  // A conditional request would get "not modified" for the empty template.
  const fresh = new Request(request.url, { method: request.method });
  if (path === "/") return page(fresh, env, async () => ({ "#latest": catalogCards(newest(await catalog()).slice(0, 6), "/wallpapers") }));
  if (path === "/wallpapers") {
    return page(fresh, env, async () => { const all = newest(await catalog()); return { "#grid": catalogCards(all, ""), "#count": `${all.length} wallpapers` }; });
  }
  if (path === "/docs") return docs("", url, request.method, env);
  if (path.startsWith("/docs/")) {
    const name = path.slice(6).replace(/\/$|\.md$/, "");
    if (!name || (findDoc(name) && path !== `/docs/${name}`)) return Response.redirect(new URL(name ? `/docs/${name}` : "/docs", url), 301);
    if (findDoc(name)) return docs(name, url, request.method, env);
  }
  if (path === "/changelog") return page(fresh, env, async () => ({ "#log": changelogHtml(await changelog()) }));
  return env.ASSETS.fetch(request);
}
const newest = (list) => [...list].sort((a, b) => (b.added ?? "").localeCompare(a.added ?? "") || (a.source === "official") - (b.source === "official"));

export default {
  async fetch(request, env, ctx) {
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method not allowed\n", { status: 405, headers: { allow: "GET, HEAD" } });
    }
    const res = await answer(request, env, ctx);
    return request.method === "HEAD" ? new Response(null, res) : res;
  },
};
