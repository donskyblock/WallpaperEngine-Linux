// SPDX-License-Identifier: GPL-3.0-or-later
const cards = [...document.querySelectorAll("#grid li")];
const find = document.querySelector("#find");
const count = document.querySelector("#count");
const chosen = { kind: "", from: "" };

// ---- filters ----
function filter() {
  const words = find.value.toLowerCase().split(/\s+/).filter(Boolean);
  let shown = 0;
  for (const card of cards) {
    const { type, from, words: text } = card.dataset;
    const on = (!chosen.kind || type === chosen.kind) && (!chosen.from || from === chosen.from) && words.every((w) => text.includes(w));
    card.hidden = !on;
    shown += on;
  }
  count.textContent = shown === 1 ? "1 wallpaper" : `${shown} wallpapers`;
  document.querySelector("#none").hidden = shown > 0;
}
document.querySelector(".filters").hidden = false;
find.addEventListener("input", filter);
document.querySelectorAll(".pills button").forEach((button) => button.addEventListener("click", () => {
  const key = "kind" in button.dataset ? "kind" : "from";
  chosen[key] = button.dataset[key];
  for (const other of button.parentElement.children) other.setAttribute("aria-pressed", String(other === button));
  filter();
}));
filter();

// ---- details, opened by /wallpapers#<id> so every wallpaper has a link ----
const dialog = document.querySelector("#details");
const part = (name) => document.querySelector(`#d-${name}`);
let catalogue;

const size = (bytes) => bytes < 1e3 ? `${bytes} bytes` : bytes < 1e6 ? `${(bytes / 1e3).toFixed(0)} kB` : `${(bytes / 1e6).toFixed(1)} MB`;
function link(text, href) {
  const a = document.createElement("a");
  a.textContent = text;
  a.href = href;
  a.rel = "noopener ugc";
  return a;
}
async function open() {
  let id;
  try { id = decodeURIComponent(location.hash.slice(1)); } catch { id = ""; }
  const card = cards.find((c) => c.querySelector("a").hash === location.hash);
  if (!card) { if (dialog.open) dialog.close(); return; }
  try {
    catalogue ??= await fetch("/catalog.json").then((r) => { if (!r.ok) throw new Error(r.status); return r.json(); });
  } catch { return; }
  const entry = catalogue.wallpapers.find((w) => w.id === id);
  if (!entry || decodeURIComponent(location.hash.slice(1)) !== id) return;

  const official = entry.source === "official";
  const command = `wpectl install ${entry.id}`;
  part("image").src = card.querySelector("img").src;
  part("title").textContent = entry.title;
  part("by").textContent = `by ${entry.author}`;
  part("text").textContent = entry.description ?? "";
  part("cmd").textContent = command;
  dialog.querySelector("[data-copy]").dataset.copy = command;
  const facts = [
    ["From", official ? "Official" : "Community"],
    ["Type", { native: "Native, made in Creator", video: "Video", image: "Image" }[entry.type]],
    ["Licence", entry.license],
    ["Download", size(entry.files.reduce((sum, f) => sum + f.bytes, 0))],
    ["Tags", (entry.tags ?? []).join(", ")],
  ].filter(([, value]) => value);
  part("facts").replaceChildren(...facts.flatMap(([name, value]) => {
    const dt = document.createElement("dt");
    const dd = document.createElement("dd");
    dt.textContent = name;
    dd.textContent = value;
    return [dt, dd];
  }));
  const links = [];
  if (entry.homepage?.startsWith("https://")) links.push(link("Creator's page", entry.homepage));
  if (!official) links.push(link("Report", `https://github.com/donskyblock/WallpaperEngine-Linux/issues/new?title=${encodeURIComponent(`Report wallpaper: ${entry.id}`)}`));
  part("links").replaceChildren(...links);
  if (!dialog.open) dialog.showModal();
}
dialog.addEventListener("close", () => { if (location.hash && location.hash !== "#share") history.replaceState(null, "", location.pathname); });
dialog.addEventListener("click", (e) => { if (e.target === dialog || e.target.closest(".x")) dialog.close(); });
addEventListener("hashchange", open);
open();
