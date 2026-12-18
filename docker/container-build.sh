#!/usr/bin/env bash
set -euo pipefail

# Runs inside invent-registry.kde.org/sysadmin/ci-images/krita-android-sdk36-2204
MODE="${1:-all}" # all | deps | build | apk

source /var/lib/ci-files/setup-environment.sh

export KDECI_ANDROID_ABI="arm64-v8a"
export KDECI_BUILD_TYPE="${KDECI_BUILD_TYPE:-Release}"
export KDECI_GITLAB_SERVER="https://invent.kde.org/"
export KDECI_PACKAGE_PROJECT="teams/ci-artifacts/krita-android-arm64-v8a"
export KDECI_REPO_METADATA_PATH="/tools/krita-deps-management/repo-metadata"
export KDECI_COMPRESS_PACKAGES_ON_DOWNLOAD="False"
export KDECI_SKIP_ECM_ANDROID_TOOLCHAIN="True"
export CMAKE_TOOLCHAIN_FILE="/tools/krita-deps-management/tools/android-toolchain-krita.cmake"
export KDECI_WORKDIR_PATH="/wd"
export KDECI_SHARED_INSTALL_PATH="/wd/krita/_install"
export KDECI_CC_CACHE="/cache/ccache"
export KDECI_CACHE_PATH="/cache/ci-artifacts"
export CCACHE_DIR="/cache/ccache"
export CCACHE_MAXSIZE="8G"
export GRADLE_USER_HOME="/cache/gradle"
export KRITACI_ANDROID_PACKAGE_TYPE="debug"
export KRITACI_ARCHIVE_ARTIFACTS="False"
export KRITACI_SKIP_COMMON_ARTIFACTS="False"
export KDECI_EXTRA_CMAKE_ARGS="-DHIDE_SAFE_ASSERTS=OFF -DBUILD_TESTING=OFF -DKRITA_ENABLE_PCH=OFF -DFOUNDATION_BUILD=ON"
export CI_PROJECT_DIR="/src/krita"
export CI_PROJECT_NAME="krita"
export CI_COMMIT_REF_NAME="krita/6.0"

mkdir -p /wd/krita/_build /wd/krita/_install /cache/ccache /cache/ci-artifacts /cache/gradle /cache/venv /dist

git config --global --add safe.directory /src/krita
git config --global --add safe.directory /tools/krita-deps-management
git config --global --add safe.directory /tools/krita-deps-management/ci-utilities

# Cached Python venv for krita-deps-management
if [[ ! -x /cache/venv/bin/python3 ]]; then
    echo "==> Creating cached Python venv..."
    python3 -m venv /cache/venv --upgrade-deps
    /cache/venv/bin/pip install --no-cache-dir -r /tools/krita-deps-management/requirements.txt
fi
export PATH="/cache/venv/bin:${PATH}"

cd /src/krita

# Generate .kde-ci.yml with Android arm64-v8a master (Qt 5.15) deps if missing or fetching deps
DEPS_STAMP="/wd/krita/_install/.deps-fetched-arm64-v8a"
if [[ "${MODE}" == "deps" || ! -f "${DEPS_STAMP}" ]]; then
    echo "==> Generating branch-corrected deps file..."
    python3 -u /tools/krita-deps-management/tools/replace-branch-in-seed-file.py \
        /tools/krita-deps-management/latest/krita-deps.yml \
        -p -o /wd/branch-corrected-deps.yml -d master
    python3 -u /tools/krita-deps-management/tools/generate-deps-file.py \
        -s /wd/branch-corrected-deps.yml -o /src/krita/.kde-ci.yml

    echo "==> Fetching prebuilt Android arm64-v8a Qt5 dependencies..."
    python3 -u /tools/krita-deps-management/ci-utilities/run-ci-build.py \
        --project krita \
        --branch krita/6.0 \
        --platform Android/arm64-v8a/Qt5/Shared \
        --only-deps \
        --skip-publishing

    touch "${DEPS_STAMP}"
    if [[ "${MODE}" == "deps" ]]; then
        echo "==> Dependencies fetched successfully."
        exit 0
    fi
fi

if [[ "${MODE}" == "fast-touchstudio" ]]; then
    echo "==> Incremental configure + build + install kritaui & kritatouchstudio..."
    cmake -S /src/krita -B /wd/krita/_build
    cmake --build /wd/krita/_build --target kritaui kritatouchstudio -j"$(nproc)"
    cmake --install /wd/krita/_build/libs/ui --prefix /wd/krita/_install
    cmake --install /wd/krita/_build/plugins/extensions/touchstudio --prefix /wd/krita/_install
    MODE="apk"
fi

if [[ "${MODE}" == "all" || "${MODE}" == "build" ]]; then
    echo "==> Building Krita (arm64-v8a)..."
    python3 -u /tools/krita-deps-management/ci-utilities/run-ci-build.py \
        --project krita \
        --branch krita/6.0 \
        --platform Android/arm64-v8a/Qt5/Shared \
        --only-build \
        --skip-dependencies-fetch \
        --skip-publishing
    ccache -s || true
fi

if [[ "${MODE}" == "all" || "${MODE}" == "apk" ]]; then
    echo "==> Packaging Android APK..."
    python3 -u /src/krita/build-tools/ci-scripts/build-android-package.py

    APK_FOUND="$(find /wd/krita/_packaging -maxdepth 2 -name '*.apk' | head -n 1)"
    if [[ -z "${APK_FOUND}" ]]; then
        echo "ERROR: No APK found in /wd/krita/_packaging" >&2
        exit 1
    fi
    APP_VERSION="${KRITA_MOBILE_VERSION:-0.1.0}"
    VERSIONED_APK="/dist/krita-mobile-${APP_VERSION}.apk"
    cp -f "${APK_FOUND}" "${VERSIONED_APK}"
    cp -f "${APK_FOUND}" /dist/latest.apk
    echo "==> Copied APK to ${VERSIONED_APK} and /dist/latest.apk ($(du -h "${VERSIONED_APK}" | awk '{print $1}'))"
fi
