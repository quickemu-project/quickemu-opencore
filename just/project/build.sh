#!/usr/bin/env bash
# Build build/OpenCore.qcow2 from pinned upstream releases and the files in this repository.
set -euo pipefail

readonly BUILD=build
readonly ESP="${BUILD}/esp/EFI"
readonly RAW="${BUILD}/OpenCore.raw"

# Each pin is: repository, version, file, SHA-256.
readonly PINS=(
    "OpenCorePkg 1.0.5 OpenCore-1.0.5-RELEASE.zip 2608743afe81001114a85b6fba6555edbc43813b82538e1f70220aeb0662d8be"
    "Lilu 1.6.8 Lilu-1.6.8-RELEASE.zip 426dcab73061231f1578afb63059bdc72ab24994204906f030f70e65f769f962"
    "WhateverGreen 1.6.7 WhateverGreen-1.6.7-RELEASE.zip 16834950b2fcebd2dcdc202067a3c82303805001dc743b5b49be18b49f967dc7"
    "AppleALC 1.9.0 AppleALC-1.9.0-RELEASE.zip 3847dbbf5d4db0b794790e12a428457fd58bea2fff4f147126c1cb1798d5b1e0"
    "CryptexFixup 1.0.1 CryptexFixup-1.0.1-RELEASE.zip a897009452bbc969c709e0d1edfc00fbf6207249e4df80bd457ce31cf0882913"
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

for kext in Lilu WhateverGreen AppleALC CryptexFixup; do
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
