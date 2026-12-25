#!/usr/bin/env bash
set -euo pipefail

registry=https://registry.astralinux.ru
fetch() {
    curl -fsS --retry 3 --max-time 60 "$@"
}

latest() {
    local repo="astra/ubi1$1" token
    token=$(fetch "$registry/artifactory/api/docker/library/v2/token?service=registry.astralinux.ru&scope=repository:$repo:pull" | jq -er .token)
    fetch -H "Authorization: Bearer $token" "$registry/v2/library/$repo/tags/list" |
        jq -er --arg prefix "1.$1." '
            [.tags[] | select(startswith($prefix) and test("^1[.][78][.][0-9]+$"))]
            | max_by(split(".")[2] | tonumber) // error("No stable tag for " + $prefix)'
}

v17=$(latest 7)
v18=$(latest 8)
echo "v17=$v17"
echo "v18=$v18"
echo "tag=astra-$v17-$v18"

assets=$(gh api "repos/$GITHUB_REPOSITORY/releases/latest" --jq '.assets[].name')
changed=false
for version in "$v17" "$v18"; do
    previous=$(echo "$assets" | grep -E "^AstraSE1${version:2:1}-1[.]${version:2:1}[.][0-9]+[.]zip$")
    previous=${previous%.zip}
    patch=${previous##*.}
    if (( ${version##*.} < patch )); then
        echo "Refusing downgrade from $previous to $version" >&2
        exit 1
    fi
    if (( ${version##*.} > patch )); then changed=true; fi
done
echo "changed=$changed"
