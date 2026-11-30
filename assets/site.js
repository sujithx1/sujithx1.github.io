// Small touches: a cycling MacIsland demo and fade-in on scroll.
document.documentElement.classList.add("js");

const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

// <div class="island" data-cycle="music charging messages"> steps through its states.
document.querySelectorAll(".island[data-cycle]").forEach((island, i) => {
  const states = ["idle", ...island.dataset.cycle.split(/\s+/)];
  if (reduceMotion) { island.dataset.state = states[1]; return; }
  let n = 0;
  const next = () => {
    n = (n + 1) % states.length;
    island.dataset.state = states[n];
    // Linger on the expanded views, pass quickly through idle.
    setTimeout(next, states[n] === "idle" ? 900 : 2800);
  };
  setTimeout(next, 700 + i * 400);
});

// Fade sections in as they scroll into view.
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
