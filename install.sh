#!/usr/bin/env bash
# Gapless_ne (Gapless Neuro) installer.
#
#   ./install.sh                  interactive menu
#   ./install.sh local            install for the current user (~/.local, no root)
#   ./install.sh system           install system-wide (/usr, requires root)
#   ./install.sh uninstall        remove the current-user installation
#   ./install.sh uninstall-system remove the system installation (root)

set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="gapless_ne"
APP_ID="com.github.gapless_ne.GaplessNeuro"
ICON_SIZES=(16 24 32 48 64 128 256)

info() { echo "==> $*"; }
warn() { echo "!!! $*" >&2; }

update_caches() {
    local prefix="$1"
    local icon_dir="${prefix}/share/icons/hicolor"
    local apps_dir="${prefix}/share/applications"
    local schemas_dir="${prefix}/share/glib-2.0/schemas"

    if command -v glib-compile-schemas >/dev/null 2>&1 && [ -d "${schemas_dir}" ]; then
        glib-compile-schemas "${schemas_dir}" >/dev/null 2>&1 || true
    fi
    if command -v gtk4-update-icon-cache >/dev/null 2>&1 && [ -d "${icon_dir}" ]; then
        gtk4-update-icon-cache -f -t "${icon_dir}" >/dev/null 2>&1 || true
    elif command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -d "${icon_dir}" ]; then
        gtk-update-icon-cache -f -t "${icon_dir}" >/dev/null 2>&1 || true
    fi
    if command -v update-desktop-database >/dev/null 2>&1 && [ -d "${apps_dir}" ]; then
        update-desktop-database "${apps_dir}" >/dev/null 2>&1 || true
    fi
}

install_prebuilt() {
    local prefix="$1"
    local bin_path="${prefix}/bin/${APP_NAME}"

    # Some extractors (GUI archivers) drop the executable bit, so only require
    # the file to exist; "install -Dm755" below sets the mode explicitly.
    [ -f "bin/${APP_NAME}" ] || {
        warn "Prebuilt binary bin/${APP_NAME} not found."
        exit 1
    }
    if [ ! -x "bin/${APP_NAME}" ]; then
        info "Restoring executable permission on bin/${APP_NAME}"
        chmod +x "bin/${APP_NAME}"
    fi

    install -Dm755 "bin/${APP_NAME}" "${bin_path}"

    # Desktop entry (rewrite Exec= to match target prefix)
    if [ -f "share/applications/${APP_ID}.desktop" ]; then
        install -Dm644 "share/applications/${APP_ID}.desktop" "${prefix}/share/applications/${APP_ID}.desktop"
        sed -i -E "s|^Exec=.*|Exec=${bin_path} %U|" "${prefix}/share/applications/${APP_ID}.desktop"
    fi

    # D-Bus service (rewrite Exec= to match target prefix)
    if [ -f "share/dbus-1/services/${APP_ID}.service" ]; then
        install -Dm644 "share/dbus-1/services/${APP_ID}.service" "${prefix}/share/dbus-1/services/${APP_ID}.service"
        sed -i -E "s|^Exec=.*|Exec=${bin_path} --gapplication-service|" "${prefix}/share/dbus-1/services/${APP_ID}.service"
    fi

    # GSettings schema
    if [ -f "share/glib-2.0/schemas/${APP_ID}.gschema.xml" ]; then
        install -Dm644 "share/glib-2.0/schemas/${APP_ID}.gschema.xml" "${prefix}/share/glib-2.0/schemas/${APP_ID}.gschema.xml"
    fi

    # AppStream metadata
    if [ -f "share/metainfo/${APP_ID}.metainfo.xml" ]; then
        install -Dm644 "share/metainfo/${APP_ID}.metainfo.xml" "${prefix}/share/metainfo/${APP_ID}.metainfo.xml"
    fi

    # Icons (scalable, symbolic, and pre-rendered PNGs)
    if [ -d "share/icons/hicolor" ]; then
        (cd share/icons/hicolor && find . -type f | while IFS= read -r rel; do
            install -Dm644 "${rel}" "${prefix}/share/icons/hicolor/${rel#./}"
        done)
    fi

    # Locales
    if [ -d "share/locale" ]; then
        (cd share/locale && find . -type f -name "${APP_NAME}.mo" | while IFS= read -r rel; do
            install -Dm644 "${rel}" "${prefix}/share/locale/${rel#./}"
        done)
    fi

    update_caches "${prefix}"
}

