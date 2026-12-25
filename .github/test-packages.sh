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
man -w bash ls apt
locale -a | grep -Fx en_US.utf8
locale -a | grep -Fx ru_RU.utf8
test -s /usr/share/locale/ru/LC_MESSAGES/coreutils.mo
