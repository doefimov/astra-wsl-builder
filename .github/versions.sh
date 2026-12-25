#!/usr/bin/env bash
set -euo pipefail

registry=https://registry.astralinux.ru
fetch() {
    curl -fsS --retry 3 --max-time 60 "$@"
}

latest() {
    local minor=$1 repo="astra/ubi1$1" token
    token=$(fetch "$registry/artifactory/api/docker/library/v2/token?service=registry.astralinux.ru&scope=repository:$repo:pull" | jq -er .token)
    fetch -H "Authorization: Bearer $token" "$registry/v2/library/$repo/tags/list" |
        jq -er --arg minor "$minor" '
            [.tags[] | select(test("^1[.]" + $minor + "[.](0|[1-9][0-9]*)$"))]
            | max_by(split(".")[2] | tonumber) // error("No stable tag for 1." + $minor)'
}

v17=$(latest 7)
v18=$(latest 8)
assets=$(gh api "repos/$GITHUB_REPOSITORY/releases/latest")

changed=false
for version in "$v17" "$v18"; do
    minor=${version:2:1}
    patch=$(jq -er --arg m "$minor" '
        [.assets[].name | capture("^AstraSE1" + $m + "-1[.]" + $m + "[.](?<patch>[0-9]+)[.]zip$").patch]
        | if length == 1 then .[0] | tonumber else error("Expected one ZIP for 1." + $m) end
    ' <<< "$assets")
    if (( ${version##*.} < patch )); then
        echo "Refusing downgrade from 1.$minor.$patch to $version" >&2
        exit 1
    fi
    if (( ${version##*.} > patch )); then changed=true; fi
done

echo "v17=$v17"
echo "v18=$v18"
echo "tag=astra-$v17-$v18"
echo "changed=$changed"
