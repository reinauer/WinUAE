#!/usr/bin/env bash
set -euo pipefail

# Run inside the target distribution. Keep native package dependencies
# on its own ABI, including the Qt platform plugins.
case "$1" in
    fedora45|tumbleweed)
        common=(gcc gcc-c++ make cmake git rpm-build file patch tar gzip xz
            python3 python3-pip meson libfdt-devel libpcap-devel
            'pkgconfig(sdl3)' 'pkgconfig(flac)' 'pkgconfig(freetype2)'
            'pkgconfig(alsa)' 'pkgconfig(glib-2.0)' 'pkgconfig(libpng)'
            'pkgconfig(gl)' 'pkgconfig(zlib)' 'pkgconfig(libavcodec)'
            'pkgconfig(libavformat)' 'pkgconfig(libswscale)' 'pkgconfig(libswresample)')
        if [[ $1 == fedora45 ]]; then
            dnf -y install "${common[@]}" pkgconf-pkg-config ninja-build qt6-qtbase-devel 7zip
        else
            zypper --non-interactive install --no-recommends "${common[@]}" \
                pkg-config ninja qt6-base-devel 7zip
        fi
        ;;
    ubuntu*|debian*)
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        apt-get install -y --no-install-recommends build-essential ca-certificates cmake \
            curl dpkg-dev file git libavcodec-dev libavformat-dev libavutil-dev \
            libasound2-dev libfdt-dev libflac-dev libfreetype-dev libgl-dev \
            libglib2.0-dev libpcap-dev libpng-dev libswresample-dev libswscale-dev \
            meson ninja-build patch pkg-config python3 python3-venv qt6-base-dev \
            xz-utils zlib1g-dev
        apt-get install -y --no-install-recommends 7zip ||
            apt-get install -y --no-install-recommends p7zip-full
        # QEMU 11.2 needs Python 3.12. Keep the build interpreter
        # separate from the distribution Python used by apt.
        if [[ $1 == debian12 || $1 == ubuntu22.04 ]]; then
            python3 -m venv /tmp/build-tools
            /tmp/build-tools/bin/pip install uv==0.9.18
            /tmp/build-tools/bin/uv python install 3.12 --default
            # Jammy CMake predates FetchContent DOWNLOAD_EXTRACT_TIMESTAMP.
            apt-get install -y --no-install-recommends liblua5.4-dev
        fi
        if apt-cache show libsdl3-dev >/dev/null 2>&1; then
            apt-get install -y --no-install-recommends libsdl3-dev
        else
            # Older distributions lack SDL3. Link it statically so the
            # package does not depend on an untracked local shared library.
            apt-get install -y --no-install-recommends libdecor-0-dev libdrm-dev \
                libegl-dev libgbm-dev libpulse-dev libudev-dev libwayland-dev \
                libx11-dev libxcursor-dev libxext-dev libxfixes-dev libxi-dev \
                libxkbcommon-dev libxrandr-dev libxss-dev libxtst-dev libx11-xcb-dev libxcb-xfixes0-dev
            git clone --depth 1 --branch release-3.4.8 \
                https://github.com/libsdl-org/SDL.git /tmp/SDL
            cmake -S /tmp/SDL -B /tmp/sdl-build -G Ninja -DCMAKE_BUILD_TYPE=Release \
                -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF
            cmake --build /tmp/sdl-build --parallel "$(nproc)"
            cmake --install /tmp/sdl-build
        fi
        ;;
    *) exit 2 ;;
esac
