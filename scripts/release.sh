#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO="devdras/krita-mobile"
GH_USER="devdras"
APP_VERSION="${1:-$(cat "${ROOT_DIR}/VERSION" | tr -d '[:space:]')}"
APK_FILE="${ROOT_DIR}/dist/krita-mobile-${APP_VERSION}.apk"

if [[ ! -f "${APK_FILE}" ]]; then
    if [[ -f "${ROOT_DIR}/dist/latest.apk" ]]; then
        cp -f "${ROOT_DIR}/dist/latest.apk" "${APK_FILE}"
    else
        echo "ERROR: ${APK_FILE} not found. Run ./scripts/build-apk.sh all first." >&2
        exit 1
    fi
fi

# Fetch personal token without changing global default gh account (keeps work account active!)
PERSONAL_TOKEN="$(gh auth token --hostname github.com --user "${GH_USER}" 2>/dev/null || true)"
if [[ -z "${PERSONAL_TOKEN}" ]]; then
    echo "ERROR: gh CLI is not logged into '${GH_USER}'." >&2
    echo "Add it safely while keeping your work account default:" >&2
    echo "  gh auth login --hostname github.com" >&2
    echo "  gh auth switch --hostname github.com --user GBAFUL2" >&2
    exit 1
fi

echo "==> Publishing ${APK_FILE} to https://github.com/${REPO}/releases/tag/${APP_VERSION}"
GH_TOKEN="${PERSONAL_TOKEN}" gh release create "${APP_VERSION}" "${APK_FILE}" \
    --repo "${REPO}" \
    --title "Krita Mobile Touch Studio ${APP_VERSION}" \
    --generate-notes
