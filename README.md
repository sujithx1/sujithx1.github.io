# Sujith's website

Plain HTML and CSS with no build step. Any static host can serve it.

```
index.html                  Home: intro, app list, about, contact
apps/macisland/index.html   MacIsland page with Download buttons
apps/lumio/index.html       Lumio page with Download button and effect gallery
assets/style.css            All styling (light + dark mode)
assets/release.js           Shows the latest version/size from GitHub Releases
assets/apps/<app>/          App icons and images
scripts/release-macisland.sh  Build MacIsland's .dmg and publish it to GitHub Releases
scripts/release-lumio.sh      Build Lumio's .dmg (online relay built in) and publish it
```

## Still to do

These are hidden (commented out) until they have real content:

- [ ] **About:** write the text and uncomment the section and its nav link in `index.html`.
- [ ] **Email:** uncomment the "Email me" button in `index.html` with the address you want public.
- [ ] **Screenshot:** save it as `assets/apps/macisland/screenshot.png`, then in
      `apps/macisland/index.html` remove `app-hero-solo` and uncomment the window block.

## How downloads work

The buttons link to fixed URLs on the public repo `sujithx1/mac-land`:

```
https://github.com/sujithx1/mac-land/releases/latest/download/MacIsland.dmg
https://github.com/sujithx1/mac-land/releases/latest/download/MacIsland-Connector.zip
```

`latest` always serves the newest release, so the website never needs editing for a new version.
The repo must stay public, or visitors can't download.

## Publishing a release of MacIsland

Needs the GitHub CLI: `brew install gh`, then `gh auth login`.

1. Bump `"version"` in MacIsland's `package.json`, commit and push.
2. Move the private character out of the project (the script refuses to build while it exists,
   because the DMG would include it):

   ```bash
   mv ~/sujith/macisland/src/renderer/src/components/island/personal ~/macisland-personal
   ```

3. Build and publish:

   ```bash
   ./scripts/release-macisland.sh --publish
   ```

   Without `--publish` it only builds `dist/release/MacIsland.dmg` and
   `dist/release/MacIsland-Connector.zip` inside the MacIsland project.

4. Move the character back:

   ```bash
   mv ~/macisland-personal ~/sujith/macisland/src/renderer/src/components/island/personal
   ```

## Publishing a release of Lumio

1. Bump `"version"` in Lumio's `desktop/src-tauri/tauri.conf.json`, commit and push.
2. Build and publish:

   ```bash
   ./scripts/release-lumio.sh --publish
   ```

   It checks the relay (`https://lumio-relay.onrender.com`) is up, builds the app with that
   address built in, confirms it's in the binary, and uploads `Lumio.dmg`. Without `--publish`
   it only builds `desktop/src-tauri/target/release/bundle/release/Lumio.dmg`.

If you move the relay, rebuild with `RELAY=https://new-address ./scripts/release-lumio.sh --publish`;
apps built for the old address stop connecting when it goes away.

## Removing the "can't verify the developer" warning

MacIsland is signed ad-hoc (`identity: '-'` in `electron-builder.yml`), so people who download it
must click **Open Anyway** once. To remove that step:

1. Join the Apple Developer Program ($99/year) and create a **Developer ID Application**
   certificate (Xcode → Settings → Accounts → Manage Certificates).
2. In `electron-builder.yml`, remove `identity: '-'`, set `hardenedRuntime: true`, add
   entitlements for Electron (`com.apple.security.cs.allow-jit`) and `notarize: true`.
3. Make sure the Swift helper and `macisland-device-watch` get signed with the same identity.
4. Set `APPLE_ID`, `APPLE_APP_SPECIFIC_PASSWORD` and `APPLE_TEAM_ID` before `npm run dist`.

Then delete the "If macOS says it can't verify the developer" note from the app page.

## Putting the site online

Any of these work for free:

- **Vercel / Netlify / Cloudflare Pages:** push this folder to a GitHub repo, import it,
  leave the build command empty and the output directory as the root.
- **GitHub Pages:** push to a repo named `sujithx1.github.io`; it's then live at
  `https://sujithx1.github.io`.

Add your own domain in the host's dashboard and set the DNS records it shows you.

Preview locally:

```bash
python3 -m http.server 4173
```

## Adding another app

1. Copy `apps/macisland/` to `apps/<new-app>/` and edit it.
2. Add its icon under `assets/apps/<new-app>/`.
3. Copy the `<article class="app-card">` block in `index.html`.
4. Give it its own release script, or generalize `scripts/release.sh`.

## Editing styles or scripts

Pages link to `style.css?v=2`, `site.js?v=2` and `release.js?v=2`. After changing one of those
files, bump the number in all three pages (`index.html`, `apps/*/index.html`), or returning
visitors keep the old copy for up to 10 minutes.

## Download counts

`assets/release.js` adds up the `.dmg` downloads of every release, as GitHub counts them, and
shows them on the home page and app pages. Counts include your own test downloads.
