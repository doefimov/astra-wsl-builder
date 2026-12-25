#!/usr/bin/env bash
set -euo pipefail

registry=https://registry.astralinux.ru
fetch() {
    curl -fsS --retry 3 --max-time 60 "$@"
}

latest() {
    local minor=$1 repo="astra/ubi1$1" token
    token=$(fetch "$registry/artifactory/api/docker/library/v2/token?service=registry.astralinux.ru&scope=repository:$repo:pull" | jq -er .token) || return 1
    fetch -H "Authorization: Bearer $token" "$registry/v2/library/$repo/tags/list" |
        jq -er --arg minor "$minor" '
            [.tags[] | select(test("^1[.]" + $minor + "[.](0|[1-9][0-9]*)$"))]
            | max_by(split(".")[2] | tonumber) // error("No stable tag for 1." + $minor)'
}

v17=$(latest 7)
v18=$(latest 8)

# Local builds use the same registry selection without requiring a GitHub account.
if [[ ${1:-} == --build ]]; then
    exec "${2:-make}" all ASTRA17="$v17" ASTRA18="$v18"
fi

if release=$(gh api "repos/$GITHUB_REPOSITORY/releases/latest"); then
    previous=$(jq -er .tag_name <<< "$release")
    changed=false
    for version in "$v17" "$v18"; do
        minor=${version:2:1}
        patch=$(jq -er --arg m "$minor" '
            [.assets[].name | capture("^AstraSE1" + $m + "-1[.]" + $m + "[.](?<patch>[0-9]+)-amd64[.]wsl$").patch]
            | if length == 1 then .[0] | tonumber else error("Expected one amd64 .wsl image for 1." + $m) end
        ' <<< "$release")
        if (( ${version##*.} < patch )); then
            echo "Refusing downgrade from 1.$minor.$patch to $version" >&2
            exit 1
        fi
        if (( ${version##*.} > patch )); then changed=true; fi
    done
else
    # A missing latest release is safe only in a repository with no releases.
    jq -e '.status == "404"' <<< "$release" >/dev/null
    gh api "repos/$GITHUB_REPOSITORY/releases" | jq -e '. == []' >/dev/null
    previous=
    changed=true
fi

echo "v17=$v17"
echo "v18=$v18"
day=$(date -u +wsl-%Y.%m.%d)
# Include tags left behind by deleted releases, even when the latest release is older.
revision=$(gh api "repos/$GITHUB_REPOSITORY/git/matching-refs/tags/$day." --paginate |
    jq -ser --arg prefix "$day." --arg previous "$previous" '
        [($previous, (.[][] | .ref | ltrimstr("refs/tags/")))
         | select(startswith($prefix)) | ltrimstr($prefix)
         | select(test("^[0-9]+$")) | tonumber]
        | (max // 0) + 1')
echo "tag=$day.$revision"
echo "changed=$changed"
