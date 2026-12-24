#!/usr/bin/env bash
set -euo pipefail

distro=$1
if [[ -x /tmp/build-tools/bin/uv ]]; then
    export PATH="$HOME/.local/bin:$PATH"
    python3 --version
fi
out=$PWD/packages
mkdir -p "$out"
args=(-DWINUAE_LZMA_SDK_FETCH=ON -DWINUAE_UNIX_WITH_QT_DEFAULT_STYLE=ON)
# A repack tag such as WinUAE-v6.1.0-2 must upgrade the original
# package even when the emulator version itself has not changed.
revision=1
if [[ ${GITHUB_REF:-} =~ ^refs/tags/WinUAE-v[0-9]+\.[0-9]+\.[0-9]+-([0-9]+)$ ]]; then
    revision=${BASH_REMATCH[1]}
    args+=("-DCPACK_DEBIAN_PACKAGE_RELEASE=$revision")
fi
jobs=$(nproc)
case "$distro" in
    fedora45|tumbleweed)
        cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX=/usr "${args[@]}"
        cmake --build build --target winuae_unix_linux_package_metadata_check
        cmake --build build --parallel "$jobs"
        (cd build && cpack -G RPM -D CPACK_RPM_PACKAGE_RELEASE="$revision.$distro")
        rpms=(build/*.rpm)
        [[ ${#rpms[@]} == 1 ]]
        package=${rpms[0]}
        rpm -qpi "$package"
        rpm -qpl "$package" >build/contents
        if [[ $distro == fedora45 ]]; then
            dnf -y install "./$package"
        else
            zypper --non-interactive install --allow-unsigned-rpm "./$package"
        fi
        cp "$package" "$out/"
        ;;
    *)
        tools/debian-build-package.sh --build-dir "$PWD/build" --jobs "$jobs" -- "${args[@]}"
        debs=(build/*.deb)
        [[ ${#debs[@]} == 1 ]]
        package=${debs[0]}
        dpkg-deb --fsys-tarfile "$package" | tar -tf - >build/contents
        DEBIAN_FRONTEND=noninteractive apt-get install -y "./$package"
        version=$(dpkg-deb -f "$package" Version)
        arch=$(dpkg-deb -f "$package" Architecture)
        cp "$package" "$out/winuae_${version}_${distro}_${arch}.deb"
        ;;
esac

for plugin in qemu-uae.so FloppyBridge.so; do
    grep -F "/winuae/plugins/$plugin" build/contents
done
sounds=$(find /usr/lib* -type d -path '*/winuae/plugins/floppysounds' -print -quit)
tools/require-drive-sounds.sh "$sounds"
test -x /usr/bin/winuae
test ! -e /usr/bin/winuae_unix
WINUAE_EXE=/usr/bin/winuae timeout 5m sh tools/unix-smoke-config-roundtrip.sh
