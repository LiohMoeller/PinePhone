#!/bin/sh
# Native Alpine/Nura build of the built-in apps. Never build the firmware.
set -eu
cd "$(dirname "$0")/../.."
root=$PWD
out=$root/.nura
jobs=${JOBS:-3}
export LC_ALL=C
mkdir -p "$out"
for lib in lvgl litehtml; do
    recipe=external/package/$lib/$lib
    rev=$(awk '/_VERSION = / {print $3; exit}' "$recipe.mk")
    hash=$(awk '/^sha256/ {print $2; exit}' "$recipe.hash")
    [ "$lib" != lvgl ] || rev=v$rev
    archive=$out/$lib.tar.gz
    if [ ! -f "$archive" ]; then
        curl -fL --retry 2 "https://codeload.github.com/$lib/$lib/tar.gz/$rev" -o "$archive.part"
        mv "$archive.part" "$archive"
    fi
    echo "$hash  $archive" | sha256sum -c -
    if [ ! -f "$out/$lib/.patched-$hash" ]; then
        dir=$(mktemp -d "$out/src.XXXXXX")
        tar -xzf "$archive" -C "$dir" --strip-components=1
        for patchfile in external/patches/$lib/*.patch; do
            patch -s -d "$dir" -p1 < "$patchfile"
        done
        touch "$dir/.patched-$hash"
        if [ -e "$out/$lib" ]; then echo "Move .nura/$lib aside for the new version"; exit 1; fi
        mv "$dir" "$out/$lib"
    fi
done
sed -e 's/^#define LV_USE_DRAW_SW_ASM LV_DRAW_SW_ASM_NEON$/#define LV_USE_DRAW_SW_ASM LV_DRAW_SW_ASM_NONE/' \
    -e 's/^#define LV_USE_TEST 0$/#define LV_USE_TEST 1/' external/package/lvgl/lv_conf.h > "$out/conf.new"
cmp -s "$out/conf.new" "$out/lvgl/lv_conf.h" || cp "$out/conf.new" "$out/lvgl/lv_conf.h"
make -s -j"$jobs" -C "$out/lvgl" -f "$root/external/package/lvgl/Makefile.lib" \
    LV_CONF=lv_conf.h CFLAGS="$(pkg-config --cflags libdrm)" DESTDIR="$out/prefix" install
cmake -S "$out/litehtml" -B "$out/html" -DBUILD_SHARED_LIBS=OFF -DLITEHTML_BUILD_TESTING=OFF \
    -DCMAKE_INSTALL_PREFIX="$out/prefix/usr" -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_BUILD_TYPE=Release
cmake --build "$out/html" -j"$jobs"
cmake --install "$out/html"
export LVGL="$out/prefix"
export C_INCLUDE_PATH="$LVGL/usr/include"
export CPLUS_INCLUDE_PATH="$LVGL/usr/include"
export LIBRARY_PATH="$LVGL/usr/lib"
TESTS_LOCKED=1 make -s -C external/package/phone-ui/tests -j"$jobs" BUILD="$out/build" \
    SANITIZE= WARNINGS="-Wall -D_GNU_SOURCE= -DNURA_PREVIEW" EMOJI=/var/lib/emoji "$out/build/sim/sim"
