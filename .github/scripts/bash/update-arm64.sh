#!/usr/bin/env bash
set -euo pipefail

# Only the default branch can start a release. This job cannot write to GitHub.
version_file=.github/arm64-version
current=$(cat "$version_file")
stable=$(gh api repos/timmo001/system-bridge/releases/latest \
  --jq 'select(.draft == false and .prerelease == false) | .tag_name')
pattern='[0-9]+\.[0-9]+\.[0-9]+'
[[ $stable =~ ^$pattern$ && $current =~ ^$pattern-[1-9][0-9]*$ ]]
test "$(git rev-parse HEAD)" = "$GITHUB_SHA"

target="$stable-1"
if dpkg --compare-versions "${current%-*}" gt "$stable"; then
  echo "Refusing to roll back ARM64 $current to $stable."
  exit 1
fi
if [[ ${current%-*} == "$stable" ]]; then
  target=$current
  # Retry an interrupted publication only for an already promoted release tag.
  published=$(gh api "repos/$GITHUB_REPOSITORY/releases/latest" --jq .tag_name)
  if [[ $published == "arm64-$target" ]]; then
    echo "ARM64 $target is already published."
    exit 0
  fi
  test "$(git rev-parse "refs/tags/arm64-$target^{commit}")" = "$GITHUB_SHA"
fi

git fetch --no-tags https://github.com/timmo001/system-bridge.git "refs/tags/$stable"
upstream=$(git rev-parse 'FETCH_HEAD^{commit}')
if [[ $target != "$current" ]]; then
  git config user.name 'github-actions[bot]'
  git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
  if ! git merge --no-commit --no-ff "$upstream"; then
    git rev-parse --verify -q MERGE_HEAD >/dev/null
  fi
  # Keep the fork's workflows, release scripts and tag handling together.
  protected=(.github/workflows .github/scripts/bash/{update-arm64,publish-arm64,get-version}.sh)
  git restore --source=HEAD --staged --worktree -- "${protected[@]}"
  if [[ -n $(git ls-files --unmerged) ]]; then
    echo "Resolve the following merge conflicts before releasing $target:"
    git diff --name-only --diff-filter=U
    exit 1
  fi
  git diff --cached --exit-code HEAD -- "${protected[@]}"
  printf '%s\n' "$target" > "$version_file"
  git add "$version_file"
  git commit -m "Build ARM64 packages from upstream $stable"
  git bundle create "$RUNNER_TEMP/candidate.bundle" HEAD "^$GITHUB_SHA"
fi
git merge-base --is-ancestor "$upstream" HEAD
printf 'candidate=%s\nversion=%s\nupstream=%s\n' \
  "$(git rev-parse HEAD)" "$target" "$upstream" >> "$GITHUB_OUTPUT"
