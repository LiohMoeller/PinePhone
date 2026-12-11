#!/bin/sh
set -eu
set -- bubblewrap sdl3 wayland-libs-client wayland-libs-cursor wayland-libs-egl \
  libxkbcommon xkeyboard-config mesa-dri-gallium mesa-gbm mesa-egl mesa-gles mesa-gl \
  libpng libjpeg-turbo libwebp libdrm mpg123-libs zlib alsa-lib dbus-libs libstdc++ libcurl libgcc
if [ "$(id -u)" = 0 ]; then exec apk add "$@"; fi
if command -v doas >/dev/null; then exec doas apk add "$@"; fi
exec sudo apk add "$@"
