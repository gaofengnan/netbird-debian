#!/bin/bash
# Build the netbird binary packages (.deb), one per architecture for every suite,
# from upstream's release tarballs.
#
# Upstream's Linux builds are static Go binaries (no libc dependency), so one
# package per architecture installs and runs on every suite. The package adds
# a systemd unit for the client daemon (what `netbird service install`
# generates) and maintainer scripts that enable and start it.
#
# Upstream ships no man page and no completion files; the completions are
# generated with `netbird completion <shell>`, run from the build host's own
# architecture build (the target binary may not run here, e.g. arm64).
#
# Produces: netbird_<ver>-<build>~gaofn_<arch>.deb
#
# Usage: ./build_debian.sh <netbird_version> <build_version> [amd64|arm64|i386|armhf|all]
set -euo pipefail

netbird_VERSION="${1:-}"
BUILD_VERSION="${2:-}"
ARCH="${3:-all}"

if [ -z "$netbird_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <netbird_version> <build_version> [architecture]" >&2
    echo "Example: $0 0.86.0 1 all" >&2
    echo "Supported architectures: amd64, arm64, i386, armhf, all" >&2
    exit 1
fi

# Debian architecture -> upstream asset arch (netbird_<ver>_linux_<x>.tar.gz).
# Upstream's armv6 build (GOARM=6, static) runs on armhf.
get_upstream_arch() {
    case "$1" in
        amd64) echo "amd64" ;;
        arm64) echo "arm64" ;;
        i386)  echo "386" ;;
        armhf) echo "armv6" ;;
        *) echo "" ;;
    esac
}

# Download and unpack netbird_<ver>_linux_<x>.tar.gz (flat: netbird, LICENSE,
# LICENSES/, README.md, changelog.yml)
# into netbird-linux-<arch>/.
fetch() {
    local arch=$1 up dir
    up=$(get_upstream_arch "$arch")
    dir="netbird-linux-${arch}"
    rm -rf "$dir" && mkdir "$dir"
    if ! wget -q "https://github.com/netbirdio/netbird/releases/download/v${netbird_VERSION}/netbird_${netbird_VERSION}_linux_${up}.tar.gz" -O "$dir.tar.gz"; then
        echo "❌ Failed to download netbird_${netbird_VERSION}_linux_${up}.tar.gz" >&2
        return 1
    fi
    tar -xzf "$dir.tar.gz" -C "$dir"
    rm -f "$dir.tar.gz"
    if [ ! -f "$dir/netbird" ]; then
        echo "❌ Unexpected tarball layout: netbird not found in netbird_${netbird_VERSION}_linux_${up}.tar.gz" >&2
        return 1
    fi
}

# Completions are the same for every arch: generate them once with a binary
# this host can run.
generate_completions() {
    local host_arch
    case "$(uname -m)" in
        x86_64) host_arch=amd64 ;;
        aarch64) host_arch=arm64 ;;
        *) echo "❌ Can't generate completions on $(uname -m)" >&2; return 1 ;;
    esac
    fetch "$host_arch"
    rm -rf completions && mkdir completions
    "netbird-linux-${host_arch}/netbird" completion bash </dev/null > completions/netbird
    "netbird-linux-${host_arch}/netbird" completion fish </dev/null > completions/netbird.fish
    "netbird-linux-${host_arch}/netbird" completion zsh  </dev/null > completions/_netbird
    grep -q '^#compdef netbird' completions/_netbird
    rm -rf "netbird-linux-${host_arch}"
}

build_architecture() {
    local build_arch=$1
    local dir="netbird-linux-${build_arch}"
    if [ -z "$(get_upstream_arch "$build_arch")" ]; then
        echo "❌ Unsupported architecture: $build_arch (netbird-debian ships amd64, arm64, i386, armhf)" >&2
        return 1
    fi

    echo "Building for architecture: $build_arch"
    fetch "$build_arch"
    cp -r completions "$dir/completions"

    # One package for every suite; ~gaofn keeps it below a distro's own build.
    FULL_VERSION="${netbird_VERSION}-${BUILD_VERSION}~gaofn_${build_arch}"
    echo "  Building $FULL_VERSION"

    docker build . -t "netbird-$build_arch" \
        --build-arg netbird_VERSION="$netbird_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg NETBIRD_RELEASE="$dir"

    id="$(docker create "netbird-$build_arch")"
    docker cp "$id:/netbird_$FULL_VERSION.deb" - > "./netbird_$FULL_VERSION.deb"
    docker rm "$id" > /dev/null
    # docker cp streams a tar; unpacking it leaves the real .deb in place (trap 5)
    tar -xf "./netbird_$FULL_VERSION.deb"

    rm -rf "$dir"
    echo "✅ Successfully built for $build_arch"
}

generate_completions

if [ "$ARCH" = "all" ]; then
    # Upstream publishes amd64, arm64, 386 and armv6 Linux client builds.
    for build_arch in amd64 arm64 i386 armhf; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="
        build_architecture "$build_arch"
        echo ""
    done
    echo "🎉 All architectures built successfully!"
    ls -la netbird_*.deb
else
    build_architecture "$ARCH"
fi
rm -rf completions
