#!/usr/bin/env bash
# Gapless_ne (Gapless Neuro) release packaging:
#   clean release build -> tests -> stage files -> strip -> tar.gz -> SHA-256.
#
#   ./package-release.sh            — use the version from meson.build
#   ./package-release.sh 4.8.2-ne   — validate against meson.build version
#   VERSION=v4.8.2-ne ./package-release.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

APP_NAME="gapless_ne"
APP_ID="com.github.gapless_ne.GaplessNeuro"
DIST_DIR="${SCRIPT_DIR}/dist"
BUILD_DIR="${SCRIPT_DIR}/build"
ICON_SIZES=(16 24 32 48 64 128 256)

[ -f "meson.build" ] && [ -d "src" ] && [ -d "data" ] || {
    echo "Error: run this script from a Gapless_ne source checkout." >&2
    exit 1
}

# --- version ---------------------------------------------------------------

MESON_VERSION="$(sed -nE "s/^[[:space:]]*version:[[:space:]]*'([^']+)'.*$/\1/p" meson.build | head -n 1)"
[ -n "${MESON_VERSION}" ] || {
    echo "Error: could not detect project version from meson.build." >&2
    exit 1
}

if [ -n "${1:-}" ]; then
    VERSION="$1"
elif [ -n "${VERSION:-}" ]; then
    :
else
    VERSION="${MESON_VERSION}"
fi

VERSION="$(echo "${VERSION}" | xargs)"
case "${VERSION}" in
    v*) ;;
    *) VERSION="v${VERSION}" ;;
esac

if [[ ! "${VERSION}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.-]+)?$ ]]; then
    echo "Error: '${VERSION}' is not a valid release version." >&2
    echo "       Expected a semantic version such as 4.8.2-ne or v4.8.2-ne." >&2
    exit 1
fi

BARE_VERSION="${VERSION#v}"
if [ "${BARE_VERSION}" != "${MESON_VERSION}" ]; then
    echo "Error: requested version '${BARE_VERSION}' does not match meson.build ('${MESON_VERSION}')." >&2
    echo "       Bump meson.build (and metainfo/tests) first before packaging." >&2
    exit 1
fi

ARCH="$(uname -m)"
RELEASE_TAG="${APP_NAME}-${VERSION}-linux-${ARCH}"
STAGE_DIR="${DIST_DIR}/${RELEASE_TAG}"
DESTDIR_STAGE="${DIST_DIR}/.stage-root"
ARCHIVE_NAME="${RELEASE_TAG}.tar.gz"
ARCHIVE_PATH="${DIST_DIR}/${ARCHIVE_NAME}"

echo "=================================================="
echo " Preparing release package: ${RELEASE_TAG}"
echo "=================================================="

# --- 1. build & test -------------------------------------------------------

echo "==> Building release binary and running test suite..."
if [ -d "${BUILD_DIR}" ]; then
    meson configure "${BUILD_DIR}" --buildtype=release --prefix="${HOME}/.local"
else
    meson setup "${BUILD_DIR}" "${SCRIPT_DIR}" --buildtype=release --prefix="${HOME}/.local"
fi
meson compile -C "${BUILD_DIR}"
if command -v glib-compile-schemas >/dev/null 2>&1 && [ -d "${BUILD_DIR}/data" ]; then
    glib-compile-schemas "${BUILD_DIR}/data"
fi
meson test -C "${BUILD_DIR}" --print-errorlogs

# --- 2. staging ------------------------------------------------------------

echo "==> Staging release files..."
rm -rf "${STAGE_DIR}" "${DESTDIR_STAGE}"
mkdir -p "${STAGE_DIR}" "${DESTDIR_STAGE}"

# Install into a temporary DESTDIR so Meson collects binary, desktop, service,
# schema, metainfo, icons, and all 36 compiled .mo translations cleanly.
DESTDIR="${DESTDIR_STAGE}" meson install -C "${BUILD_DIR}" --no-rebuild --skip-subprojects

STAGED_PREFIX="${DESTDIR_STAGE}${HOME}/.local"
[ -x "${STAGED_PREFIX}/bin/${APP_NAME}" ] || {
    echo "Error: staged binary ${STAGED_PREFIX}/bin/${APP_NAME} not found." >&2
    exit 1
}

cp -a "${STAGED_PREFIX}/bin" "${STAGE_DIR}/bin"
cp -a "${STAGED_PREFIX}/share" "${STAGE_DIR}/share"

# Strip release binary
if command -v strip >/dev/null 2>&1; then
    strip --strip-unneeded "${STAGE_DIR}/bin/${APP_NAME}" 2>/dev/null || true
fi

# Generate raster PNG icon sizes into staged share/icons/hicolor
ICON_SRC="${SCRIPT_DIR}/data/icons/hicolor/scalable/apps/app.svg"
ICON_DIR="${STAGE_DIR}/share/icons/hicolor"
if command -v magick >/dev/null 2>&1 && [ -f "${ICON_SRC}" ]; then
    for s in "${ICON_SIZES[@]}"; do
        mkdir -p "${ICON_DIR}/${s}x${s}/apps"
        magick -background none "${ICON_SRC}" -resize "${s}x${s}" "${ICON_DIR}/${s}x${s}/apps/${APP_ID}.png"
    done
elif command -v rsvg-convert >/dev/null 2>&1 && [ -f "${ICON_SRC}" ]; then
    for s in "${ICON_SIZES[@]}"; do
        mkdir -p "${ICON_DIR}/${s}x${s}/apps"
        rsvg-convert -w "${s}" -h "${s}" "${ICON_SRC}" -o "${ICON_DIR}/${s}x${s}/apps/${APP_ID}.png"
    done
fi

# Remove machine-local cache files that must be regenerated on target install
rm -f "${STAGE_DIR}/share/glib-2.0/schemas/gschemas.compiled"
rm -f "${STAGE_DIR}/share/icons/hicolor/icon-theme.cache"
rm -f "${STAGE_DIR}/share/applications/mimeinfo.cache"

cp -p "install.sh" "${STAGE_DIR}/install.sh"
chmod 755 "${STAGE_DIR}/install.sh"

for f in README.md README_ru.md COPYING; do
    if [ -e "${f}" ]; then
        cp -p "${f}" "${STAGE_DIR}/${f}"
    fi
done

rm -rf "${DESTDIR_STAGE}"

# --- 3. archive ------------------------------------------------------------

echo "==> Creating ${ARCHIVE_NAME}..."
mkdir -p "${DIST_DIR}"
tar -czf "${ARCHIVE_PATH}" -C "${DIST_DIR}" "${RELEASE_TAG}"

if command -v sha256sum >/dev/null 2>&1; then
    (cd "${DIST_DIR}" && sha256sum "${ARCHIVE_NAME}" > "${ARCHIVE_NAME}.sha256")
fi

rm -rf "${STAGE_DIR}"

# --- 4. summary ------------------------------------------------------------

echo ""
echo "=================================================="
echo "Release package ready."
echo "=================================================="
echo "  Archive:  ${ARCHIVE_PATH}"
echo "  Size:     $(du -h "${ARCHIVE_PATH}" | cut -f1)"
if [ -f "${ARCHIVE_PATH}.sha256" ]; then
    echo "  SHA256:   $(cut -d' ' -f1 < "${ARCHIVE_PATH}.sha256")"
fi
echo ""
echo "To install from the archive:"
echo "  tar -xzf ${ARCHIVE_NAME}"
echo "  cd ${RELEASE_TAG}"
echo "  ./install.sh local"
echo "=================================================="
