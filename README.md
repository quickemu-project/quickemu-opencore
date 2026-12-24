# Quickemu OpenCore

The OpenCore boot image that [Quickemu](https://github.com/quickemu-project/quickemu) uses to boot macOS virtual machines.

This repository builds the image from upstream [OpenCorePkg](https://github.com/acidanthera/OpenCorePkg) releases with a configuration that Quickemu controls. `quickget` pins v0.5.0, which carries verified Cuprum kits separately from the extensions that OpenCore loads.

## Build

```shell
nix develop --command just build
```

The build needs no root. It writes `build/OpenCore.qcow2`, `build/OpenCore.qcow2.sha256` and `build/NOTICES.txt`. A pushed `v*` tag publishes these three files as a GitHub release.

The image is a 150 MiB GPT disk with one FAT16 EFI partition. It contains:

- OpenCorePkg 1.0.8: `OpenCore.efi`, `BOOTx64.efi`, the `OpenRuntime`, `OpenHfsPlus`, `OpenPartitionDxe` and `ResetNvramEntry` drivers, and `OpenShell.efi`.
- Lilu 1.7.2 and WhateverGreen 1.7.1.
- [Cuprum](https://github.com/quickemu-project/cuprum) graphics archives under `/Cuprum/` for targets `10.15`, `11.0`, `12.0` and `13.0`, with the matching source, licence, notice and checksums.
- From this repository: [`config.plist`](config.plist), the ACPI tables in [`acpi/`](acpi) and the code-free kexts in [`kexts/`](kexts).

The build checks upstream releases and Cuprum graphics archives against the SHA-256 hashes in [`just/project/build.sh`](just/project/build.sh). After the Cuprum artefacts expire, follow [`NOTICES.txt`](NOTICES.txt) to restore the build cache from the release image.

## Licence

The build scripts and configuration in this repository use the [Blue Oak Model License 1.0.0](LICENSE). OpenCorePkg and the kexts that the image includes are distributed under their own licences, and each release keeps their notices.
