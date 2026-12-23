#!/usr/bin/env bash
set -euo pipefail

# Runs inside invent-registry.kde.org/sysadmin/ci-images/krita-android-sdk36-2204
MODE="${1:-all}" # all | deps | build | apk | fast | fast-java | fast-touchstudio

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
export CCACHE_MAXSIZE="12G"
export GRADLE_USER_HOME="/cache/gradle"
export KRITACI_ANDROID_PACKAGE_TYPE="debug"
export KRITACI_ARCHIVE_ARTIFACTS="False"
export KRITACI_SKIP_COMMON_ARTIFACTS="False"
export KDECI_EXTRA_CMAKE_ARGS="-DBUILD_WITH_QT6=ON -DALLOW_UNSTABLE=QT6 -DQT_HOST_PATH=/wd/host-qt6 -DQT_HOST_PATH_CMAKE_DIR=/wd/host-qt6/lib/cmake -DHIDE_SAFE_ASSERTS=ON -DBUILD_TESTING=OFF -DKRITA_ENABLE_PCH=OFF -DFOUNDATION_BUILD=ON"
export CI_PROJECT_DIR="/src/krita"
export CI_PROJECT_NAME="krita"
export CI_COMMIT_REF_NAME="krita/6.0"

mkdir -p /wd/krita/_build /wd/krita/_install /cache/ccache /cache/ci-artifacts /cache/gradle /cache/venv /dist

git config --global --add safe.directory /src/krita
git config --global --add safe.directory /tools/krita-deps-management
git config --global --add safe.directory /tools/krita-deps-management/ci-utilities

export PATH="/cache/venv/bin:/wd/krita/_install/bin:/wd/host-qt6/bin:${PATH}"
export LD_LIBRARY_PATH="/wd/host-qt6/lib:${LD_LIBRARY_PATH:-}"

cd /src/krita

DEPS_STAMP="/wd/krita/_install/.deps-fetched-arm64-v8a-qt6"
if [[ "${MODE}" == "deps" || ! -f "${DEPS_STAMP}" ]]; then
    echo "==> Generating Qt6 branch-corrected deps file..."
    python3 -u /tools/krita-deps-management/tools/replace-branch-in-seed-file.py \
        /tools/krita-deps-management/latest/krita-deps.yml \
        -p -o /wd/branch-corrected-deps-qt6.yml -d transition.now/qt6
    # ext_openexr on transition.now/qt6 already bundles Imath-2.5; remove separate base/imath entry
    sed -i '/base\/imath:/d' /wd/branch-corrected-deps-qt6.yml
    python3 -u /tools/krita-deps-management/tools/generate-deps-file.py \
        -s /wd/branch-corrected-deps-qt6.yml -o /src/krita/.kde-ci.yml

    echo "==> Fetching prebuilt Android arm64-v8a Qt6 dependencies..."
    python3 -u /tools/krita-deps-management/ci-utilities/run-ci-build.py \
        --project krita \
        --branch krita/6.0 \
        --platform Android/arm64-v8a/Qt6/Shared \
        --only-deps \
        --skip-publishing

    touch "${DEPS_STAMP}"
    if [[ "${MODE}" == "deps" ]]; then
        echo "==> Qt6 dependencies fetched successfully."
        exit 0
    fi
fi

copy_apk_output() {
    local apk_out="/wd/krita/_build/krita_build_apk"
    local apk_found
    apk_found="$(find "${apk_out}/build/outputs/apk" -name '*.apk' | head -n 1)"
    if [[ -z "${apk_found}" ]]; then
        echo "ERROR: No APK found in ${apk_out}/build/outputs/apk" >&2
        exit 1
    fi
    local app_version="${KRITA_MOBILE_VERSION:-0.16.0}"
    local apk_abi="${KDECI_ANDROID_ABI:-arm64-v8a}"
    local versioned_apk="/dist/krita-touch-${app_version}-android-${apk_abi}.apk"
    cp -f "${apk_found}" "${versioned_apk}"
    cp -f "${apk_found}" /dist/latest.apk
    echo "==> Copied Qt6 APK to ${versioned_apk} and /dist/latest.apk ($(du -h "${versioned_apk}" | awk '{print $1}'))"
}

