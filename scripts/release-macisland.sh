#!/usr/bin/env bash
# Build MacIsland's .dmg with electron-builder and publish it, together with the
# browser extension, to GitHub Releases, where the website's Download buttons point.
#
#   ./scripts/release.sh             # build only, files land in <app>/dist/release
#   ./scripts/release.sh --publish   # build + create the GitHub release
#
# Override with APP_DIR=/path/to/macisland or GH_REPO=owner/repo if they move.
set -euo pipefail

APP_DIR="${APP_DIR:-$HOME/sujith/macisland}"
GH_REPO="${GH_REPO:-sujithx1/mac-land}"
APP_NAME="MacIsland"
PERSONAL="src/renderer/src/components/island/personal"

PUBLISH=0
[[ "${1:-}" == "--publish" ]] && PUBLISH=1

step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
die()  { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }

cd "$APP_DIR" 2>/dev/null || die "Can't find the MacIsland project at $APP_DIR (set APP_DIR=...)"
[[ -f package.json && -f electron-builder.yml ]] || die "$APP_DIR doesn't look like the MacIsland project"

# A DMG built while the git-ignored personal character exists would ship it.
if [[ -e "$PERSONAL" ]]; then
  die "$PERSONAL exists, so this DMG would include your personal character.
Move it out first, and back after the release:
  mv $APP_DIR/$PERSONAL ~/macisland-personal
  mv ~/macisland-personal $APP_DIR/$PERSONAL"
fi

VERSION="$(node -p "require('./package.json').version")"
TAG="v$VERSION"

if (( PUBLISH )); then
  command -v gh >/dev/null || die "Install the GitHub CLI first: brew install gh && gh auth login"
  [[ -z "$(git status --porcelain)" ]] || die "Commit your changes first, so the release matches the code on GitHub."
  [[ -n "$(git branch -r --contains HEAD 2>/dev/null)" ]] || die "Push this commit first (git push), so the release tag can point at it."
  if gh release view "$TAG" --repo "$GH_REPO" >/dev/null 2>&1; then
    die "Release $TAG already exists. Bump \"version\" in package.json first."
  fi
fi

step "Building $APP_NAME $VERSION (npm run dist)"
npm run dist

SRC_DMG="dist/$APP_NAME-$VERSION-arm64.dmg"
[[ -f "$SRC_DMG" ]] || die "Expected $SRC_DMG after the build"

# Fixed file names, so the website's .../releases/latest/download/<name> links never change.
OUT="dist/release"
rm -rf "$OUT"; mkdir -p "$OUT"
cp "$SRC_DMG" "$OUT/$APP_NAME.dmg"
(cd extension && zip -qr -X "../$OUT/$APP_NAME-Connector.zip" . -x '.*')

if (( PUBLISH )); then
  step "Publishing $TAG to github.com/$GH_REPO"
  # Upload into a hidden draft first, so nobody can download a half-uploaded file.
  gh release create "$TAG" --repo "$GH_REPO" --target "$(git rev-parse HEAD)" \
    --title "$APP_NAME $VERSION" --generate-notes --draft
  for f in "$OUT/$APP_NAME.dmg" "$OUT/$APP_NAME-Connector.zip"; do
    ok=0
    for attempt in 1 2 3; do
      echo "Uploading $(basename "$f") (attempt $attempt)"
      if gh release upload "$TAG" "$f" --repo "$GH_REPO" --clobber; then ok=1; break; fi
    done
    (( ok )) || die "Upload of $f failed 3 times. The draft is still on GitHub; rerun: gh release upload $TAG $f --repo $GH_REPO --clobber"
  done
  gh release edit "$TAG" --repo "$GH_REPO" --draft=false
fi

step "Done"
echo "App:       $APP_DIR/$OUT/$APP_NAME.dmg ($(du -h "$OUT/$APP_NAME.dmg" | cut -f1))"
echo "Extension: $APP_DIR/$OUT/$APP_NAME-Connector.zip"
echo "SHA-256:   $(shasum -a 256 "$OUT/$APP_NAME.dmg" | cut -d' ' -f1)"
(( PUBLISH )) || echo "Not published. Run again with --publish to create the GitHub release."
