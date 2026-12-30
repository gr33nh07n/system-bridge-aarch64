#!/usr/bin/env bash
set -euo pipefail

# Run from the original checkout. Never execute candidate code with write access.
[[ $GH_REPO == gr33nh07n/system-bridge-aarch64 && $GITHUB_REF == refs/heads/arm64 ]]
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+-[1-9][0-9]*$ ]]
[[ $UPSTREAM =~ ^[0-9a-f]{40}$ && $CANDIDATE =~ ^[0-9a-f]{40}$ ]]
test "$(git rev-parse HEAD)" = "$GITHUB_SHA"
tag="arm64-$VERSION"
stable=${VERSION%-*}
if [[ $CANDIDATE != "$GITHUB_SHA" ]]; then
  git fetch --no-tags "$RUNNER_TEMP/candidate.bundle" HEAD
  test "$(git rev-parse FETCH_HEAD)" = "$CANDIDATE"
  test "$(git rev-parse "$CANDIDATE^1")" = "$GITHUB_SHA"
  test "$(git rev-parse "$CANDIDATE^2")" = "$UPSTREAM"
  git diff --exit-code HEAD "$CANDIDATE" -- .github/workflows .github/scripts/bash/{update-arm64,publish-arm64,get-version}.sh
else
  test "$(git rev-parse "refs/tags/$tag^{commit}")" = "$CANDIDATE"
fi
test "$(git show "$CANDIDATE:.github/arm64-version")" = "$VERSION"
git merge-base --is-ancestor "$UPSTREAM" "$CANDIDATE"

package="system-bridge_${VERSION}_arm64.deb"
(
  cd "$RUNNER_TEMP/package"
  test "$(dpkg-deb -f "$package" Package)" = system-bridge
  test "$(dpkg-deb -f "$package" Architecture)" = arm64
  test "$(dpkg-deb -f "$package" Version)" = "$VERSION"
  sha256sum "$package" | cmp - SHA256SUMS
  # Only the reviewed udev reload script may run as root during installation.
  test "$(dpkg-deb --ctrl-tarfile "$package" | tar -tf -)" = $'./\n./control\n./postinst'
  test "$(dpkg-deb -I "$package" postinst | sha256sum | cut -d' ' -f1)" = \
    2a7ea1d63bac92fd2f2b1abde4591dc34fc8d8116502e56fd460b356db671635
)

# Recheck both repositories after the build. Never replace a newer ref or public asset.
test "$(gh api repos/timmo001/system-bridge/releases/latest --jq \
  'select(.draft == false and .prerelease == false) | .tag_name')" = "$stable"
git fetch --no-tags https://github.com/timmo001/system-bridge.git "refs/tags/$stable"
test "$(git rev-parse 'FETCH_HEAD^{commit}')" = "$UPSTREAM"
test "$(git ls-remote --exit-code origin refs/heads/arm64 | cut -f1)" = "$GITHUB_SHA"
published=$(gh api "repos/$GH_REPO/releases/latest" --jq .tag_name)
[[ $published =~ ^arm64-[0-9]+\.[0-9]+\.[0-9]+-[1-9][0-9]*$ ]]
dpkg --compare-versions "$VERSION" gt "${published#arm64-}"
if [[ $CANDIDATE != "$GITHUB_SHA" ]]; then
  git push --atomic origin "$CANDIDATE:refs/heads/arm64" "$CANDIDATE:refs/tags/$tag"
fi

cd "$RUNNER_TEMP/package"
# Stage both assets privately. Only resume a draft created by this workflow.
marker="<!-- arm64-auto $CANDIDATE -->"
if draft=$(gh release view "$tag" --json isDraft,author,body); then
  jq -e --arg marker "$marker" \
    '.isDraft and .author.login == "github-actions[bot]" and (.body | contains($marker))' <<< "$draft" >/dev/null
else
  gh release create "$tag" --verify-tag --draft --title "System Bridge $VERSION for Debian ARM64" \
    --notes "Built for Debian 13 ARM64 from [System Bridge $stable](https://github.com/timmo001/system-bridge/releases/tag/$stable).

$marker"
fi
gh release upload "$tag" "$package" SHA256SUMS --clobber
release_id=$(gh release view "$tag" --json databaseId --jq .databaseId)
gh api "repos/$GH_REPO/releases/$release_id" | jq -e \
  --arg file "$package" --arg deb "sha256:$(cut -d' ' -f1 SHA256SUMS)" \
  --arg sums "sha256:$(sha256sum SHA256SUMS | cut -d' ' -f1)" \
  '.draft and (.assets | length == 2) and
   any(.assets[]; .name == $file and .digest == $deb and .state == "uploaded") and
   any(.assets[]; .name == "SHA256SUMS" and .digest == $sums and .state == "uploaded")' >/dev/null
gh release edit "$tag" --draft=false --latest
test "$(gh api "repos/$GH_REPO/releases/latest" --jq .tag_name)" = "$tag"