run_incremental_gradle_apk() {
    local apk_src="/wd/krita/_build/apk-src"
    local apk_out="/wd/krita/_build/krita_build_apk"
    if [[ ! -x "${apk_out}/gradlew" ]]; then
        echo "==> No cached Gradle project yet; falling back to full androiddeployqt..."
        MODE="apk"
        return 1
    fi
    echo "==> Fast incremental Gradle APK repackage (reusing cached native libs & build/)..."
    mkdir -p "${apk_src}"
    cp -a /src/krita/packaging/android/apk/. "${apk_src}/"
    cp -f /wd/krita/_build/version.properties "${apk_src}/version.properties"
    # Sync updated Java/res into Gradle project without wiping build/ cache or androiddeployqt's expanded AndroidManifest.xml
    cp -a "${apk_src}/src/." "${apk_out}/src/" 2>/dev/null || true
    cp -a "${apk_src}/res/." "${apk_out}/res/" 2>/dev/null || true
    cp -f "${apk_src}/version.properties" "${apk_out}/version.properties" 2>/dev/null || true
    # Copy any freshly compiled Touch Studio / Krita .so libs directly into Gradle's libs/arm64-v8a
    for lib in kritatouchstudio.so kritatooltransform.so; do
        if [[ -f "/wd/krita/_install/lib/${lib}" ]]; then
            cp -f "/wd/krita/_install/lib/${lib}" "${apk_out}/libs/arm64-v8a/lib_${lib}" 2>/dev/null || true
        fi
    done
    for lib in libkritaui.so libkritaglobal.so libkritaresources.so; do
        if [[ -f "/wd/krita/_install/lib/${lib}" ]]; then
            cp -f "/wd/krita/_install/lib/${lib}" "${apk_out}/libs/arm64-v8a/${lib}" 2>/dev/null || true
        fi
    done
    export ANDROID_ABI="arm64-v8a"
    export KRITA_INSTALL_PREFIX="/wd/krita/_install"
    export KDECI_ANDROID_NDK_ROOT="${KDECI_ANDROID_NDK_ROOT:-/opt/android-tooling/android-ndk-r27d}"
    export KRITA_UNSTABLE_PACKAGE_SUFFIX=""
    (cd "${apk_out}" && ./gradlew assembleDebug --build-cache --parallel --no-watch-fs)
    copy_apk_output
    return 0
}

if [[ "${MODE}" == "fast" ]]; then
    echo "==> Ultra-fast incremental build: kritatouchstudio + incremental Gradle APK..."
    cmake --build /wd/krita/_build --target kritatouchstudio -j"$(nproc)"
    cmake --install /wd/krita/_build/plugins/extensions/touchstudio --prefix /wd/krita/_install
    if run_incremental_gradle_apk; then
        exit 0
    fi
fi

if [[ "${MODE}" == "fast-java" ]]; then
    echo "==> Ultra-fast Java/res incremental APK rebuild (no C++ compile)..."
    if run_incremental_gradle_apk; then
        exit 0
    fi
fi

if [[ "${MODE}" == "fast-touchstudio" ]]; then
    echo "==> Fast incremental Qt6 build + install core UI libs, transform & kritatouchstudio..."
    cmake --build /wd/krita/_build --target kritaglobal kritaresources kritaui kritatooltransform kritatouchstudio -j"$(nproc)"
    cmake --install /wd/krita/_build/libs/global --prefix /wd/krita/_install
    cmake --install /wd/krita/_build/libs/resources --prefix /wd/krita/_install
    cmake --install /wd/krita/_build/libs/ui --prefix /wd/krita/_install
    cmake --install /wd/krita/_build/plugins/tools/tool_transform2 --prefix /wd/krita/_install
    cmake --install /wd/krita/_build/plugins/extensions/touchstudio --prefix /wd/krita/_install
    if run_incremental_gradle_apk; then
        exit 0
    fi
