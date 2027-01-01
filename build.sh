#!/usr/bin/env bash

VER="${YQUAKE2_VER:-QUAKE2_8_81}" # a tag, branch or commit
URL="https://github.com/yquake2/yquake2.git"

# The mission packs' games: The Reckoning and Ground Zero
XATRIX_VER="${XATRIX_VER:-XATRIX_2_18}"
XATRIX_URL="https://github.com/yquake2/xatrix.git"
ROGUE_VER="${ROGUE_VER:-ROGUE_2_17}"
ROGUE_URL="https://github.com/yquake2/rogue.git"

# The game data: the demo's, and Yamagi Quake II's texture pack
DEMO="https://ftp.gwdg.de/pub/misc/ftp.idsoftware.com/idstuff/quake2/q2-314-demo-x86.exe"
MODELS="https://deponie.yamagi.org/quake2/assets/texturepack/models.zip"
TEXTURES="https://deponie.yamagi.org/quake2/assets/texturepack/textures.zip"

SCRIPT_PATH="$(realpath "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(dirname "${SCRIPT_PATH}")"

# The console: the first argument, ps4 or ps5
CONSOLE="${1:-ps4}"
case "${CONSOLE}" in
    ps4)
        TOOLCHAIN="orbis.sh"
        ;;
    ps5)
        TOOLCHAIN="prospero.sh"
        ;;
    *)
        echo "usage: $0 [ps4|ps5]"
        exit 1
        ;;
esac

if [[ -z "${LIBRE_SCE_SDK}" ]]; then
    echo "error: LIBRE_SCE_SDK is not set"
    exit 1
fi

for CMD in git wget 7z; do
    if ! command -v "${CMD}" >/dev/null; then
        echo "error: ${CMD} is not installed"
        exit 1
    fi
done

source "${LIBRE_SCE_SDK}/toolchain/${TOOLCHAIN}" || exit 1

if ! "${PKG_CONFIG}" --exists sdl3 egl; then
    echo "error: SDL3 and Mesa are not installed in the SDK (packages-sdk's packages)"
    exit 1
fi

TEMPDIR=$(mktemp -d)
trap 'rm -rf -- "$TEMPDIR"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

SRCDIR="${TEMPDIR}/yquake2"
BUILDDIR="${TEMPDIR}/build"
NPROC="$(getconf _NPROCESSORS_ONLN)"

# fetch DIR URL VER: the tag, branch or commit VER of the repository, in DIR
fetch() {
    mkdir -p "$1" || return 1
    git -C "$1" init -q . || return 1
    git -C "$1" remote add origin "$2" || return 1
    # a release tag is fetched as one
    if git -C "$1" fetch -q --depth 1 origin "+refs/tags/$3:refs/tags/$3" 2>/dev/null; then
        git -C "$1" checkout -q "refs/tags/$3" || return 1
    else
        git -C "$1" fetch -q --depth 1 origin "$3" || return 1
        git -C "$1" checkout -q FETCH_HEAD || return 1
    fi
}

fetch "${SRCDIR}" "${URL}" "${VER}" || exit 1
fetch "${SRCDIR}/games/xatrix" "${XATRIX_URL}" "${XATRIX_VER}" || exit 1
fetch "${SRCDIR}/games/rogue" "${ROGUE_URL}" "${ROGUE_VER}" || exit 1
cd "${SRCDIR}" || exit 1

# The package is laid out like a Yamagi Quake II installation, but for the
# demo's data. sce.cmake adds the renderers and the games. (The full game and
# the soundtrack are add-on content, see build-fullgame.sh and
# build-soundtrack.sh.)
mkdir -p baseq2/maps xatrix rogue demo/baseq2 || exit 1
cp -r "${SCRIPT_DIR}/sce_sys" . || exit 1
cp stuff/yq2.cfg "${SCRIPT_DIR}/baseq2/config.cfg" baseq2/ || exit 1
cp stuff/mapfixes/baseq2/*.ent baseq2/maps/ || exit 1

wget -O "${TEMPDIR}/install.exe" "${DEMO}" || exit 1
7z x -o"${TEMPDIR}" "${TEMPDIR}/install.exe" \
   "Install/Data/baseq2/pak0.pak" "Install/Data/baseq2/players" >/dev/null || exit 1
mv "${TEMPDIR}/Install/Data/baseq2/pak0.pak" demo/baseq2/ || exit 1
mv "${TEMPDIR}/Install/Data/baseq2/players" demo/baseq2/ || exit 1

wget -O baseq2/models.zip "${MODELS}" || exit 1
wget -O baseq2/textures.zip "${TEXTURES}" || exit 1

"${CMAKE}" -S "${SRCDIR}" -B "${BUILDDIR}" \
           -DCMAKE_BUILD_TYPE=Release \
           -DCMAKE_VERBOSE_MAKEFILE=OFF \
           -DCMAKE_PROJECT_INCLUDE="${SCRIPT_DIR}/sce.cmake" \
           -DSDL3_SUPPORT=ON \
           -DCURL_SUPPORT=OFF \
           -DOPENAL_SUPPORT=OFF \
           -DGL1_RENDERER=OFF \
           -DGL3_RENDERER=ON \
           -DGLES1_RENDERER=OFF \
           -DGLES3_RENDERER=ON \
           -DSOFT_RENDERER=OFF || exit 1

"${CMAKE}" --build "${BUILDDIR}" -j "${NPROC}" || exit 1

mv -f "${BUILDDIR}"/*.pkg "${SCRIPT_DIR}/yquake2-${CONSOLE}.pkg" || exit 1
