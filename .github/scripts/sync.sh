#!/bin/bash
# Mirror GitLab into this repository and print what has to be built.
# Env: GH_REMOTE, REF, MR (the last two are only set for manual runs).
set -euo pipefail

GITLAB=https://gitlab.com/ubports/development/apps/teleports.git

git init -q --bare mirror.git
cd mirror.git
git fetch -q "$GITLAB" '+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*'
# Never let an upstream branch replace the one holding the workflows.
git update-ref -d refs/heads/github-ci

old=$(git ls-remote "$GH_REMOTE")
old_sha() { awk -v r="$1" '$2 == r { print $1 }' <<<"$old"; }

target() { jq -nc --arg name "$1" --arg sha "$2" '{name: $name, sha: $sha}'; }

# Manual runs push only what they build. Pushing main here would hide its new
# commits from the next scheduled run.
if [[ -n ${MR:-} ]]; then
    [[ $MR =~ ^[0-9]+$ ]] || { echo "Bad merge request number: $MR" >&2; exit 1; }
    git fetch -q "$GITLAB" "refs/merge-requests/$MR/head"
    sha=$(git rev-parse FETCH_HEAD)
    git push -q "$GH_REMOTE" "+$sha:refs/heads/mr/$MR" >&2
    target "mr-$MR" "$sha" | jq -sc .
    exit
elif [[ -n ${REF:-} ]]; then
    sha=$(git rev-parse --verify --end-of-options "$REF^{commit}" | tail -n1)
    git push -q "$GH_REMOTE" "+$sha:refs/heads/manual" >&2
    target "${REF//\//-}" "$sha" | jq -sc .
    exit
fi

targets=
for ref in refs/heads/main $(git for-each-ref --format='%(refname)' refs/tags); do
    [[ $(old_sha "$ref") == "$(git rev-parse "$ref")" ]] && continue
    targets+=$(target "$(basename "$ref")" "$(git rev-parse "$ref^{commit}")")
done

git push -q "$GH_REMOTE" '+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*' >&2

# A release tag usually points at main, build that commit once.
jq -sc 'unique_by(.sha)' <<<"$targets"
