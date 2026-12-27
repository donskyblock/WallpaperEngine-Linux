// SPDX-License-Identifier: GPL-3.0-or-later
const calm = matchMedia("(prefers-reduced-motion: reduce)");

// ---- the page's own wallpaper ----
const walls = [
  ["Event horizon", "event-horizon"],
  ["Solar system", "solar-system"],
  ["Ringed giant", "ringed-giant"],
  ["Aurora", "aurora"],
];
const wall = document.querySelector(".wall");
const layers = [...wall.querySelectorAll("video")];
const views = [...document.querySelectorAll("[data-wall]")];
const now = document.querySelector("#now");
let front = 0;
let current = -1;
let request = 0;

function setWall(index) {
  if (index === current) return;
  const first = current < 0;
  const [name, file] = walls[index];
  const mine = ++request;
  const next = first ? layers[front] : layers[1 - front];
  current = index;
  now.textContent = name;
  views.forEach((v) => v.setAttribute("aria-pressed", String(+v.dataset.wall === index)));

  next.poster = `/media/${file}.jpg`;
  next.src = `/media/${file}.mp4`;
  const show = () => {
    if (mine !== request) return;
    next.classList.add("on");
    if (first) return;
    const old = layers[front];
    front = 1 - front;
    old.classList.remove("on");
    setTimeout(() => { if (old !== layers[front]) old.pause(); }, 800);
  };
  if (calm.matches) { show(); return; }
  if (first) next.classList.add("on");
  next.play().then(show, show); // a blocked autoplay still shows the poster
}

// It starts as a grey photo, then comes alive.
if (!calm.matches) {
  wall.classList.add("still");
  const wake = () => setTimeout(() => wall.classList.remove("still"), 500);
  layers[0].addEventListener("playing", wake, { once: true });
  setTimeout(wake, 900);
}
setWall(0);

document.querySelector("#random").addEventListener("click", () => {
  setWall((current + 1 + Math.floor(Math.random() * (walls.length - 1))) % walls.length);
});
views.forEach((v) => v.addEventListener("click", () => setWall(+v.dataset.wall)));

// ---- demo clips only load and play while visible ----
const clips = new IntersectionObserver((entries) => {
  for (const { target, isIntersecting } of entries) {
    if (!isIntersecting) { target.pause(); continue; }
    if (!target.src) target.src = "/media/creator.mp4";
    if (calm.matches) target.controls = true;
    else target.play().catch(() => { target.controls = true; });
  }
}, { threshold: 0.35 });
document.querySelectorAll("[data-auto]").forEach((v) => clips.observe(v));

// ---- copy ----
document.querySelectorAll("[data-copy]").forEach((button) => {
  let timer;
  button.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(button.dataset.copy);
      button.textContent = "Copied";
    } catch {
      const range = document.createRange();
      range.selectNodeContents(button.previousElementSibling.lastChild);
      getSelection().removeAllRanges();
      getSelection().addRange(range);
      button.textContent = "Selected";
    }
    clearTimeout(timer);
    timer = setTimeout(() => { button.textContent = "Copy"; }, 1800);
  });
});

// ---- tabs ----
const tabs = [...document.querySelectorAll("[role=tab]")];
function pick(tab) {
  for (const t of tabs) {
    const on = t === tab;
    t.setAttribute("aria-selected", String(on));
    t.tabIndex = on ? 0 : -1;
    document.getElementById(t.getAttribute("aria-controls")).hidden = !on;
  }
}
tabs.forEach((tab, i) => {
  tab.addEventListener("click", () => pick(tab));
  tab.addEventListener("keydown", (e) => {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
    if (!step) return;
    const next = tabs[(i + step + tabs.length) % tabs.length];
    pick(next);
    next.focus();
  });
});
