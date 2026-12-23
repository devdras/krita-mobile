#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO="devdras/krita-mobile"
GH_USER="devdras"
APP_VERSION="${1:-$(cat "${ROOT_DIR}/VERSION" | tr -d '[:space:]')}"
shift || true
ANDROID_ABI="${ANDROID_ABI:-arm64-v8a}"
APK_FILE="${ROOT_DIR}/dist/krita-touch-${APP_VERSION}-android-${ANDROID_ABI}.apk"

if [[ ! -f "${APK_FILE}" ]]; then
    if [[ -f "${ROOT_DIR}/dist/latest.apk" ]]; then
        cp -f "${ROOT_DIR}/dist/latest.apk" "${APK_FILE}"
    else
        echo "ERROR: ${APK_FILE} not found. Run ./scripts/build-apk-qt6.sh all first." >&2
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
if [[ $# -gt 0 ]]; then
    GH_TOKEN="${PERSONAL_TOKEN}" gh release create "${APP_VERSION}" "${APK_FILE}" \
        --repo "${REPO}" \
        --title "Krita Touch ${APP_VERSION}" \
        "$@"
elif [[ -f "${ROOT_DIR}/CHANGELOG.md" ]]; then
    NOTES="$(awk -v ver="${APP_VERSION}" '
        $0 ~ "^## " ver "([[:space:]]|$)" { found=1; print; next }
        found && /^## / { exit }
        found { print }
    ' "${ROOT_DIR}/CHANGELOG.md")"
    if [[ -n "${NOTES}" ]]; then
        GH_TOKEN="${PERSONAL_TOKEN}" gh release create "${APP_VERSION}" "${APK_FILE}" \
            --repo "${REPO}" \
            --title "Krita Touch ${APP_VERSION}" \
            --notes "${NOTES}"
    else
        GH_TOKEN="${PERSONAL_TOKEN}" gh release create "${APP_VERSION}" "${APK_FILE}" \
            --repo "${REPO}" \
            --title "Krita Touch ${APP_VERSION}" \
            --generate-notes
    fi
else
    GH_TOKEN="${PERSONAL_TOKEN}" gh release create "${APP_VERSION}" "${APK_FILE}" \
        --repo "${REPO}" \
        --title "Krita Touch ${APP_VERSION}" \
        --generate-notes
fi
