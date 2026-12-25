# First input: apt-cache madison. Only binary packages are installable.
FILENAME == ARGV[1] {
    if ($NF == "Packages") {
        available[$1, $3] = 1
        indexed = 1
    }
    next
}

# Second input: dpkg-query. Keep the architecture qualifier in APT requests.
{
    if (!indexed) {
        print "Empty APT package index" > "/dev/stderr"
        exit 1
    }
    name = $1
    sub(/:.*/, "", name)
    if ((name, $2) in available)
        print $1 "=" $2
    else {
        print "UBI package " $1 "=" $2 " unavailable, requesting APT candidate" > "/dev/stderr"
        print $1
    }
}
