#!/usr/bin/env bash
# Print the build version. In GitHub Actions, also set VERSION and the step
# output "version". Development builds use the latest reachable release tag
# and the commit SHA.
#
# Usage: get-version.sh <ref_type> <ref_name> <commit_sha>
set -euo pipefail

ref_type="${1:?ref_type required}"
ref_name="${2:-}"
commit_sha="${3:?commit_sha required}"

if [[ "${ref_type}" == "tag" ]]; then
  VERSION="${ref_name:?ref_name required for a tag build}"
else
  # GitHub forks can omit upstream tags even when the release commits exist.
  base_version=$(git describe --first-parent --tags --abbrev=0 \
    --match '[0-9]*' --match 'v[0-9]*' --exclude '*-*' 2>/dev/null || printf '%s\n' 5.32.1)
  VERSION="${base_version#v}-dev+${commit_sha}"
fi

printf '%s\n' "$VERSION"
if [[ -n "${GITHUB_ENV:-}" ]]; then
  printf 'VERSION=%s\n' "$VERSION" >>"$GITHUB_ENV"
fi
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  printf 'version=%s\n' "$VERSION" >>"$GITHUB_OUTPUT"
fi
