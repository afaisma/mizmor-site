#!/bin/bash
# Publishes privacy.html and support.html to the S3 bucket mizmor-site-afaisma. Alex runs it.
# It backs up the live pages first, uploads, then compares the public pages with the local files.
# Prints ALL DONE or FAILED.
set -u
SITE=/Users/alexanderfaisman/dev/mizmor-site
BUCKET=mizmor-site-afaisma
BASE=https://mizmor-site-afaisma.s3.us-east-1.amazonaws.com
BACKUP="$SITE/_work/backup_live_$(date +%Y-%m-%d_%H%M%S)"

fail() { echo "FAILED: $1"; exit 1; }

for page in privacy support; do
  [ -s "$SITE/$page.html" ] || fail "$SITE/$page.html is missing or empty"
  if grep -qiE "every[ -]?word" "$SITE/$page.html"; then fail "$page.html still contains the old name"; fi
  grep -q "Mizmor and Beside the Original</title>" "$SITE/$page.html" || fail "$page.html does not have the new title"
done

mkdir -p "$BACKUP" || fail "cannot create $BACKUP"
for page in privacy support; do
  curl -sS -f -o "$BACKUP/$page.html" "$BASE/$page.html" || fail "cannot back up the live $page.html"
  [ -s "$BACKUP/$page.html" ] || fail "the backup of $page.html is empty"
done
echo "Backup of the live pages: $BACKUP"

for page in privacy support; do
  aws s3 cp "$SITE/$page.html" "s3://$BUCKET/$page.html" --content-type "text/html; charset=utf-8" --cache-control "max-age=300" || fail "upload of $page.html"
done

for page in privacy support; do
  curl -sS -f -o "$BACKUP/$page.after.html" "$BASE/$page.html" || fail "cannot fetch the public $page.html after the upload"
  cmp -s "$SITE/$page.html" "$BACKUP/$page.after.html" || fail "the public $page.html is not equal to the local file"
done
echo "ALL DONE"
