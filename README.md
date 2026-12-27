# Quickemu OpenCore

The OpenCore boot image that [Quickemu](https://github.com/quickemu-project/quickemu) uses to boot macOS virtual machines.

This repository builds the image from upstream [OpenCorePkg](https://github.com/acidanthera/OpenCorePkg) releases with a configuration that Quickemu controls. The image carries Cuprum graphics kits separately from the extensions that OpenCore loads.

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

Version 0.5.2 carries [Cuprum v0.1.0](https://github.com/quickemu-project/cuprum/releases/tag/v0.1.0) for experimental [installation before the first login](https://github.com/quickemu-project/cuprum/blob/v0.1.0/docs/INSTALL.md#install-before-the-first-login). OpenCore does not install the driver. Automatic installation needs a Quickemu build that recognises this image and its kit checksums.

The build uses the four graphics archives and matching source from the Cuprum release. It checks `kits/` and `build/cache/Cuprum/` before downloading missing archives.

The build checks local, cached and downloaded archives against the SHA-256 hashes in [`just/project/build.sh`](just/project/build.sh).

## Licence

The build scripts and configuration in this repository use the [Blue Oak Model License 1.0.0](LICENSE). OpenCorePkg and the kexts that the image includes are distributed under their own licences, and each release keeps their notices.
