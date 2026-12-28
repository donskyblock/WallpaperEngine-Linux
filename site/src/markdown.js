// SPDX-License-Identifier: GPL-3.0-or-later
// The Markdown the files in docs/ use: headings, paragraphs, lists, tables, code blocks and GitHub
// alerts. No raw HTML and no nested lists. Everything that is not markup is escaped.

const REPO = "https://github.com/donskyblock/WallpaperEngine-Linux/blob/main/";

export const escape = (value) => String(value ?? "").replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

// The same ids GitHub gives headings, so links work in both places.
export const slug = (text) => text.toLowerCase().replace(/[^\p{L}\p{N} _-]/gu, "").trim().replace(/ /g, "-");

// Links between docs are written for GitHub: "creator.md#layers", "../examples/x".
function address(link) {
  if (/^(https:\/\/|#)/.test(link)) return link.replace(/^https:\/\/wpe\.donsb\.xyz(?=\/)/, "");
  const doc = /^([\w-]+)\.md(#[\w-]+)?$/.exec(link);
  if (doc) return `/docs/${doc[1]}${doc[2] ?? ""}`;
  return link.startsWith("../") && !link.includes("..", 2) ? REPO + link.slice(3) : null;
}

export function inline(markdown) {
  // Code is set aside first, so nothing inside it is read as markup.
  const code = [];
  const text = markdown.replace(/`([^`]+)`/g, (_, c) => `\u0000${code.push(c) - 1}\u0000`);
  return escape(text)
    .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>")
    .replace(/\[([^\]]+)\]\(([^\s()]+)\)/g, (whole, label, link) => {
      const to = address(link.replace(/&#(\d+);/g, (_, n) => String.fromCharCode(n)));
      return to === null ? label : `<a href="${escape(to)}">${label}</a>`;
    })
    .replace(/\u0000(\d+)\u0000/g, (_, n) => `<code>${escape(code[n])}</code>`);
}

const plain = (markdown) => markdown.replace(/\[([^\]]+)\]\([^)]*\)/g, "$1").replace(/[`*]/g, "");
const cells = (row) => row.trim().replace(/^\||\|$/g, "").split("|").map((c) => c.trim());

// Returns {title, summary, html, headings}. The title and the paragraph below it are not in html.
export function parseDoc(markdown) {
  const lines = markdown.replace(/\r/g, "").split("\n");
  const headings = [];
  let title = "";
  let summary = "";
  let html = "";
  let i = 0;
  const starts = /^(#{1,3} |```|\| |[-*] |\d+\. |> )/;

  function list(marker, tag) {
    const items = [];
    while (i < lines.length) {
      if (marker.test(lines[i])) items.push(lines[i].replace(marker, ""));
      else if (items.length && /^ {2,}\S/.test(lines[i])) items[items.length - 1] += ` ${lines[i].trim()}`;
      else break;
      i += 1;
    }
    html += `<${tag}>${items.map((t) => `<li>${inline(t)}</li>`).join("")}</${tag}>`;
  }

  while (i < lines.length) {
    const line = lines[i];
    const heading = /^(#{1,3}) +(.+)$/.exec(line);
    if (!line.trim()) {
      i += 1;
    } else if (heading) {
      const text = heading[2].trim();
      const level = heading[1].length;
      i += 1;
      if (level === 1) { title = plain(text); continue; }
      const id = slug(plain(text));
      if (level === 2) headings.push({ id, text: plain(text) });
      html += `<h${level} id="${escape(id)}"><a href="#${escape(id)}">${inline(text)}</a></h${level}>`;
    } else if (line.startsWith("```")) {
      const body = [];
      for (i += 1; i < lines.length && !lines[i].startsWith("```"); i += 1) body.push(lines[i]);
      i += 1;
      const code = body.join("\n");
      html += `<div class="snippet"><pre class="code" tabindex="0"><code>${escape(code)}</code></pre>`
        + `<button type="button" data-copy="${escape(code)}">Copy</button></div>`;
    } else if (line.startsWith("|")) {
      const rows = [];
      for (; i < lines.length && lines[i].startsWith("|"); i += 1) rows.push(cells(lines[i]));
      const [head, , ...body] = rows;
      html += `<div class="scroll" tabindex="0"><table><thead><tr>${head.map((c) => `<th scope="col">${inline(c)}</th>`).join("")}</tr></thead><tbody>`
        + body.map((r) => `<tr>${r.map((c, n) => (n ? `<td>${inline(c)}</td>` : `<th scope="row">${inline(c)}</th>`)).join("")}</tr>`).join("")
        + "</tbody></table></div>";
    } else if (line.startsWith(">")) {
      const quote = [];
      for (; i < lines.length && lines[i].startsWith(">"); i += 1) quote.push(lines[i].replace(/^> ?/, ""));
      const kind = /^\[!(\w+)\]$/.exec(quote[0]);
      if (kind) quote.shift();
      html += `<div class="alert ${kind ? escape(kind[1].toLowerCase()) : "note"}"><p>${inline(quote.join(" "))}</p></div>`;
    } else if (/^[-*] /.test(line)) {
      list(/^[-*] +/, "ul");
    } else if (/^\d+\. /.test(line)) {
      list(/^\d+\. +/, "ol");
    } else {
      const text = [line.trim()];
      for (i += 1; i < lines.length && lines[i].trim() && !starts.test(lines[i]); i += 1) text.push(lines[i].trim());
      const paragraph = text.join(" ");
      if (title && !summary && !html) summary = paragraph;
      else html += `<p>${inline(paragraph)}</p>`;
    }
  }
  return { title, summary, summaryText: plain(summary), html, headings };
}
