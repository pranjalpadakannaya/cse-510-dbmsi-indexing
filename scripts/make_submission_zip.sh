#!/usr/bin/env bash
# Build the artifact zip from the committed files of the current commit.
# Uncommitted changes, .git, .venv, caches and local outputs are left out.
#
#   scripts/make_submission_zip.sh            # writes dbmsi-artifact.zip
#   scripts/make_submission_zip.sh out.zip
set -euo pipefail
cd "$(dirname "$0")/.."

ZIP="${1:-dbmsi-artifact.zip}"
if ! git diff --quiet HEAD -- || [[ -n "$(git ls-files --others --exclude-standard)" ]]; then
    echo "warning: uncommitted changes are not included in the zip" >&2
fi
git archive --format=zip --prefix=cse-510-dbmsi-indexing/ -o "$ZIP" HEAD
echo "wrote $ZIP ($(du -h "$ZIP" | cut -f1)) from commit $(git rev-parse --short HEAD)"
