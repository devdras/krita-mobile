#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KRITA_DIR="${ROOT_DIR}/src/krita"
DEPS_MGMT_DIR="${ROOT_DIR}/tools/krita-deps-management"
PATCH_FILE="${ROOT_DIR}/patches/krita-6.0-android.patch"

echo "==> Setting up Krita Mobile Touch Studio workspace in ${ROOT_DIR}"

# 1. Clone Krita (krita/6.0 branch) if not already present
if [[ ! -d "${KRITA_DIR}/.git" ]]; then
    echo "==> Shallow-cloning KDE/krita (branch krita/6.0)..."
    mkdir -p "${ROOT_DIR}/src"
    git clone --depth 1 --branch krita/6.0 https://invent.kde.org/graphics/krita.git "${KRITA_DIR}"
else
    echo "==> Found existing Krita repo at ${KRITA_DIR}"
fi

# 2. Clone krita-deps-management if not already present
if [[ ! -d "${DEPS_MGMT_DIR}/.git" ]]; then
    echo "==> Cloning KDE krita-deps-management..."
    mkdir -p "${ROOT_DIR}/tools"
    git clone --depth 1 --branch master https://invent.kde.org/packaging/krita-deps-management.git "${DEPS_MGMT_DIR}"
else
    echo "==> Found existing krita-deps-management at ${DEPS_MGMT_DIR}"
fi

# 3. Apply minimal upstream Android / CMake patch (idempotent)
if [[ -f "${PATCH_FILE}" ]]; then
    if git -C "${KRITA_DIR}" apply --check "${PATCH_FILE}" 2>/dev/null; then
        echo "==> Applying ${PATCH_FILE}..."
        git -C "${KRITA_DIR}" apply "${PATCH_FILE}"
    elif git -C "${KRITA_DIR}" apply --reverse --check "${PATCH_FILE}" 2>/dev/null; then
        echo "==> Patch already applied."
    else
        echo "WARNING: Patch did not apply cleanly (upstream may have moved). Check ${PATCH_FILE}." >&2
    fi
fi

# 4. Sync Touch Studio plugin into Krita's plugin tree
echo "==> Syncing touchstudio/ plugin into src/krita/plugins/extensions/touchstudio/..."
mkdir -p "${KRITA_DIR}/plugins/extensions/touchstudio"
rsync -a --delete "${ROOT_DIR}/touchstudio/" "${KRITA_DIR}/plugins/extensions/touchstudio/"

echo ""
echo "Setup complete! Next steps:"
echo "  1. Build Android arm64-v8a APK (Docker):  ./scripts/build-apk.sh all"
echo "  2. Serve APK over LAN Wi-Fi:              ./scripts/serve-apk.sh"
echo "  3. Or sideload dist/latest.apk via USB:   adb install -r dist/latest.apk"
