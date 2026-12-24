#!/usr/bin/env bash
# Build the two patched Wine 11.0 libraries in a throwaway container. Output: build/out/.
# Doesn't install anything. Optional variables:
#   IMAGE=ubuntu:24.04    base image; its glibc must not be newer than yours
#   MIRROR=http://...     Ubuntu mirror
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
IMAGE="${IMAGE:-ubuntu:24.04}"; MIRROR="${MIRROR:-}"
TAR=wine-11.0.tar.xz
SHA=c07a6857933c1fc60dff5448d79f39c92481c1e9db5aa628db9d0358446e0701
mkdir -p build/out
[ -f build/$TAR ] || { curl -fL -o build/$TAR.part https://dl.winehq.org/wine/source/11.0/$TAR && mv build/$TAR.part build/$TAR; }
echo "$SHA  build/$TAR" | sha256sum -c

docker run --rm -i -v "$PWD/build:/w:ro" -v "$PWD/patches:/p:ro" -v "$PWD/build/out:/out" \
    -e MIRROR="$MIRROR" -e TAR="$TAR" -e OWNER="$(id -u):$(id -g)" "$IMAGE" bash -s <<'INSIDE'
set -e; export DEBIAN_FRONTEND=noninteractive
trap 'chown -R "$OWNER" /out' EXIT
[ -z "$MIRROR" ] || sed -i -E "s#http://(archive|security)\.ubuntu\.com/ubuntu/?#$MIRROR#" /etc/apt/sources.list.d/ubuntu.sources
apt-get update -qq
apt-get install -y -qq --no-install-recommends gcc make flex bison pkg-config patch xz-utils \
    gcc-mingw-w64-x86-64-win32 gcc-mingw-w64-i686-win32 libfreetype-dev libfontconfig-dev \
    libx11-dev libxext-dev libxrandr-dev libxrender-dev libxi-dev libxcursor-dev libxfixes-dev \
    libxinerama-dev libxcomposite-dev libxxf86vm-dev libgl-dev libegl-dev libvulkan-dev libdbus-1-dev \
    libgnutls28-dev libwayland-dev libxkbcommon-dev libxkbregistry-dev libudev-dev libunwind-dev \
    libpulse-dev >/out/apt.log 2>&1
mkdir -p /src /b; tar xf "/w/$TAR" -C /src --strip-components=1
for p in /p/*.patch; do echo ">> $(basename "$p")"; patch -p1 -d /src <"$p"; done
cd /b
echo ">> configure"; /src/configure --enable-archs=i386,x86_64 CFLAGS="-O2 -g" >/out/configure.log 2>&1
echo ">> make"; nice make -j"$(nproc)" dlls/win32u/win32u.so dlls/winex11.drv/winex11.so >/out/make.log 2>&1
for f in win32u/win32u.so winex11.drv/winex11.so; do
    strip --strip-debug -o "/out/$(basename "$f")" "dlls/$f"; chmod 644 "/out/$(basename "$f")"
done
INSIDE
ls -l build/out/*.so
