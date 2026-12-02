#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$ROOT_DIR/build"
# Read the install prefix from GAPLESS_NE_PREFIX first: exporting "PREFIX"
# breaks nvm and other tools that use it for their own purposes.
PREFIX="${GAPLESS_NE_PREFIX:-${PREFIX:-$HOME/.local}}"
APP_ID="com.github.gapless_ne.GaplessNeuro"
ICON_SIZES=(16 24 32 48 64 128 256)

# Detect executable name from meson.build project(...) declaration
detect_binary_name() {
    local name
    name="$(sed -nE "s/^[[:space:]]*['\"]([^'\"]+)['\"][[:space:]]*,[[:space:]]*\[.*$/\1/p" "$ROOT_DIR/meson.build" | head -n 1)"
    if [[ -z "$name" ]]; then
        name="gapless_ne"
    fi
    echo "$name"
}

# ALT Linux installs the C++ frontend as "g++-13" / "x86_64-alt-linux-g++"
# and does not create the unversioned "g++" symlink that Meson expects.
# Export an available C++ compiler so "./build.sh" works out of the box.
detect_cxx() {
    [[ -n "${CXX:-}" ]] && return 0
    local candidate
    for candidate in g++ c++ clang++ g++-14 g++-13 g++-12 \
                     x86_64-alt-linux-g++ x86_64-alt-linux-g++-13; do
        if command -v "$candidate" >/dev/null 2>&1; then
            export CXX="$candidate"
            return 0
        fi
    done
    echo "WARNING: no C++ compiler found (install gcc-c++ on ALT Linux, g++ on Debian/Fedora)." >&2
    return 0
}

ensure_setup() {
    local buildtype="${1:-debug}"
    detect_cxx
    # A previous "meson setup" may have failed (e.g. missing dependency) and
    # left a half-initialized directory without build.ninja: wipe and retry.
    if [[ -d "$BUILD_DIR" && ! -f "$BUILD_DIR/build.ninja" ]]; then
        rm -rf "$BUILD_DIR"
    fi
    if [[ ! -d "$BUILD_DIR" ]]; then
        meson setup "$BUILD_DIR" "$ROOT_DIR" --buildtype="$buildtype" --prefix="$PREFIX"
    elif [[ "$buildtype" == "release" ]]; then
        meson configure "$BUILD_DIR" --buildtype=release --prefix="$PREFIX"
    fi
}

compile_local_schemas() {
    if command -v glib-compile-schemas >/dev/null 2>&1 && [[ -d "$BUILD_DIR/data" ]]; then
        glib-compile-schemas "$BUILD_DIR/data"
    fi
}

install_desktop_and_icons() {
    local icon_dir="$PREFIX/share/icons/hicolor"
    local apps_dir="$PREFIX/share/applications"
    local schemas_dir="$PREFIX/share/glib-2.0/schemas"
    local desktop_file="$apps_dir/$APP_ID.desktop"
    local icon_src="$ROOT_DIR/data/icons/hicolor/scalable/apps/app.svg"

    # Generate raster PNG icon sizes when ImageMagick is available (similar to walky)
    if command -v magick >/dev/null 2>&1 && [[ -f "$icon_src" ]]; then
        for s in "${ICON_SIZES[@]}"; do
            mkdir -p "$icon_dir/${s}x${s}/apps"
            magick -background none "$icon_src" -resize "${s}x${s}" "$icon_dir/${s}x${s}/apps/$APP_ID.png"
        done
    elif command -v rsvg-convert >/dev/null 2>&1 && [[ -f "$icon_src" ]]; then
        for s in "${ICON_SIZES[@]}"; do
            mkdir -p "$icon_dir/${s}x${s}/apps"
            rsvg-convert -w "$s" -h "$s" "$icon_src" -o "$icon_dir/${s}x${s}/apps/$APP_ID.png"
        done
    fi

    # Update local caches
    if command -v gtk4-update-icon-cache >/dev/null 2>&1 && [[ -d "$icon_dir" ]]; then
        gtk4-update-icon-cache -f -t "$icon_dir" >/dev/null 2>&1 || true
    elif command -v gtk-update-icon-cache >/dev/null 2>&1 && [[ -d "$icon_dir" ]]; then
        gtk-update-icon-cache -f -t "$icon_dir" >/dev/null 2>&1 || true
    fi
    if command -v update-desktop-database >/dev/null 2>&1 && [[ -d "$apps_dir" ]]; then
        update-desktop-database "$apps_dir" >/dev/null 2>&1 || true
    fi
    if command -v glib-compile-schemas >/dev/null 2>&1 && [[ -d "$schemas_dir" ]]; then
        glib-compile-schemas "$schemas_dir" >/dev/null 2>&1 || true
    fi
}

usage() {
    cat <<EOF
Usage: $(basename "$0") <command> [args...]

Commands:
  build             Configure (debug) and compile the project (default)
  release           Configure (release) and compile the project
  test              Compile and run meson tests (desktop, schema, appstream)
  run [args...]     Build and run the binary with local compiled GSettings schemas
  install           Build release and install into GAPLESS_NE_PREFIX (default: ~/.local)
  clean             Remove the build directory
  help              Show this help message
EOF
}

CMD="${1:-build}"
shift || true

case "$CMD" in
    build)
        ensure_setup debug
        meson compile -C "$BUILD_DIR"
        compile_local_schemas
        ;;
    release)
        ensure_setup release
        meson compile -C "$BUILD_DIR"
        compile_local_schemas
        ;;
    test)
        ensure_setup debug
        meson compile -C "$BUILD_DIR"
        compile_local_schemas
        meson test -C "$BUILD_DIR" --print-errorlogs
        ;;
    run)
        ensure_setup debug
        meson compile -C "$BUILD_DIR"
        compile_local_schemas
        BIN_NAME="$(detect_binary_name)"
        GSETTINGS_SCHEMA_DIR="$BUILD_DIR/data" exec "$BUILD_DIR/src/$BIN_NAME" "$@"
        ;;
    install)
        ensure_setup release
        meson compile -C "$BUILD_DIR"
        meson install -C "$BUILD_DIR" --no-rebuild
        install_desktop_and_icons
        BIN_NAME="$(detect_binary_name)"
        echo "Installed release binary: $PREFIX/bin/$BIN_NAME"
        ;;
    clean)
        rm -rf "$BUILD_DIR"
        ;;
    help|-h|--help)
        usage
        ;;
    *)
        echo "Unknown command: $CMD" >&2
        usage >&2
        exit 1
        ;;
esac
