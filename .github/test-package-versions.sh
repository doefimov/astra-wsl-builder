#!/usr/bin/env bash
set -euo pipefail

# Match apt-cache madison and dpkg-query output without contacting a repository.
available='bash | 5.2 | mirror main amd64 Packages
bash | 5.1 | mirror main amd64 Packages
curl | 8.0 | mirror main amd64 Packages
libapt | 1:2.0 | mirror main amd64 Packages'
installed='bash 5.1
curl 7.9
libapt:amd64 1:2.0'
result=$(awk -f build/select-packages.awk <(echo "$available") - <<< "$installed")
diff -u <(printf '%s\n' bash=5.1 curl libapt:amd64=1:2.0) - <<< "$result"

if awk -f build/select-packages.awk /dev/null - <<< "$installed" 2>/dev/null; then
    echo "Expected an empty package index to stop the build" >&2
    exit 1
fi
