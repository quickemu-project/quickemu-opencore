#!/usr/bin/env bash
# Build build/OpenCore.qcow2 from pinned upstream releases and the files in this repository.
set -euo pipefail

readonly BUILD=build
readonly ESP="${BUILD}/esp/EFI"
readonly RAW="${BUILD}/OpenCore.raw"
readonly CUPRUM="${BUILD}/esp/Cuprum"
readonly REVISION=263f3b5a3d757a73ca256c7a5e1e11cbb4b6a5eb
readonly KIT="Cuprum-graphics-${REVISION}.tar.gz"
readonly SOURCE="Cuprum-source-${REVISION}.tar.gz"

# Each pin is: repository, version, file, SHA-256.
readonly PINS=(
    "OpenCorePkg 1.0.8 OpenCore-1.0.8-RELEASE.zip 2011e8b7216ecb2645d97ea710df965947edd406846e92050b9bc4190be6d27b"
    "Lilu 1.7.2 Lilu-1.7.2-RELEASE.zip 53967d7dcfaab01023a33df2e969a89522f13d6654a6a56ac4711b62dabf3ab8"
    "WhateverGreen 1.7.1 WhateverGreen-1.7.1-RELEASE.zip 1bfdd2d40290ecce237606db121cbc01d7041179f03394bd59660a2ed52e5c95"
)

# Cuprum run 51529245115: macOS target, artifact ID, ZIP SHA-256, kit SHA-256.
readonly GRAPHICS=(
    "10.15 17745225656 4d120958f3d45e54ccf4c2f8ca8b903407954e7b3ff728b6113e1aea9d54d6b6 7384e23bca77b8f9ccb00d71dc4808d49e47f8f6c5e58eb94d581d12e3b7a2b9"
    "11.0 17745510471 844efd060f7251ea60d03d2b726c64746ebca33cf4a9ffc061135a0b5dc6f4f4 7c99a35a8685aaddca579483e7314241f768a6c0c157305a59a2785d8765cb5a"
    "12.0 17745475239 f4fded1ffd6793572b7daaa276b5aaed8e4b92012c70f7602ba98cf3406ab910 540998ba14a7cd7def1077b29533cfeb9ca304e6e498ca6e6a9f2e85e3859bce"
    "13.0 17743379849 212789375a3e631f66c836dce338205080f4b5645ba662762a9f2de1076e074e 235660033a892e319b1a5a333d22edf67c88527241784072ebeb8c9aaece71b2"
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

rm -rf "${BUILD}/src" "${BUILD}/esp" "${RAW}"
mkdir -p "${BUILD}/cache/Cuprum" "${BUILD}/src" "${CUPRUM}"

for pin in "${PINS[@]}"; do
    read -r repo version file sha <<<"${pin}"
    archive="${BUILD}/cache/${file}"
    fetch "${archive}" "${sha}" "https://github.com/acidanthera/${repo}/releases/download/${version}/${file}"
    unzip -q "${archive}" -d "${BUILD}/src/${repo}"
done

fetch "${BUILD}/cache/Cuprum/${SOURCE}" 659257ea0830dccb3496f8e21c62676260d931048606085050ce09e1999c9f29 \
    "https://codeload.github.com/quickemu-project/cuprum/tar.gz/${REVISION}"
cp "${BUILD}/cache/Cuprum/${SOURCE}" "${CUPRUM}/"
tar -xOzf "${CUPRUM}/${SOURCE}" "cuprum-${REVISION}/LICENSE" >"${CUPRUM}/LICENSE"
tar -xOzf "${CUPRUM}/${SOURCE}" "cuprum-${REVISION}/packaging/NOTICE" >"${CUPRUM}/NOTICE"

for pin in "${GRAPHICS[@]}"; do
    read -r target id zip_sha kit_sha <<<"${pin}"
    kit="${BUILD}/cache/Cuprum/${target}/${KIT}"
    mkdir -p "${BUILD}/cache/Cuprum/${target}" "${CUPRUM}/${target}"
    if [[ ! -f "${kit}" ]]; then
        zip="${BUILD}/src/${id}.zip"
        fetch "${zip}" "${zip_sha}" "https://nightly.link/quickemu-project/cuprum/actions/artifacts/${id}.zip"
        unzip -p "${zip}" "${KIT}" >"${kit}.part"
        mv "${kit}.part" "${kit}"
    fi
    cp "${kit}" "${CUPRUM}/${target}/"
    echo "${kit_sha}  ${CUPRUM}/${target}/${KIT}" | sha256sum --check --quiet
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
