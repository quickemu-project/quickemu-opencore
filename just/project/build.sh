#!/usr/bin/env bash
# Build build/OpenCore.qcow2 from pinned upstream releases and the files in this repository.
set -euo pipefail

readonly BUILD=build
readonly ESP="${BUILD}/esp/EFI"
readonly RAW="${BUILD}/OpenCore.raw"

# Each pin is: repository, version, file, SHA-256.
readonly PINS=(
    "OpenCorePkg 1.0.8 OpenCore-1.0.8-RELEASE.zip 2011e8b7216ecb2645d97ea710df965947edd406846e92050b9bc4190be6d27b"
    "Lilu 1.7.2 Lilu-1.7.2-RELEASE.zip 53967d7dcfaab01023a33df2e969a89522f13d6654a6a56ac4711b62dabf3ab8"
    "WhateverGreen 1.7.1 WhateverGreen-1.7.1-RELEASE.zip 1bfdd2d40290ecce237606db121cbc01d7041179f03394bd59660a2ed52e5c95"
)

rm -rf "${BUILD}/src" "${BUILD}/esp" "${RAW}"
mkdir -p "${BUILD}/cache" "${BUILD}/src"

for pin in "${PINS[@]}"; do
    read -r repo version file sha <<<"${pin}"
    archive="${BUILD}/cache/${file}"
    if [[ ! -f "${archive}" ]]; then
        curl --fail --silent --show-error --location --retry 5 --output "${archive}.part" \
            "https://github.com/acidanthera/${repo}/releases/download/${version}/${file}"
        mv "${archive}.part" "${archive}"
    fi
    echo "${sha}  ${archive}" | sha256sum --check --quiet
    unzip -q "${archive}" -d "${BUILD}/src/${repo}"
done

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
mcopy -s -i "${RAW}@@1M" "${ESP}" "${BUILD}/NOTICES.txt" ::/
qemu-img convert -O qcow2 "${RAW}" "${BUILD}/OpenCore.qcow2"
(cd "${BUILD}" && sha256sum OpenCore.qcow2 >OpenCore.qcow2.sha256)
echo "Built ${BUILD}/OpenCore.qcow2"
