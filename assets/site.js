// Theme switch, the animated hero scene, island demos and fade-in on scroll.
// (The saved theme is applied by a tiny inline script in <head>, before the page paints.)
document.documentElement.classList.add("js");

const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

// ---- Light / dark switch -----------------------------------------------------
const root = document.documentElement;
const systemDark = window.matchMedia("(prefers-color-scheme: dark)");
const currentTheme = () => root.dataset.theme || (systemDark.matches ? "dark" : "light");
document.querySelectorAll(".theme-toggle").forEach((btn) => {
  const label = () => btn.setAttribute("aria-label", `Switch to ${currentTheme() === "dark" ? "light" : "dark"} mode`);
  label();
  btn.addEventListener("click", () => {
    const next = currentTheme() === "dark" ? "light" : "dark";
    root.dataset.theme = next;
    try { localStorage.setItem("theme", next); } catch { /* private mode: still switches for this page */ }
    label();
  });
  systemDark.addEventListener?.("change", label);
});

// ---- Standalone island demos: <div class="island" data-cycle="music charging messages"> ----
document.querySelectorAll(".island[data-cycle]").forEach((island, i) => {
  const states = ["idle", ...island.dataset.cycle.split(/\s+/)];
  if (reduceMotion) { island.dataset.state = states[1]; return; }
  let n = 0;
  const next = () => {
    n = (n + 1) % states.length;
    island.dataset.state = states[n];
    setTimeout(next, states[n] === "idle" ? 900 : 2800);
  };
  setTimeout(next, 700 + i * 400);
});

// ---- Hero scene: MacIsland on the MacBook, then Lumio sends from the iPhone ----
const visual = document.querySelector(".hero-visual");
if (visual) {
  const island = visual.querySelector(".island");
  const star = visual.querySelector(".star");
  const fly = visual.querySelector(".fly");
  const set = (k, v) => { visual.dataset[k] = v; };

  if (reduceMotion || !fly?.beginElement) {
    island.dataset.state = "music";
    set("app", "macisland");
  } else {
    (async () => {
      for (;;) {
        set("app", "macisland"); set("step", "");
        for (const [state, ms] of [["music", 2800], ["charging", 2100], ["messages", 2600]]) {
          island.dataset.state = state;
          await wait(ms);
        }
        island.dataset.state = "idle";
        await wait(500);

        set("app", "lumio"); set("step", "ready");
        await wait(1000);
        set("step", "send");
        star.setAttribute("opacity", "1");
        fly.beginElement();
        await wait(1000);
        star.setAttribute("opacity", "0");
        set("step", "burst");
        await wait(1900);
        set("step", "");
        await wait(600);
      }
    })();
  }
}

// ---- Fade sections in as they scroll into view ----
const items = document.querySelectorAll(".reveal");
if (reduceMotion || !("IntersectionObserver" in window)) {
  items.forEach((el) => el.classList.add("in"));
} else {
  const io = new IntersectionObserver((entries) => {
    entries.forEach((e) => {
      if (e.isIntersecting) { e.target.classList.add("in"); io.unobserve(e.target); }
    });
  }, { rootMargin: "0px 0px -8% 0px" });
  items.forEach((el) => io.observe(el));
}
