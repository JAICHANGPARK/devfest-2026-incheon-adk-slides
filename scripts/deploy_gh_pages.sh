#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_HREF="/devfest-2026-incheon-adk-slides/"
REMOTE_URL="$(git -C "$REPO_ROOT" remote get-url origin)"

cd "$REPO_ROOT"
flutter build web --release --base-href "$BASE_HREF"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cp -R "$REPO_ROOT/build/web/." "$TMP_DIR/"
touch "$TMP_DIR/.nojekyll"

git -C "$TMP_DIR" init -b gh-pages
git -C "$TMP_DIR" add .
git -C "$TMP_DIR" commit -m "deploy: publish Flutter Web 3D slides to GitHub Pages"
git -C "$TMP_DIR" push --force "$REMOTE_URL" gh-pages

echo "Published build/web to $REMOTE_URL (branch: gh-pages)"
