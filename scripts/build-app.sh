#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="MacMagnet"
EXECUTABLE_NAME="MacMagnetApp"
BUILD_CONFIG="${BUILD_CONFIG:-release}"
DIST_DIR="${ROOT_DIR}/dist"
APP_BUNDLE="${DIST_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"
SIGN_IDENTITY="${CODESIGN_IDENTITY:--}"

echo "==> Building ${EXECUTABLE_NAME} (${BUILD_CONFIG})..."
cd "${ROOT_DIR}"
swift build -c "${BUILD_CONFIG}" --product "${EXECUTABLE_NAME}"

BIN_DIR="$(swift build -c "${BUILD_CONFIG}" --show-bin-path)"
BUILT_BINARY="${BIN_DIR}/${EXECUTABLE_NAME}"

if [[ ! -f "${BUILT_BINARY}" ]]; then
    echo "Error: Built binary not found at ${BUILT_BINARY}" >&2
    exit 1
fi

echo "==> Assembling ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

cp "${BUILT_BINARY}" "${MACOS_DIR}/${EXECUTABLE_NAME}"
chmod +x "${MACOS_DIR}/${EXECUTABLE_NAME}"
cp "${ROOT_DIR}/Resources/Info.plist" "${CONTENTS_DIR}/Info.plist"

ICON_FILE="${ROOT_DIR}/Resources/AppIcon.icns"
if [[ ! -f "${ICON_FILE}" && -f "${ROOT_DIR}/scripts/generate-icon.swift" ]]; then
    echo "==> Generating AppIcon.icns..."
    swift "${ROOT_DIR}/scripts/generate-icon.swift" "${ROOT_DIR}"
fi
if [[ -f "${ICON_FILE}" ]]; then
    cp "${ICON_FILE}" "${RESOURCES_DIR}/AppIcon.icns"
fi

printf 'APPL????' > "${CONTENTS_DIR}/PkgInfo"

echo "==> Signing ${APP_BUNDLE} (identity: ${SIGN_IDENTITY})..."
codesign --force --deep --sign "${SIGN_IDENTITY}" "${APP_BUNDLE}"

echo "==> Verifying signature..."
codesign --verify --deep --strict --verbose=2 "${APP_BUNDLE}"

echo "==> Built successfully: ${APP_BUNDLE}"
