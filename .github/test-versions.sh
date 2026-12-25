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
gh() {
    echo "{\"assets\":[{\"name\":\"AstraSE17-1.7.$patch17.zip\"},{\"name\":\"AstraSE18-1.8.7.zip\"}]}"
}
export -f curl gh

patch17=9 bash .github/versions.sh | grep -Fx changed=true
patch17=10 bash .github/versions.sh | grep -Fx changed=false
if patch17=11 bash .github/versions.sh; then
    echo "Expected downgrade to fail" >&2
    exit 1
fi
