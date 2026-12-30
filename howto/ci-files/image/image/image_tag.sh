#!/bin/sh
# Print the name of the image that belongs to these files: env-<12 characters>.
#
# It is a fingerprint of the three files that decide what is in the image.
# Another renv.lock gives another name, so an old image is never used by
# mistake.
set -e
cd "$(dirname "$0")/.."
files="image/Dockerfile image/Dockerfile.dockerignore renv.lock"
for file in $files; do
  [ -f "$file" ] || { echo "Not found: $file" >&2; exit 1; }
done
if command -v sha256sum > /dev/null 2>&1; then
  # shellcheck disable=SC2086
  hash=$(cat $files | sha256sum)
else
  # shellcheck disable=SC2086
  hash=$(cat $files | shasum -a 256)
fi
echo "env-$(echo "$hash" | cut -c1-12)"
