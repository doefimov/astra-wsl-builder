#!/usr/bin/env bash
set -euo pipefail

# Pin the selected tags before building so BUILDINFO describes the exact inputs.
pin() {
    local image="registry.astralinux.ru/library/astra/ubi$1:$2" digest
    digest=$(docker buildx imagetools inspect --format '{{.Manifest.Digest}}' "$image")
    [[ $digest =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "No digest for $image" >&2; return 1; }
    echo "$image@$digest"
}

base17=$(pin 17 "$ASTRA17")
base18=$(pin 18 "$ASTRA18")
make -j2 all BASE17="$base17" BASE18="$base18"

mkdir -p dist/release
cd dist/release
printf 'Commit: %s\nBase: %s\nBase: %s\n' "$GITHUB_SHA" "$base17" "$base18" > BUILDINFO.txt
for image in "AstraSE17-$ASTRA17" "AstraSE18-$ASTRA18"; do
    rootfs="../$image.wsl"
    printf '\n[%s]\n' "$image" >> BUILDINFO.txt
    tar -xOf "$rootfs" etc/astra_version | grep -Fx "${image#*-}"
    tar -xOf "$rootfs" var/lib/dpkg/status |
        awk '/^Package: / {pkg=$2} /^Version: / {print pkg, $2}' >> BUILDINFO.txt
    gzip -n -9 -c "$rootfs" > "$image-amd64.wsl"
done
sha256sum "AstraSE17-$ASTRA17-amd64.wsl" "AstraSE18-$ASTRA18-amd64.wsl" BUILDINFO.txt > SHA256SUMS

# Pass the small manifests between jobs without bundling the images in a ZIP.
if [[ -n ${GITHUB_OUTPUT:-} ]]; then
    {
        echo 'buildinfo<<END_INFO'
        cat BUILDINFO.txt
        echo 'END_INFO'
        echo 'checksums<<END_HASHES'
        cat SHA256SUMS
        echo 'END_HASHES'
    } >> "$GITHUB_OUTPUT"
fi
