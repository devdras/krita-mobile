#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="invent-registry.kde.org/sysadmin/ci-images/krita-android-sdk36-2204:latest"
MODE="${1:-all}" # all | deps | build | apk | fast | fast-java | fast-touchstudio | shell
APP_VERSION="${VERSION:-$(cat "${ROOT_DIR}/VERSION" 2>/dev/null | tr -d '[:space:]' || echo "0.5.0-qt6")}"

mkdir -p \
    "${ROOT_DIR}/build/arm64-v8a-qt6" \
    "${ROOT_DIR}/deps/arm64-v8a-qt6" \
    "${ROOT_DIR}/cache/ccache" \
    "${ROOT_DIR}/cache/ci-artifacts" \
    "${ROOT_DIR}/cache/gradle" \
    "${ROOT_DIR}/cache/venv" \
    "${ROOT_DIR}/cache/android-home" \
    "${ROOT_DIR}/dist"

DOCKER_ARGS=(
    --rm
    -u 0:0
    --platform linux/amd64
    -e "KRITA_MOBILE_VERSION=${APP_VERSION}"
    -v "${ROOT_DIR}/src/krita:/src/krita"
    -v "${ROOT_DIR}/tools/krita-deps-management-qt6:/tools/krita-deps-management"
    -v "${ROOT_DIR}/build/arm64-v8a-qt6:/wd/krita/_build"
    -v "${ROOT_DIR}/deps/arm64-v8a-qt6:/wd/krita/_install"
    -v "${ROOT_DIR}/deps/host-qt6:/wd/host-qt6:ro"
    -v "${ROOT_DIR}/cache/ccache:/cache/ccache"
    -v "${ROOT_DIR}/cache/ci-artifacts:/cache/ci-artifacts"
    -v "${ROOT_DIR}/cache/gradle:/cache/gradle"
    -v "${ROOT_DIR}/cache/venv:/cache/venv"
    -v "${ROOT_DIR}/cache/android-home:/root/.android"
    -v "${ROOT_DIR}/dist:/dist"
    -v "${ROOT_DIR}/docker/container-build-qt6.sh:/usr/local/bin/container-build-qt6.sh:ro"
)

if [[ "${MODE}" == "shell" ]]; then
    exec docker run -it "${DOCKER_ARGS[@]}" "${IMAGE}" /bin/bash
else
    exec docker run "${DOCKER_ARGS[@]}" "${IMAGE}" /bin/bash /usr/local/bin/container-build-qt6.sh "${MODE}"
fi
