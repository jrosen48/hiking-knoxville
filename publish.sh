#!/bin/bash
# Render the site and push it to GitHub.
# Usage: bash publish.sh "what changed"
#
# The site is rendered into a temporary folder and then copied into docs/.
# Rendering straight into docs/ inside OneDrive can leave the folder renamed
# to "docs 2", and a push would then publish an empty site.
#
# docs/CNAME holds the site's domain name. GitHub writes it, and it is left alone here.

set -e
cd "$(dirname "$0")"

MESSAGE="${1:-Update site}"
QUARTO="$(command -v quarto || true)"
if [ -z "$QUARTO" ]; then
  QUARTO="/Applications/RStudio.app/Contents/Resources/app/quarto/bin/quarto"
fi

if [ -e "docs 2" ] || [ ! -f docs/index.html ]; then
  echo "Stopped: docs/ is missing or a \"docs 2\" folder exists. Fix that first." >&2
  exit 1
fi

# Pick up anything changed on GitHub itself, such as the domain file docs/CNAME.
git pull -q --ff-only origin main

OUT="$(mktemp -d)"
"$QUARTO" render --output-dir "$OUT"
if [ ! -f "$OUT/index.html" ]; then
  echo "Stopped: the render did not produce index.html." >&2
  exit 1
fi
rsync -a --delete --exclude "/docs" --exclude "/CNAME" --exclude ".DS_Store" "$OUT"/ docs/
rm -rf "$OUT"

git add -A .
if git diff --cached --quiet; then
  echo "Nothing to publish."
  exit 0
fi
if git diff --cached --name-status | grep -q "^D.docs/index.html"; then
  git reset -q
  echo "Stopped: this would remove the site's home page. Nothing was committed." >&2
  exit 1
fi

git commit -q -m "$MESSAGE"
git push -q origin main
echo "Published: $MESSAGE"
