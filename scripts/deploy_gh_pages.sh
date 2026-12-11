#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_HREF="/devfest-2026-incheon-adk-slides/"
REMOTE_URL="$(git -C "$REPO_ROOT" remote get-url origin)"

cd "$REPO_ROOT"
env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY NO_PROXY=127.0.0.1,localhost \
  flutter build web --wasm --release --base-href "$BASE_HREF" --dart-define=ENABLE_PRESENTER_NOTES=false

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cp -R "$REPO_ROOT/build/web/." "$TMP_DIR/"
touch "$TMP_DIR/.nojekyll"
find "$TMP_DIR" -name '.gitignore' -delete

git -C "$TMP_DIR" init -b gh-pages
git -C "$TMP_DIR" add -A

if ! git -C "$TMP_DIR" ls-files --error-unmatch "assets/packages/flutter_scene/flutter_scene_generated/manifest.json" >/dev/null 2>&1; then
  echo "ERROR: flutter_scene manifest.json missing from staged gh-pages files" >&2
  exit 1
fi
if ! git -C "$TMP_DIR" ls-files "assets/packages/flutter_scene/flutter_scene_generated/opengl_es/shaderbundle.base.*.shaderbundle" | grep -q .; then
  echo "ERROR: flutter_scene base shaderbundle missing from staged gh-pages files" >&2
  exit 1
fi
if ! git -C "$TMP_DIR" ls-files "assets/packages/flutter_scene/flutter_scene_generated/opengl_es/material.physical.*.shaderbundle" | grep -q .; then
  echo "ERROR: flutter_scene physical material shaderbundle missing from staged gh-pages files" >&2
  exit 1
fi

git -C "$TMP_DIR" commit -m "deploy: publish Flutter Web 3D slides to GitHub Pages"
env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY NO_PROXY=127.0.0.1,localhost \
  git -C "$TMP_DIR" push --force "$REMOTE_URL" gh-pages

echo "Published build/web to $REMOTE_URL (branch: gh-pages)"
