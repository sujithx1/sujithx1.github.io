// Fills in version / size / date from the latest GitHub release.
// Usage: <p data-gh-release="owner/repo" hidden>Version <span data-version></span> ...</p>
// If the request fails (offline, rate limit, no release yet) the element simply stays hidden.
document.querySelectorAll("[data-gh-release]").forEach(async (el) => {
  try {
    const res = await fetch(`https://api.github.com/repos/${el.dataset.ghRelease}/releases/latest`, {
      headers: { Accept: "application/vnd.github+json" },
    });
    if (!res.ok) return;
    const rel = await res.json();
    const dmg = (rel.assets || []).find((a) => a.name.endsWith(".dmg"));
    const set = (sel, text) => { const n = el.querySelector(sel); if (n && text) n.textContent = text; };
    set("[data-version]", (rel.tag_name || "").replace(/^v/, ""));
    set("[data-size]", dmg ? `${(dmg.size / 1048576).toFixed(1)} MB` : "");
    set("[data-date]", rel.published_at
      ? new Date(rel.published_at).toLocaleDateString(undefined, { year: "numeric", month: "short", day: "numeric" })
      : "");
    el.hidden = false;
  } catch {
    /* leave hidden */
  }
});
