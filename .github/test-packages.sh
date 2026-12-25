#!/bin/bash
set -euo pipefail
export LC_ALL=C

# Test the installed system before the WSLg test adds any packages.
flags=$(dpkg --force-help | tail -n 1)
if [[ $flags == *unsafe-io* ]]; then
    echo "dpkg unsafe-io is enabled" >&2
    exit 1
fi
test ! -e /usr/sbin/policy-rc.d
test ! -e /usr/lib/wsl/mount.sh
for file in /usr/share/doc/astra-wsl-builder/{LICENSE,NOTICE}; do
    [[ -s $file && -r $file ]]
done
man -w sudo nano
locale -a | grep -Fx en_US.utf8
locale -a | grep -Fx ru_RU.utf8
