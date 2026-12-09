#!/usr/bin/env bash
set -euo pipefail

version_file=.github/arm64-version
package_version=$(cat "$version_file")
upstream_version=$(gh api repos/timmo001/system-bridge/releases/latest --jq '.tag_name')
release_pattern='[0-9]+\.[0-9]+\.[0-9]+'
if [[ ! $upstream_version =~ ^$release_pattern$ || ! $package_version =~ ^$release_pattern-[1-9][0-9]*$ ]]; then
  echo "Expected a numeric upstream release and Debian package version." >&2
  exit 1
fi

current_version=${package_version%-*}
if [[ "$current_version" == "$upstream_version" ]] ||
   [[ $(printf '%s\n' "$current_version" "$upstream_version" | sort -V | tail -n 1) == "$current_version" ]]; then
  echo "ARM64 already tracks upstream $current_version."
  exit 0
fi

update_branch="arm64-upstream/$upstream_version"
package_version="$upstream_version-1"
if [[ $(gh pr list --repo "$GITHUB_REPOSITORY" --base arm64 --head "$update_branch" \
  --state all --limit 1 --json number --jq 'length') != 0 ]]; then
  echo "A pull request already exists for upstream $upstream_version."
  exit 0
fi

git fetch --no-tags https://github.com/timmo001/system-bridge.git "refs/tags/$upstream_version"
upstream_commit=$(git rev-parse 'FETCH_HEAD^{commit}')
if git ls-remote --exit-code --heads origin "refs/heads/$update_branch" >/dev/null; then
  git fetch --no-tags origin "refs/heads/$update_branch"
  git merge-base --is-ancestor "$upstream_commit" FETCH_HEAD
  git merge-base --is-ancestor HEAD FETCH_HEAD
  test "$(git show "FETCH_HEAD:$version_file")" = "$package_version"
else
  status=$?
  if [[ $status != 2 ]]; then
    exit "$status"
  fi
  git switch -c "$update_branch"
  if ! git merge --no-commit --no-ff "$upstream_commit"; then
    git rev-parse --verify -q MERGE_HEAD >/dev/null
  fi
  # This branch owns its CI. The upstream dev mirror carries upstream workflow edits.
  git restore --source=HEAD --staged --worktree -- .github/workflows
  if [ -n "$(git ls-files --unmerged)" ]; then
    echo "Upstream $upstream_version conflicts with the ARM64 fork. Resolve these paths before building:"
    git diff --name-only --diff-filter=U
    exit 1
  fi
  git diff --cached --exit-code HEAD -- .github/workflows
  printf '%s\n' "$package_version" > "$version_file"
  git add "$version_file"
  git commit -m "Build ARM64 packages from upstream $upstream_version"
  git push origin "HEAD:refs/heads/$update_branch"
fi

gh pr create --repo "$GITHUB_REPOSITORY" --base arm64 --head "$update_branch" \
  --title "Update ARM64 to System Bridge $upstream_version" \
  --body "Merge upstream System Bridge $upstream_version and build Debian ARM64 package $package_version. The fork keeps its existing workflows. Review the upstream changes and verify the package before publishing a release."
