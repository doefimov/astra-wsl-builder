#!/bin/sh
# Astra's serial-number probe misreads a trailing backslash. WSL passes the
# actual Windows path separately in the 9p options, which stay unchanged.
case "$1 $2 $3 $4" in
    "-i -t 9p "[A-Za-z]:\\)
        drive=${4%\\}
        shift 4
        set -- -i -t 9p "$drive/" "$@"
        ;;
esac
exec /bin/mount.astra "$@"
