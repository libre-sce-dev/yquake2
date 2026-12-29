#!/usr/bin/env bash
# Makes the add-on content package of the soundtrack, from the files
# in baseq2/ that soundtrack.gp4 (PS4) or soundtrack.gp5 (PS5) lists.

NAME="soundtrack"
TITLE="Quake II (soundtrack)"

SCRIPT_PATH="$(realpath "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(dirname "${SCRIPT_PATH}")"

# The console: the first argument, ps4 or ps5
CONSOLE="${1:-ps4}"
case "${CONSOLE}" in
    ps4)
        TOOLCHAIN="orbis.sh"
        TITLE_ID="YQII00001"
        PROJECT="${SCRIPT_DIR}/${NAME}.gp4"
        PARAM="sce_sys/${NAME}.sfo"
        ;;
    ps5)
        TOOLCHAIN="prospero.sh"
        TITLE_ID="YQII50001"
        PROJECT="${SCRIPT_DIR}/${NAME}.gp5"
        PARAM="sce_sys/${NAME}.json"
        ;;
    *)
        echo "usage: $0 [ps4|ps5]"
        exit 1
        ;;
esac
CONTENT_ID="IV0000-${TITLE_ID}_00-QUAKE2SOUNDTRACK"

if [[ -z "$LIBRE_SCE_SDK" ]]; then
    echo "error: LIBRE_SCE_SDK is not set"
    exit 1
fi

source "${LIBRE_SCE_SDK}/toolchain/${TOOLCHAIN}" || exit 1

if [[ ! -f "${PROJECT}" ]]; then
    echo "error: ${PROJECT} not found"
    exit 1
fi

# the files that the project lists, but for the parameters made here
MISSING=0
while IFS= read -r FILE; do
    if [[ "${FILE}" != "${PARAM}" && ! -f "${SCRIPT_DIR}/${FILE}" ]]; then
        echo "error: ${FILE} not found"
        MISSING=1
    fi
done < <(sed -n 's/.*\(orig\|src\)_path="\([^"]*\)".*/\2/p' "${PROJECT}")
if [[ ${MISSING} -ne 0 ]]; then
    exit 1
fi

trap 'rm -f -- "${SCRIPT_DIR}/${PARAM}"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

if [[ "${CONSOLE}" == "ps4" ]]; then
    "${MKPARAM}" -i ATTRIBUTE=0 \
                 -s4 CATEGORY=ac \
                 -s48 CONTENT_ID="${CONTENT_ID}" \
                 -s4 FORMAT=obs \
                 -s128 TITLE="${TITLE}" \
                 -s12 TITLE_ID="${TITLE_ID}" \
                 -s8 VERSION=01.00 \
                 "${SCRIPT_DIR}/${PARAM}" || exit 1
else
    "${MKPARAM}" -s contentId="${CONTENT_ID}" \
                 -s contentVersion=01.000.000 \
                 -s localizedParameters.defaultLanguage=en-US \
                 -s localizedParameters.en-US.titleName="${TITLE}" \
                 -s masterVersion=01.00 \
                 -s requiredSystemSoftwareVersion=0x0100000000000000 \
                 -s titleId="${TITLE_ID}" \
                 "${SCRIPT_DIR}/${PARAM}" || exit 1
fi

"${MKPKG}" -o "${SCRIPT_DIR}/${NAME}-${CONSOLE}.pkg" "${PROJECT}" || exit 1
