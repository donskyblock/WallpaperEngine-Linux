// SPDX-License-Identifier: GPL-3.0-or-later
// The documentation pages, in reading order. The text is in docs/*.md. To add a page: the file, a line
// here and an import.

import { escape, inline, parseDoc } from "./markdown.js";
import gettingStarted from "../../docs/getting-started.md";
import usingTheApp from "../../docs/using-the-app.md";
import desktops from "../../docs/desktops.md";
import wpectl from "../../docs/wpectl.md";
import steamWorkshop from "../../docs/steam-workshop.md";
import troubleshooting from "../../docs/troubleshooting.md";
import creator from "../../docs/creator.md";
import elements from "../../docs/elements.md";
import scriptedWidgets from "../../docs/scripted-widgets.md";
import nativeWallpapers from "../../docs/native-wallpapers.md";
import sharing from "../../docs/sharing.md";

const groups = [
  ["Use it", [
    ["getting-started", "Getting started", "Install it, pick a wallpaper, start it at login", gettingStarted],
    ["using-the-app", "Using the app", "Every page, displays, settings and shortcuts", usingTheApp],
    ["desktops", "Desktops", "Plasma, GNOME, Hyprland and the rest", desktops],
    ["wpectl", "wpectl", "Control it from a terminal, script or key", wpectl],
    ["steam-workshop", "Steam Workshop", "Set up browsing, downloads and scenes", steamWorkshop],
    ["troubleshooting", "Troubleshooting", "What to check when something is off", troubleshooting],
  ]],
  ["Make wallpapers", [
    ["creator", "Creator", "Build a wallpaper from layers", creator],
    ["elements", "Elements", "Everything you can add, and what it needs", elements],
    ["scripted-widgets", "Scripted widgets", "Write your own widget in JavaScript", scriptedWidgets],
    ["native-wallpapers", "Wallpaper format", "The files behind a wallpaper and a catalogue", nativeWallpapers],
    ["sharing", "Share a wallpaper", "Put yours in the catalogue", sharing],
  ]],
];
const pages = groups.flatMap(([, list]) => list);

export const findDoc = (name) => pages.find(([id]) => id === name);
export const bundledDoc = (name) => findDoc(name)[3];

const sidebar = (current) => groups.map(([name, list]) => `<h2>${name}</h2><ul>${list.map(([id, title]) =>
  `<li><a href="/docs/${id}"${id === current ? ' aria-current="page"' : ""}>${title}</a></li>`).join("")}</ul>`).join("");

const heading = (title) => `${title}: Wallpaper Engine for Linux`;

// What to put where in docs.html.
export function docPage(name, markdown) {
  const at = pages.findIndex(([id]) => id === name);
  const doc = parseDoc(markdown);
  const [before, after] = [pages[at - 1], pages[at + 1]];
  const step = (page, label, side) => (page ? `<a class="${side}" href="/docs/${page[0]}"><span>${label}</span>${page[1]}</a>` : "");
  return {
    html: {
      title: escape(heading(doc.title)),
      "#pages": sidebar(name),
      "#doc": `<p class="crumb"><a href="/docs">Docs</a></p><h1>${escape(doc.title)}</h1><p class="lead">${inline(doc.summary)}</p>${doc.html}`
        + `<nav class="steps-nav" aria-label="Next and previous page">${step(before, "Previous", "prev")}${step(after, "Next", "next")}</nav>`
        + `<p class="note"><a href="https://github.com/donskyblock/WallpaperEngine-Linux/edit/main/docs/${name}.md">Improve this page on GitHub</a></p>`,
      "#toc": doc.headings.length > 1 ? `<h2>On this page</h2><ul>${doc.headings.map((h) => `<li><a href="#${escape(h.id)}">${escape(h.text)}</a></li>`).join("")}</ul>` : "",
    },
    title: heading(doc.title),
    description: doc.summaryText,
    path: `/docs/${name}`,
  };
}

export function docsIndex() {
  const description = "How to install, use and customise Wallpaper Engine for Linux, and how to make your own wallpapers.";
  return {
    html: {
      "#pages": sidebar(""),
      "#doc": `<h1>Docs</h1><p class="lead">${description}</p>${groups.map(([name, list]) =>
        `<h2>${name}</h2><ul class="doc-list">${list.map(([id, title, about]) => `<li><a href="/docs/${id}"><strong>${title}</strong><span>${about}</span></a></li>`).join("")}</ul>`).join("")}`
        + '<p class="note">Something missing or wrong? <a href="https://github.com/donskyblock/WallpaperEngine-Linux/issues">Tell us</a>.</p>',
    },
    title: heading("Docs"),
    description,
    path: "/docs",
  };
}