fi

if [[ "${MODE}" == "all" || "${MODE}" == "build" ]]; then
    echo "==> Building Krita 6 (Qt6, arm64-v8a)..."
    python3 -u /tools/krita-deps-management/ci-utilities/run-ci-build.py \
        --project krita \
        --branch krita/6.0 \
        --platform Android/arm64-v8a/Qt6/Shared \
        --only-build \
        --skip-dependencies-fetch \
        --skip-publishing
    ccache -s || true
fi

if [[ "${MODE}" == "all" || "${MODE}" == "apk" ]]; then
    echo "==> Packaging Qt6 Android APK..."
    APK_SRC="/wd/krita/_build/apk-src"
    APK_OUT="/wd/krita/_build/krita_build_apk"
    # Preserve ${APK_OUT}/build so Gradle reuses incremental task outputs across builds!
    rm -rf "${APK_SRC}"
    mkdir -p "${APK_SRC}" "${APK_OUT}/libs/arm64-v8a"
    cp -a /src/krita/packaging/android/apk/. "${APK_SRC}/"
    cp -f /wd/krita/_build/version.properties "${APK_SRC}/version.properties"

    # Qt 6 androiddeployqt expects lib<target>_<abi>.so in output/libs/<abi>/
    cp -f /wd/krita/_install/lib/libkrita.so "${APK_OUT}/libs/arm64-v8a/libkrita_arm64-v8a.so"

    # Resolve NDK + SDK paths from container environment
    SDK_ROOT="${KDECI_ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/android-tooling/sdk}}"
    NDK_ROOT="${KDECI_ANDROID_NDK_ROOT:-/opt/android-tooling/android-ndk-r27d}"
    NDK_ROOT="${NDK_ROOT%/}"
    BUILD_TOOLS_VER="$(ls "${SDK_ROOT}/build-tools" | sort -V | tail -n 1)"
    SYSROOT_LIB="${NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib"

    cat > /wd/krita/_build/krita-deployment-qt6.json <<EOF
{
   "qt": "/wd/krita/_install",
   "qtDataDirectory": ".",
   "qtLibExecsDirectory": "/wd/host-qt6/libexec",
   "qtLibsDirectory": "lib",
   "qtPluginsDirectory": "plugins",
   "qtQmlDirectory": "qml",
   "rcc-binary": "/wd/host-qt6/libexec/rcc",
   "qml-importscanner-binary": "/wd/host-qt6/libexec/qmlimportscanner",
   "sdk": "${SDK_ROOT}",
   "ndk": "${NDK_ROOT}",
   "toolchain-prefix": "llvm",
   "tool-prefix": "llvm",
   "ndk-host": "linux-x86_64",
   "application-binary": "krita",
   "android-package-name": "org.krita",
   "qml-root-path": "/src/krita",
   "qml-import-paths": "/wd/krita/_install/qml",
   "android-package-source-directory": "${APK_SRC}",
   "stdcpp-path": "${SYSROOT_LIB}",
   "sdkBuildToolsRevision": "${BUILD_TOOLS_VER}",
   "android-min-sdk-version": "24",
   "android-target-sdk-version": "36",
   "extraPrefixDirs": [ "/wd/krita/_install" ],
   "extraLibraryDirs": [ "/wd/krita/_install/lib" ],
   "architectures": { "arm64-v8a": "aarch64-linux-android" }
}
EOF

    export ANDROID_ABI="arm64-v8a"
    export KRITA_INSTALL_PREFIX="/wd/krita/_install"
    export KDECI_ANDROID_NDK_ROOT="${NDK_ROOT}"
    export KRITA_UNSTABLE_PACKAGE_SUFFIX=""

    /wd/host-qt6/bin/androiddeployqt \
        --input /wd/krita/_build/krita-deployment-qt6.json \
        --output "${APK_OUT}" \
        --android-platform android-36 \
        --gradle \
        --verbose

    copy_apk_output
fi
