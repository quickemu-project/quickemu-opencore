#!/usr/bin/env bash
# Build build/OpenCore.qcow2 from pinned upstream releases and the files in this repository.
set -euo pipefail

readonly BUILD=build
readonly ESP="${BUILD}/esp/EFI"
readonly RAW="${BUILD}/OpenCore.raw"
readonly CUPRUM="${BUILD}/esp/Cuprum"
readonly REVISION=043fd99d7e41abc53185823651d34cb8c2899ccf
readonly KIT="Cuprum-graphics-${REVISION}.tar.gz"
readonly SOURCE="Cuprum-source-${REVISION}.tar.gz"

# Each pin is: repository, version, file, SHA-256.
readonly PINS=(
    "OpenCorePkg 1.0.8 OpenCore-1.0.8-RELEASE.zip 2011e8b7216ecb2645d97ea710df965947edd406846e92050b9bc4190be6d27b"
    "Lilu 1.7.2 Lilu-1.7.2-RELEASE.zip 53967d7dcfaab01023a33df2e969a89522f13d6654a6a56ac4711b62dabf3ab8"
    "WhateverGreen 1.7.1 WhateverGreen-1.7.1-RELEASE.zip 1bfdd2d40290ecce237606db121cbc01d7041179f03394bd59660a2ed52e5c95"
)

# Cuprum v0.1.0, Graphics run 52175589913: macOS target, kit SHA-256.
readonly GRAPHICS=(
    "10.15 45919474521b5fda30be8db3f90b900286620100fce8a02f6d9de2d1214fba56"
    "11.0 96ac42c5b672974949cbf837f55f8605a53962dd979fade97206ffcbcada71a2"
    "12.0 78031349af4fa42793f5ec6833b3639d9f8907bf5e18d0e5ec81ce4b4b1acf56"
    "13.0 2b9a78f32bd676119208c7fda22e4588d35842091135f7d21a3f1c390b4b96e9"
)

fetch() {
    local archive=$1 sha=$2 url=$3
    if [[ ! -f "${archive}" ]]; then
        curl --fail --silent --show-error --location --retry 5 --output "${archive}.part" "${url}"
        echo "${sha}  ${archive}.part" | sha256sum --check --quiet
        mv "${archive}.part" "${archive}"
    else
        echo "${sha}  ${archive}" | sha256sum --check --quiet
    fi
}

stage_cuprum() {
    local path=$1 sha=$2 file=$3
    local archive="${BUILD}/cache/Cuprum/${path}"
    if [[ -f "kits/${file}" ]]; then
        echo "${sha}  kits/${file}" | sha256sum --check --quiet
        if [[ ! -f "${archive}" ]]; then
            cp "kits/${file}" "${archive}.part"
            mv "${archive}.part" "${archive}"
        fi
    fi
    fetch "${archive}" "${sha}" "https://github.com/quickemu-project/cuprum/releases/download/v0.1.0/${file}"
    cp "${archive}" "${CUPRUM}/${path}"
    echo "${sha}  ${CUPRUM}/${path}" | sha256sum --check --quiet
}

rm -rf "${BUILD}/src" "${BUILD}/esp" "${RAW}"
mkdir -p "${BUILD}/cache/Cuprum" "${BUILD}/src" "${CUPRUM}"

for pin in "${PINS[@]}"; do
    read -r repo version file sha <<<"${pin}"
    archive="${BUILD}/cache/${file}"
    fetch "${archive}" "${sha}" "https://github.com/acidanthera/${repo}/releases/download/${version}/${file}"
    unzip -q "${archive}" -d "${BUILD}/src/${repo}"
done

stage_cuprum "${SOURCE}" 0003dbd24cfb4cb348cfe3e89735664e0cd98caf1d8100f87cca08ad632bec0b "${SOURCE}"
tar -xOzf "${CUPRUM}/${SOURCE}" "cuprum-${REVISION}/LICENSE" >"${CUPRUM}/LICENSE"
tar -xOzf "${CUPRUM}/${SOURCE}" "cuprum-${REVISION}/packaging/NOTICE" >"${CUPRUM}/NOTICE"

for pin in "${GRAPHICS[@]}"; do
    read -r target kit_sha <<<"${pin}"
    mkdir -p "${BUILD}/cache/Cuprum/${target}" "${CUPRUM}/${target}"
    stage_cuprum "${target}/${KIT}" "${kit_sha}" "Cuprum-graphics-${REVISION}-${target}.tar.gz"
done
(cd "${CUPRUM}" && sha256sum -- LICENSE NOTICE "${SOURCE}" */"${KIT}" >SHA256SUMS)

readonly OC="${BUILD}/src/OpenCorePkg/X64/EFI"
mkdir -p "${ESP}/BOOT" "${ESP}/OC/ACPI" "${ESP}/OC/Drivers" "${ESP}/OC/Kexts" "${ESP}/OC/Tools"
cp "${OC}/BOOT/BOOTx64.efi" "${OC}/BOOT/.contentFlavour" "${OC}/BOOT/.contentVisibility" "${ESP}/BOOT/"
cp "${OC}/OC/OpenCore.efi" config.plist "${ESP}/OC/"
for driver in OpenRuntime OpenHfsPlus OpenPartitionDxe ResetNvramEntry; do
    cp "${OC}/OC/Drivers/${driver}.efi" "${ESP}/OC/Drivers/"
done
cp "${OC}/OC/Tools/OpenShell.efi" "${ESP}/OC/Tools/"

for dsl in acpi/*.dsl; do
    table="$(basename "${dsl}" .dsl)"
    iasl -p "${ESP}/OC/ACPI/${table}" "${dsl}" >/dev/null
done

for kext in Lilu WhateverGreen; do
    cp -R "${BUILD}/src/${kext}/${kext}.kext" "${ESP}/OC/Kexts/"
done
cp -R kexts/*.kext "${ESP}/OC/Kexts/"

cp NOTICES.txt "${BUILD}/"

truncate -s 150M "${RAW}"
printf 'label: gpt\nstart=2048, size=297953, type=uefi\n' | sfdisk --quiet "${RAW}"
mformat -i "${RAW}@@1M" -T 297953 -v EFI ::
mcopy -s -i "${RAW}@@1M" "${ESP}" "${CUPRUM}" "${BUILD}/NOTICES.txt" ::/
qemu-img convert -O qcow2 "${RAW}" "${BUILD}/OpenCore.qcow2"
(cd "${BUILD}" && sha256sum OpenCore.qcow2 >OpenCore.qcow2.sha256)
echo "Built ${BUILD}/OpenCore.qcow2"
