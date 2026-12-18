#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export APK_PATH="${APK_PATH:-${ROOT_DIR}/dist/latest.apk}"
export APK_PORT="${PORT:-${APK_PORT:-8420}}"

if [[ ! -f "${APK_PATH}" ]]; then
    echo "ERROR: APK not found at ${APK_PATH}. Run ./scripts/build-apk.sh all first." >&2
    exit 1
fi

if command -v bun >/dev/null 2>&1; then
    exec bun "${ROOT_DIR}/scripts/serve-apk.ts"
fi

if command -v python3 >/dev/null 2>&1; then
    LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}' || echo '127.0.0.1')"
    URL="http://${LAN_IP}:${APK_PORT}/latest.apk"
    echo "==> Serving ${APK_PATH} via python3 http.server"
    echo "    Download URL: ${URL}"
    if command -v qrencode >/dev/null 2>&1; then
        qrencode -t ANSIUTF8 "${URL}" || true
    fi
    exec python3 -m http.server "${APK_PORT}" --bind 0.0.0.0 --directory "$(dirname "${APK_PATH}")"
fi

echo "ERROR: Neither bun nor python3 found on PATH." >&2
exit 1
