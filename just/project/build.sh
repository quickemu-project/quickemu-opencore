#!/usr/bin/env bash
# Build build/OpenCore.qcow2 from pinned upstream releases and the files in this repository.
set -euo pipefail

readonly BUILD=build
readonly ESP="${BUILD}/esp/EFI"
readonly RAW="${BUILD}/OpenCore.raw"
readonly CUPRUM="${BUILD}/esp/Cuprum"
readonly REVISION=86472c4af1dac36baac7944b9342e095316dbc72
readonly KIT="Cuprum-graphics-${REVISION}.tar.gz"
readonly SOURCE="Cuprum-source-${REVISION}.tar.gz"

# Each pin is: repository, version, file, SHA-256.
readonly PINS=(
    "OpenCorePkg 1.0.8 OpenCore-1.0.8-RELEASE.zip 2011e8b7216ecb2645d97ea710df965947edd406846e92050b9bc4190be6d27b"
    "Lilu 1.7.2 Lilu-1.7.2-RELEASE.zip 53967d7dcfaab01023a33df2e969a89522f13d6654a6a56ac4711b62dabf3ab8"
    "WhateverGreen 1.7.1 WhateverGreen-1.7.1-RELEASE.zip 1bfdd2d40290ecce237606db121cbc01d7041179f03394bd59660a2ed52e5c95"
)

# Cuprum run 51647992034: macOS target, kit SHA-256.
readonly GRAPHICS=(
    "10.15 6c60cde14887646b5c16fb439d61a0a91e31ba1b978d14d6e5537bd1ef018bd8"
    "11.0 a0065b8bed82763198449551e351341303f131dee65bb806ee65d1e3ec6050e6"
    "12.0 9f093da112e3bc19e14d12938a938dff762ab80f0fcdf8211d1cf781338f4a89"
    "13.0 d16fcf27fb858fbdda5d780b0beded12bbce9e44efa605e700fef0017a2096a2"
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
    fetch "${archive}" "${sha}" "https://raw.githubusercontent.com/quickemu-project/quickemu-opencore/v0.5.1/kits/${file}"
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

stage_cuprum "${SOURCE}" 4f22a511bd70e27fbca24d51bdaa1e2d22f9c5e85f5a0d0ad04f7920dfa52fb9 "${SOURCE}"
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
