#!/usr/bin/env bash
# Build Lumio's Mac app against the online relay, package it as Lumio.dmg and
# publish it to GitHub Releases, where the website's Download buttons point.
#
#   ./scripts/release-lumio.sh             # build only
#   ./scripts/release-lumio.sh --publish   # build + create the GitHub release
#
# Override with APP_DIR=..., GH_REPO=owner/repo or RELAY=https://... if they change.
set -euo pipefail

APP_DIR="${APP_DIR:-$HOME/sujith/lumio}"
GH_REPO="${GH_REPO:-sujithx1/Lumio}"
RELAY="${RELAY:-https://lumio-relay.onrender.com}"
APP_NAME="Lumio"

PUBLISH=0
[[ "${1:-}" == "--publish" ]] && PUBLISH=1

step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
die()  { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }

cd "$APP_DIR" 2>/dev/null || die "Can't find the Lumio project at $APP_DIR (set APP_DIR=...)"
[[ -f desktop/src-tauri/tauri.conf.json ]] || die "$APP_DIR doesn't look like the Lumio project"

VERSION="$(node -p "require('./desktop/src-tauri/tauri.conf.json').version")"
TAG="v$VERSION"

if (( PUBLISH )); then
  command -v gh >/dev/null || die "Install the GitHub CLI first: brew install gh && gh auth login"
  # Only app code matters here; marketing files or lockfile tweaks don't change the build.
  [[ -z "$(git status --porcelain -- desktop/src desktop/src-tauri/src desktop/src-tauri/tauri.conf.json protocol)" ]] \
    || die "Commit your app changes first, so the release matches the code on GitHub."
  [[ -n "$(git branch -r --contains HEAD 2>/dev/null)" ]] || die "Push this commit first (git push)."
  if gh release view "$TAG" --repo "$GH_REPO" >/dev/null 2>&1; then
    die "Release $TAG already exists. Bump \"version\" in desktop/src-tauri/tauri.conf.json first."
  fi
fi

step "Checking the relay at $RELAY (it may take a minute to wake up)"
curl -fsS --max-time 120 "$RELAY/health" || die "The relay isn't answering, so a downloaded app couldn't connect."
echo

step "Building $APP_NAME $VERSION for $RELAY"
(cd desktop && LUMIO_SERVER_URL="$RELAY" bun run tauri build --bundles app)

APP="desktop/src-tauri/target/release/bundle/macos/$APP_NAME.app"
[[ -d "$APP" ]] || die "Expected $APP after the build"
# Count (not grep -q): -q exits early and, with pipefail, fails the pipeline on SIGPIPE.
[[ "$(strings "$APP"/Contents/MacOS/* | grep -cF "$RELAY")" -gt 0 ]] || die "The built app doesn't contain $RELAY"

step "Creating $APP_NAME.dmg"
OUT="desktop/src-tauri/target/release/bundle/release"
rm -rf "$OUT"; mkdir -p "$OUT/stage"
cp -R "$APP" "$OUT/stage/"
ln -s /Applications "$OUT/stage/Applications"
hdiutil create -volname "$APP_NAME" -srcfolder "$OUT/stage" -ov -format UDZO -quiet "$OUT/$APP_NAME.dmg"
rm -rf "$OUT/stage"

if (( PUBLISH )); then
  step "Publishing $TAG to github.com/$GH_REPO"
  # Upload into a hidden draft first, so nobody can download a half-uploaded file.
  gh release create "$TAG" --repo "$GH_REPO" --target "$(git rev-parse HEAD)" \
    --title "$APP_NAME $VERSION" --generate-notes --draft
  ok=0
  for attempt in 1 2 3; do
    echo "Uploading (attempt $attempt)"
    if gh release upload "$TAG" "$OUT/$APP_NAME.dmg" --repo "$GH_REPO" --clobber; then ok=1; break; fi
  done
  (( ok )) || die "Upload failed 3 times. The draft is still on GitHub; rerun: gh release upload $TAG $OUT/$APP_NAME.dmg --repo $GH_REPO --clobber"
  gh release edit "$TAG" --repo "$GH_REPO" --draft=false
fi

step "Done"
echo "App:     $APP_DIR/$OUT/$APP_NAME.dmg ($(du -h "$OUT/$APP_NAME.dmg" | cut -f1))"
echo "Relay:   $RELAY"
echo "SHA-256: $(shasum -a 256 "$OUT/$APP_NAME.dmg" | cut -d' ' -f1)"
(( PUBLISH )) || echo "Not published. Run again with --publish to create the GitHub release."
