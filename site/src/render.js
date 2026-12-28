// SPDX-License-Identifier: GPL-3.0-or-later
// HTML for the parts of the pages that come from GitHub. Everything that is not markup is escaped.

const escape = (value) => String(value ?? "").replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
const kinds = { native: "Native", video: "Video", image: "Image" };

export function catalogCards(entries, base) {
  return entries.map((e) => {
    const official = e.source === "official";
    const words = [e.title, e.author, e.description, ...(e.tags ?? [])].join(" ").toLowerCase();
    const src = `/thumb/${encodeURIComponent(e.id)}?v=${escape((e.preview?.sha256 ?? "").slice(0, 8))}`;
    return `<li data-type="${escape(e.type)}" data-from="${official ? "official" : "community"}" data-words="${escape(words)}">`
      + `<a href="${base}#${escape(encodeURIComponent(e.id))}"><img src="${src}" alt="" width="960" height="540" loading="lazy">`
      + `<strong>${escape(e.title)}</strong><span>${official ? "Official" : `by ${escape(e.author)}`} · ${kinds[e.type] ?? ""}</span></a></li>`;
  }).join("");
}

function inline(markdown) {
  return escape(markdown)
    .replace(/`([^`]+)`/g, "<code>$1</code>")
    .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>")
    .replace(/\[([^\]]+)\]\((https:\/\/[^\s()]+)\)/g, '<a href="$2">$1</a>');
}

const longDate = (iso) => new Date(`${iso}T00:00:00Z`).toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });

// The subset CHANGELOG.md uses: "## version — date", "### section", paragraphs and "- item" lists.
export function changelogHtml(markdown) {
  let html = "";
  let list = false;
  let inside = false;
  const endList = () => { if (list) html += "</ul>"; list = false; };
  for (const line of markdown.split("\n").map((l) => l.trimEnd())) {
    const version = /^## +(\d[\w.-]*)(?: +\S+ +(\d{4}-\d\d-\d\d))?$/.exec(line);
    if (version) {
      endList();
      if (inside) html += "</article>";
      inside = true;
      html += `<article id="v${escape(version[1])}"><header><h2>${escape(version[1])}</h2>`
        + (version[2] ? `<time datetime="${version[2]}">${longDate(version[2])}</time>` : "") + "</header>";
    } else if (!inside || !line) {
      endList();
    } else if (line.startsWith("### ")) {
      endList();
      html += `<h3 class="${escape(line.slice(4).toLowerCase())}">${escape(line.slice(4))}</h3>`;
    } else if (line.startsWith("- ")) {
      if (!list) html += "<ul>";
      list = true;
      html += `<li>${inline(line.slice(2))}</li>`;
    } else {
      endList();
      html += `<p>${inline(line)}</p>`;
    }
  }
  endList();
  return inside ? `${html}</article>` : html;
}
