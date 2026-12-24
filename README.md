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

Version 0.5.1 updates the kits for experimental [installation before the first login](https://github.com/quickemu-project/cuprum/blob/86472c4af1dac36baac7944b9342e095316dbc72/docs/INSTALL.md#install-before-the-first-login). OpenCore does not install them.

Unlike v0.5.0, the immutable [v0.5.1 release tag](https://github.com/quickemu-project/quickemu-opencore/tree/v0.5.1/kits) includes the four Cuprum kits and matching source in `kits/`. The development branch keeps no copies. When the files are absent, the build reuses `build/cache/Cuprum/` or downloads the archives from the tag.

The build checks local, cached and downloaded archives against the SHA-256 hashes in [`just/project/build.sh`](just/project/build.sh).

## Licence

The build scripts and configuration in this repository use the [Blue Oak Model License 1.0.0](LICENSE). OpenCorePkg and the kexts that the image includes are distributed under their own licences, and each release keeps their notices.