uninstall_from_prefix() {
    local prefix="$1"
    local icon_dir="${prefix}/share/icons/hicolor"

    rm -f "${prefix}/bin/${APP_NAME}"
    rm -f "${prefix}/share/applications/${APP_ID}.desktop"
    rm -f "${prefix}/share/dbus-1/services/${APP_ID}.service"
    rm -f "${prefix}/share/glib-2.0/schemas/${APP_ID}.gschema.xml"
    rm -f "${prefix}/share/metainfo/${APP_ID}.metainfo.xml"
    rm -f "${icon_dir}/scalable/apps/${APP_ID}.svg"
    rm -f "${icon_dir}/symbolic/apps/${APP_ID}-symbolic.svg"
    for s in "${ICON_SIZES[@]}"; do
        rm -f "${icon_dir}/${s}x${s}/apps/${APP_ID}.png"
    done
    if [ -d "${prefix}/share/locale" ]; then
        find "${prefix}/share/locale" -type f -name "${APP_NAME}.mo" -delete 2>/dev/null || true
    fi

    update_caches "${prefix}"
}

install_local() {
    local prefix="${HOME}/.local"
    info "Installing Gapless NE for ${USER} into ${prefix}"
    if [ -f "meson.build" ] && [ -x "./build.sh" ]; then
        GAPLESS_NE_PREFIX="${prefix}" ./build.sh install
    else
        install_prebuilt "${prefix}"
    fi
    echo
    echo "Done."
    echo "  Binary:   ${prefix}/bin/${APP_NAME}"
    echo "  Launcher: ${prefix}/share/applications/${APP_ID}.desktop"
    echo "  Start from your application menu (Gapless NE) or run: ${APP_NAME}"
}

install_system() {
    if [ "$(id -u)" -ne 0 ]; then
        warn "System installation requires root."
        echo "  Run: sudo ./install.sh system" >&2
        exit 1
    fi
    info "Installing Gapless NE system-wide under /usr"
    if [ -f "meson.build" ] && [ -x "./build.sh" ]; then
        GAPLESS_NE_PREFIX="/usr" ./build.sh install
    else
        install_prebuilt "/usr"
    fi
    echo
    echo "Done."
    echo "  Binary:   /usr/bin/${APP_NAME}"
    echo "  Launcher: /usr/share/applications/${APP_ID}.desktop"
}

uninstall_local() {
    info "Removing current-user installation from ${HOME}/.local"
    uninstall_from_prefix "${HOME}/.local"
    echo "Done. Your GSettings preferences and playlists were kept."
}

uninstall_system() {
    if [ "$(id -u)" -ne 0 ]; then
        warn "Removing the system installation requires root."
        echo "  Run: sudo ./install.sh uninstall-system" >&2
        exit 1
    fi
    info "Removing system-wide installation from /usr"
    uninstall_from_prefix "/usr"
    echo "Done."
}

confirm_uninstall() {
    local answer
    echo
    echo "  This removes the binary, launcher, icons, locales, and schema"
    echo "  for the current user. Your playlists and music files are kept."
    printf "  Continue? [y/N]: "
    if ! read -r answer; then
        echo
        return 1
    fi
    case "${answer}" in
        y|Y|yes|YES) return 0 ;;
        *) echo "  Cancelled."; return 1 ;;
    esac
}

usage() {
    cat <<'USAGE'
Usage: ./install.sh [command]

Without a command an interactive menu is shown.

Commands:
  local             Install for the current user (~/.local, no root)
  system            Install system-wide under /usr (requires root)
  uninstall         Remove the current-user installation
  uninstall-system  Remove the system installation (requires root)
  help              Show this help

Examples:
  ./install.sh
  ./install.sh local
  sudo ./install.sh system
USAGE
}

interactive_menu() {
    local choice
    if [ ! -t 0 ]; then
        install_local
        return 0
    fi

    cat <<'MENU'

  Gapless NE (Gapless Neuro) installer

    1) Install for me        install into ~/.local (no root)
    2) Install system-wide   install under /usr (requires root)
    3) Uninstall             remove the current-user installation
    4) Uninstall system      remove the system installation (root)
    q) Quit

MENU

    while true; do
        printf "  Choose [1/2/3/4/q]: "
        if ! read -r choice; then
            echo
            return 0
        fi
        case "${choice}" in
            1|local)
                install_local
                return 0
                ;;
            2|system)
                install_system
                return 0
                ;;
            3|uninstall)
                if confirm_uninstall; then
                    uninstall_local
                fi
                return 0
                ;;
            4|uninstall-system)
                uninstall_system
                return 0
                ;;
            q|Q|quit|exit)
                echo "  Nothing to do."
                return 0
                ;;
            "") ;;
            *)
                echo "  Please choose 1, 2, 3, 4 or q."
                ;;
        esac
    done
}

case "${1:-menu}" in
    menu) interactive_menu ;;
    local) install_local ;;
    system) install_system ;;
    uninstall) uninstall_local ;;
    uninstall-system) uninstall_system ;;
    -h|--help|help) usage ;;
    *)
        echo "Unknown command: $1" >&2
        usage >&2
        exit 1
        ;;
esac
