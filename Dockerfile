ARG BASE_IMAGE=registry.astralinux.ru/library/astra/ubi18:1.8
FROM ${BASE_IMAGE} AS rootfs

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    LANGUAGE=C.UTF-8

ARG VERSION=18
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        bash \
        bash-completion \
        sudo \
        passwd \
        ca-certificates \
        locales \
        tzdata \
        less \
        nano \
        procps \
        iproute2 \
        udev \
        iputils-ping \
        curl && \
    locale-gen en_US.UTF-8 C.UTF-8 && \
    update-locale LANG=C.UTF-8 LC_ALL=C.UTF-8 && \
    rm -rf /var/lib/apt/lists/* && \
    install -d -m 0755 /var/lib/apt/lists/partial

COPY common/rootfs/ /
COPY astra${VERSION}/rootfs/ /
COPY astra${VERSION}/astra${VERSION}.ico /usr/lib/wsl/astra.ico

RUN rm -f /etc/apt/apt.conf.d/docker-clean && \
    chmod 0755 /usr/lib/wsl/oobe.sh && \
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
