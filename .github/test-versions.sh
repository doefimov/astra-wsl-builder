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
date() { echo wsl-2000.01.02; }
gh() {
    case "$2" in
        repos/test/repo/git/matching-refs/tags/wsl-2000.01.02.)
            printf '%s\n' "${refs:-[]}"
            return ;;
        repos/test/repo/releases/latest)
            if [[ -n ${http_error:-} ]]; then
                printf '{"status":"%s"}\n' "$http_error"
                return 1
            fi ;;
        repos/test/repo/releases) echo "${releases:-[]}"; return ;;
        *) return 1 ;;
    esac
    printf '{"tag_name":"%s","assets":[{"name":"AstraSE17-1.7.%s-amd64.wsl"},{"name":"AstraSE18-1.8.7-amd64.wsl"},{"name":"BUILDINFO.txt"}]}\n' \
        "$tag" "$patch17"
}
export -f curl gh date

# Check the local build arguments without starting Docker.
bash .github/versions.sh --build echo | grep -Fx 'all ASTRA17=1.7.10 ASTRA18=1.8.7'

# First release, with a tag left behind by a previous attempt.
result=$(http_error=404 refs='[{"ref":"refs/tags/wsl-2000.01.02.1"}]' bash .github/versions.sh)
grep -Fx changed=true <<< "$result"
grep -Fx tag=wsl-2000.01.02.2 <<< "$result"

if http_error=500 bash .github/versions.sh || http_error=404 releases='[{}]' bash .github/versions.sh; then
    echo "Unexpected first release after a GitHub API error" >&2
    exit 1
fi

export tag=wsl-2000.01.01.12
result=$(patch17=9 bash .github/versions.sh)
grep -Fx v17=1.7.10 <<< "$result"
grep -Fx changed=true <<< "$result"
grep -Fx tag=wsl-2000.01.02.1 <<< "$result"

export tag=wsl-2000.01.02.1
result=$(patch17=10 bash .github/versions.sh)
grep -Fx changed=false <<< "$result"
grep -Fx tag=wsl-2000.01.02.2 <<< "$result"

# A deleted release can leave a tag behind. Take the numeric maximum across pages.
refs='[{"ref":"refs/tags/wsl-2000.01.02.9"},{"ref":"refs/tags/wsl-2000.01.02.30-rc"}]
[{"ref":"refs/tags/wsl-2000.01.02.10"}]'
result=$(refs="$refs" patch17=10 bash .github/versions.sh)
grep -Fx tag=wsl-2000.01.02.11 <<< "$result"

if result=$(patch17=11 bash .github/versions.sh 2>&1); then
    echo "Expected downgrade to fail" >&2
    exit 1
fi
grep -Fq 'Refusing downgrade' <<< "$result"

# Never start a build with a missing registry response.
curl() { return 22; }
export -f curl
if bash .github/versions.sh --build echo; then
    echo "Expected registry failure to stop the build" >&2
    exit 1
fi
