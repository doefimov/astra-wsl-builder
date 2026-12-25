#!/usr/bin/env bash
set -euo pipefail

# Local fixtures keep the version checks independent of both external services.
export GITHUB_REPOSITORY=test/repo
curl() {
    case "$*" in
        */token\?*) echo '{"token":"fixture"}' ;;
        *ubi17/tags/list) echo '{"tags":["1.7.9","1.7.10","1.7.11.uu1","1.7.12-mg1","latest"]}' ;;
        *ubi18/tags/list) echo '{"tags":["1.8","1.8.7","1.9.0"]}' ;;
        *) return 1 ;;
    esac
}
date() { echo wsl-2026.12.25; }
gh() {
    printf '{"tag_name":"%s","assets":[{"name":"AstraSE17-1.7.%s%s"},{"name":"AstraSE18-1.8.7%s"},{"name":"SHA256SUMS"}]}\n' \
        "$tag" "$patch17" "$suffix" "$suffix"
}
export -f curl gh date

export tag=v1.0.0 suffix=.zip
result=$(patch17=9 bash .github/versions.sh)
grep -Fx previous17=1.7.9 <<< "$result"
grep -Fx v17=1.7.10 <<< "$result"
grep -Fx changed=true <<< "$result"
grep -Fx tag=wsl-2026.12.25.1 <<< "$result"

export tag=wsl-2026.12.25.1 suffix=-amd64.wsl
result=$(patch17=10 bash .github/versions.sh)
grep -Fx changed=false <<< "$result"
grep -Fx tag=wsl-2026.12.25.2 <<< "$result"
if patch17=11 bash .github/versions.sh; then
    echo "Expected downgrade to fail" >&2
    exit 1
fi

export tag=wsl-2026.12.24.12
result=$(patch17=10 bash .github/versions.sh)
grep -Fx tag=wsl-2026.12.25.1 <<< "$result"
