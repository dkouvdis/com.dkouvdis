#!/usr/bin/env bash
# Build the static site and force-push it to the gh-pages branch (served by GitHub Pages).
# Uses a temporary git worktree, so the current checkout and its files are never touched.
set -euo pipefail

ROOT=$(git rev-parse --show-toplevel)
cd "$ROOT"

if [ -n "$(git status --porcelain)" ]; then
  echo "warning: working tree has uncommitted changes; they will be included in the build" >&2
fi
SOURCE_SHA=$(git rev-parse --short HEAD)

bun install --frozen-lockfile
bun run build # next.config.mjs has output: 'export' -> ./out

DEPLOY_DIR=$(mktemp -d)
cleanup() { git -C "$ROOT" worktree remove --force "$DEPLOY_DIR" 2>/dev/null || rm -rf "$DEPLOY_DIR"; }
trap cleanup EXIT

git branch -D gh-pages 2>/dev/null || true
git worktree add --orphan -b gh-pages "$DEPLOY_DIR"

cp -R out/. "$DEPLOY_DIR"
cp CNAME "$DEPLOY_DIR"
touch "$DEPLOY_DIR/.nojekyll"

git -C "$DEPLOY_DIR" add --all
git -C "$DEPLOY_DIR" commit -q -m "gh page build from $SOURCE_SHA"
git -C "$DEPLOY_DIR" push -f origin gh-pages

echo "Deployed $SOURCE_SHA to gh-pages"
