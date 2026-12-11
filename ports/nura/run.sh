#!/bin/sh
# Never run the simulator on the host filesystem.
set -eu
fail() { echo "$*" >&2; exit 1; }
[ "$(id -u)" != 0 ] || fail "Bitte als normaler Benutzer starten."
command -v bwrap >/dev/null || fail "Bitte bubblewrap installieren."
here=$(cd "$(dirname "$0")" && pwd)
bin=$here/phone-ui
[ -f "$bin" ] || bin=$here/../../.nura/build/sim/sim
[ -x "$bin" ] || fail "phone-ui fehlt oder ist nicht ausführbar. Archiv im Home-Verzeichnis entpacken."
runtime=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
case ${WAYLAND_DISPLAY:-} in
    /*) socket=$WAYLAND_DISPLAY ;;
    '') socket=''
        for candidate in "$runtime"/wayland-*; do
            [ -S "$candidate" ] || continue
            [ -z "$socket" ] || fail "Mehrere Wayland-Sitzungen. Bitte aus Catacomb starten."
            socket=$candidate
        done ;;
    *) socket=$runtime/$WAYLAND_DISPLAY ;;
esac
[ -S "$socket" ] || fail "Kein Wayland-Socket. Bitte Catacomb starten und dort ein Terminal öffnen."
# Keep the phone's /dev, /sys, network, system bus, secrets and home out of the demo.
exec bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --ro-bind /usr /usr --ro-bind /lib /lib --ro-bind /bin /bin \
    --ro-bind "$bin" /app/phone-ui --dev /dev --proc /proc \
    --tmpfs /sys --tmpfs /var/lib --tmpfs /tmp --perms 0700 --dir /run/ui \
    --ro-bind "$socket" /run/ui/wayland-0 \
    --ro-bind "$here/run.sh" /dev/.nura-preview \
    --ro-bind "$here/run.sh" /sys/.nura-preview \
    --ro-bind "$here/run.sh" /var/lib/.nura-preview \
    --symlink /bin/sh /tmp/terminal-shell --chdir /tmp \
    --setenv PATH /usr/bin:/bin --setenv HOME /tmp --setenv XDG_RUNTIME_DIR /run/ui \
    --setenv WAYLAND_DISPLAY wayland-0 --setenv SDL_VIDEO_DRIVER wayland \
    --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv GALLIUM_DRIVER llvmpipe \
    --setenv LP_NUM_THREADS 3 --setenv TZ CET-1CEST,M3.5.0,M10.5.0/3 \
    -- /app/phone-ui --scale 0.5 "$@"
