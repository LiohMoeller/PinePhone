# PinePhone UI · Nura / Catacomb preview 0.2

This is a native musl/SDL3 Wayland client for the existing Catacomb session.
It uses the original LVGL home screen, keyboard, menu and built-in apps in a
single resizable window. The 720 × 1440 canvas is letterboxed. SDL translates
the primary finger to pointer events. The compositor keeps its own gestures.

## Run an extracted aarch64 preview

From its directory in a Catacomb terminal on Alpine edge / Nura:

    sh dependencies.sh
    sh run.sh

Only the first command installs packages (via apk). Run the second as the
desktop user. If WAYLAND_DISPLAY is absent, the launcher looks for a single
Wayland socket in the current user's runtime directory. It needs working
bubblewrap user namespaces. If startup fails, keep the error and do not run
the binary directly or as root. No services, login settings or firmware change.

Test the lower-right menu button, scrolling, Calculator, and typing in Notes.
Try the left edge to return, or use the visible back arrow. Close the window
in Catacomb. Example shortcut: sh run.sh --open Calculator

Everything entered in the preview is temporary. Use dummy data only. This is
an offline UI experiment. Radio, Wi-Fi, sensors, camera and sound devices are
absent or simulated. The status bar is synthetic. No emergency calls, real
messages, system PIN or device lock. No external plugins or real device files.
The simulator includes a terminal. The launcher isolates /dev, /sys, /var/lib,
home, network and the system bus, forwarding just the Wayland socket for UI.
Software rendering can be slow. This is not a replacement login session.

## Native build from the fork (regular user, clean checkout)

    sh ports/nura/dependencies.sh
    doas apk add build-base bash coreutils findutils tar patch cmake python3 pkgconf curl linux-headers util-linux sdl3-dev curl-dev alsa-lib-dev mesa-dev libdrm-dev dbus-dev mpg123-dev libpng-dev libjpeg-turbo-dev libwebp-dev
    sh ports/nura/build.sh
    sh ports/nura/run.sh

Use sudo instead of doas if needed. The script checks the upstream source
archive SHA-256 hashes, applies the firmware project's LVGL and litehtml
patches and builds the simulator target only. Default JOBS=3. Use a fresh
.nura directory after switching compiler, architecture or patch set.
Never run competing builds in the same directory.

## Test coverage

Alpine edge x86_64 GCC build and aarch64 Clang cross-build against Alpine
edge musl. Headless SDL dummy driver with Mesa software rendering and QEMU
user-mode on ARM64: home, menu via simulated tap, Calculator, Notes.
Real Wayland presentation, gestures, resource use and touch still require
a device test. Captures use NURA_CAPTURE=1 in a disposable test sandbox only.
The entry point refuses to write simulated device nodes without the launcher's
three markers. Keep the sandbox even when testing.

## Preview 0.2

The Nura software renderer flips rows before scaling and uses one explicit
2:1 portrait viewport (height:width) for presentation and pointer mapping.
On a resize the terminal prints window, output and destination dimensions.
Run the geometry test from the repository root with
`cc ports/nura/test-view.c -o /tmp/test-view && /tmp/test-view`.
The ARM64 frame test uses SDL's dummy driver with NURA_FRAME_TEST=1080x2080
in the isolated test environment and reads back the rendered output.
