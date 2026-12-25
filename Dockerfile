ARG BASE_IMAGE=registry.astralinux.ru/library/astra/ubi18:1.8
FROM ${BASE_IMAGE} AS rootfs

RUN <<'EOF'
#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8

# UBI strips manuals and translations and disables safe dpkg writes.
rm -f /etc/dpkg/dpkg.cfg.d/docker-apt-speedup /etc/dpkg/dpkg.cfg.d/docker
apt-get -o Acquire::Retries=2 update

# Prefer UBI versions for stripped manuals and translations. If a version
# disappeared, let APT select a replacement from the configured repositories.
packages=$(dpkg-query -S '/usr/share/man/*/*.gz' '/usr/share/locale/*/LC_MESSAGES/*.mo' |
    awk -F': ' '$1 !~ / / { print $1 }' | sort -u)
available=$(xargs -r apt-cache madison <<< "$packages" | awk '$NF == "Packages" {print $1 "=" $3}')
test -n "$available"
xargs -r dpkg-query -W -f='${binary:Package} ${Version}\n' <<< "$packages" |
    while read -r name version; do
        if grep -Fxq "${name%%:*}=$version" <<< "$available"; then
            echo "$name=$version"
        else
            echo "UBI package $name=$version unavailable, requesting APT candidate" >&2
            echo "$name"
        fi
    done |
    xargs -r apt-get -o Acquire::Retries=2 install -y --no-install-recommends --no-remove --reinstall

apt-get -o Acquire::Retries=2 install -y --no-install-recommends --no-remove \
    bash bash-completion sudo passwd ca-certificates locales tzdata \
    less man-db nano procps iproute2 udev iputils-ping curl
apt-get check

sed -i -E 's/^# ((en_US|ru_RU)\.UTF-8 UTF-8)$/\1/' /etc/locale.gen
locale-gen
update-locale --reset LANG=C.UTF-8

# Keep the container service policy only while installing packages.
if [[ -f /usr/sbin/policy-rc.d ]] && grep -q 'Docker' /usr/sbin/policy-rc.d; then
    rm /usr/sbin/policy-rc.d
fi
rm -f /etc/apt/apt.conf.d/docker-*
apt-get clean
rm -rf /var/lib/apt/lists/*
install -d -m 0755 /var/lib/apt/lists/partial
EOF

ARG VERSION=18
COPY common/rootfs/ /
COPY astra${VERSION}/rootfs/ /
COPY astra${VERSION}/astra${VERSION}.ico /usr/lib/wsl/astra.ico

RUN chmod 0755 /usr/lib/wsl/oobe.sh && \
    chmod 0644 /etc/wsl.conf /etc/wsl-distribution.conf && \
    chown root:root /usr/lib/wsl/oobe.sh /etc/wsl.conf /etc/wsl-distribution.conf && \
    chmod 0644 /usr/lib/wsl/astra.ico && \
    chown root:root /usr/lib/wsl/astra.ico && \
    usermod -s /bin/bash root

# Keep the package-managed mount binary and its updates intact.
RUN if [ -f /usr/lib/wsl/mount.sh ]; then \
        dpkg-divert --local --add --rename --divert /bin/mount.astra /bin/mount && \
        install -m 0755 /usr/lib/wsl/mount.sh /bin/mount; \
    fi

# WSL generates the network configuration on startup.
FROM scratch
COPY --from=rootfs --exclude=etc/resolv.conf --exclude=etc/hosts --exclude=etc/hostname / /
