#!/usr/bin/env bash
#
# Upload the contents of ./book to gancherj/Lait-Site (main).
# The remote branch is overwritten with exactly what's in book/.

set -euo pipefail

REPO="gancherj/Lait-Site"
BRANCH="main"
BOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/book" && pwd)"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

cp -R "$BOOK_DIR/." "$STAGE/"

# Cloudflare doesn't serve anything under node_modules/, so leandown's runtime
# (hovers etc.) and stylesheet 404 on the live site. Move them to leandown/
# and rewrite the references in the generated HTML.
mkdir -p "$STAGE/leandown"
mv "$STAGE/node_modules/@leandown/mdbook/dist/"* "$STAGE/leandown/"
rm -rf "$STAGE/node_modules"
find "$STAGE" -name '*.html' -exec perl -pi -e 's#node_modules/\@leandown/mdbook/dist/#leandown/#g' {} +
if grep -rq 'node_modules/' --include='*.html' "$STAGE"; then
  echo "error: HTML still references node_modules/" >&2
  exit 1
fi

git -C "$STAGE" init -q -b "$BRANCH"
git -C "$STAGE" add -A
git -C "$STAGE" commit -q -m "Deploy book"
git -C "$STAGE" push --force "$(gh repo view "$REPO" --json url -q .url).git" "$BRANCH"

echo "pushed to $REPO ($BRANCH)"
