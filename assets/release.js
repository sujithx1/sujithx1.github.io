// Live release info from GitHub, filled into the page:
//
//   <p data-gh-release="owner/repo" hidden>Version <span data-version></span> · <span data-size></span> · <span data-date></span></p>
//   <span data-gh-downloads="owner/repo [owner/repo2 ...]" hidden><span data-count></span> downloads</span>
//
// Download counts add up every .dmg across all releases of the listed repos.
// Anything that can't load (offline, GitHub's 60 requests/hour limit) simply stays hidden.

const CACHE_MS = 10 * 60 * 1000;
const pending = new Map();

function releases(repo) {
  if (pending.has(repo)) return pending.get(repo);
  const key = `gh-releases:${repo}`;
  const p = (async () => {
    try {
      const hit = JSON.parse(sessionStorage.getItem(key) || "null");
      if (hit && Date.now() - hit.at < CACHE_MS) return hit.data;
    } catch { /* storage unavailable */ }
    const res = await fetch(`https://api.github.com/repos/${repo}/releases?per_page=100`, {
      headers: { Accept: "application/vnd.github+json" },
    });
    if (!res.ok) throw new Error(`GitHub ${res.status}`);
    // Keep only what the page needs.
    const data = (await res.json())
      .filter((r) => !r.draft)
      .map((r) => ({
        tag: r.tag_name, prerelease: r.prerelease, published: r.published_at,
        dmgs: r.assets.filter((a) => a.name.endsWith(".dmg")).map((a) => ({ size: a.size, count: a.download_count })),
      }));
    try { sessionStorage.setItem(key, JSON.stringify({ at: Date.now(), data })); } catch { /* ignore */ }
    return data;
  })();
  pending.set(repo, p);
  return p;
}

const fmtDate = (iso) => new Date(iso).toLocaleDateString(undefined, { year: "numeric", month: "short", day: "numeric" });
const set = (root, sel, text) => { const n = root.querySelector(sel); if (n) n.textContent = text; };

document.querySelectorAll("[data-gh-release]").forEach(async (el) => {
  try {
    const latest = (await releases(el.dataset.ghRelease)).find((r) => !r.prerelease);
    if (!latest) return;
    set(el, "[data-version]", latest.tag.replace(/^v/, ""));
    set(el, "[data-size]", latest.dmgs[0] ? `${(latest.dmgs[0].size / 1048576).toFixed(1)} MB` : "");
    set(el, "[data-date]", fmtDate(latest.published));
    el.hidden = false;
  } catch { /* leave hidden */ }
});

document.querySelectorAll("[data-gh-downloads]").forEach(async (el) => {
  try {
    const repos = el.dataset.ghDownloads.trim().split(/\s+/);
    const lists = await Promise.all(repos.map(releases));
    const total = lists.flat().reduce((sum, r) => sum + r.dmgs.reduce((s, d) => s + d.count, 0), 0);
    if (total < 1) return;
    set(el, "[data-count]", total.toLocaleString());
    set(el, "[data-noun]", total === 1 ? "download" : "downloads");
    el.hidden = false;
  } catch { /* leave hidden */ }
});
