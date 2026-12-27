#!/usr/bin/env bash
# Fails when the branch changes the Rule book's document without raising its
# version above main's (CLAUDE.md, Code layout). Two branches that each raise it
# from the same version merge without a conflict, and two different documents
# would then carry one version. It compares with origin/main as last fetched, so
# a checkout without it, such as CI's of a PR, has nothing to compare with.
# make check runs it.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/lib/testing.sh"
root=$(cd "$here/../.." && pwd)

document=Core/Sources/NWACore/Resources/rule-book.v1.json

# above_main <repo> succeeds when the document in the repo's working tree is the
# one the branch started from, or main's, or has a version above main's.
above_main() {
  local base version main_version
  base=$(git -C "$1" merge-base HEAD origin/main)
  git -C "$1" diff --quiet "$base" -- "$document" && return
  git -C "$1" diff --quiet origin/main -- "$document" && return
  version=$(jq .version "$1/$document")
  main_version=$(git -C "$1" show "origin/main:$document" | jq .version)
  [ "$version" -gt "$main_version" ]
}

# Git reads no config of this machine's in the repo of the test's own.
own_git() {
  GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 git -C "$repo" \
    -c user.name=Test -c user.email=test@example.com "$@"
}
# enters <version> <water> writes a document of that version with that Water.
enters() { jq -n --argjson version "$1" --arg water "$2" '{version: $version, waters: [$water]}' >"$repo/$document"; }

# main raises the version from 8 to 9 after the branch has started.
repo=$tmp/repo
mkdir -p "$repo/$(dirname "$document")"
own_git init -q -b main
enters 8 'Old Lake'
own_git add -A
own_git commit -qm 'the document'
own_git branch ticket
enters 9 'River'
own_git commit -qam 'the river'
own_git update-ref refs/remotes/origin/main main
own_git switch -q ticket

check "a branch that leaves the document alone passes, also when main has moved on" above_main "$repo"
enters 8 'New Lake'
check "a change that keeps the version fails" fails above_main "$repo"
enters 9 'New Lake'
check "so does one that raises it to the version main has by now" fails above_main "$repo"
enters 10 'New Lake'
check "one that raises it above main's passes" above_main "$repo"
enters 9 'River'
check "and so does main's own document" above_main "$repo"

if git -C "$root" rev-parse --verify -q origin/main >/dev/null; then
  check "the Rule book's version is above main's where the branch changes the document" above_main "$root"
else
  echo "skip the Rule book's version: this checkout has no origin/main"
fi

finish
