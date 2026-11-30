#!/usr/bin/env bash
# Org policy: GitHub-hosted runners are disabled, so every job must run on the
# self-hosted pools (runs-on: ["self-hosted","linux","x64","ctn-ci-small|large"]).
# Fails when a workflow file declares a non-self-hosted runs-on or names a
# GitHub-hosted runner image.
set -euo pipefail

root="${1:-.github/workflows}"
status=0
shopt -s nullglob
files=("$root"/*.yml "$root"/*.yaml)
if [ "${#files[@]}" -eq 0 ]; then
  echo "no workflow files under $root" >&2
  exit 1
fi

for file in "${files[@]}"; do
  # Drop full-line and trailing comments before matching.
  while IFS= read -r hit; do
    echo "::error file=$file::${hit}"
    status=1
  done < <(sed -E 's/(^|[[:space:]])#.*$//' "$file" | grep -nE '^[[:space:]]*runs-on:' | grep -v 'self-hosted' || true)
  while IFS= read -r hit; do
    echo "::error file=$file::GitHub-hosted runner image: ${hit}"
    status=1
  done < <(sed -E 's/(^|[[:space:]])#.*$//' "$file" | grep -nE '(ubuntu|windows|macos)-(latest|[0-9]+)' | grep -vE '^[0-9]+:[[:space:]]*(name|uses|runs-on):' || true)
done

if [ "$status" -ne 0 ]; then
  echo "Workflows must use self-hosted runners only (org policy)." >&2
fi
exit "$status"
