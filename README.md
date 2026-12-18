# Quickemu OpenCore

The OpenCore boot image that [Quickemu](https://github.com/quickemu-project/quickemu) uses to boot macOS virtual machines.

Quickemu downloads its OpenCore image from [OSX-KVM](https://github.com/kholia/OSX-KVM) today. This repository builds that image from upstream [OpenCorePkg](https://github.com/acidanthera/OpenCorePkg) releases with a configuration that Quickemu controls, and publishes it as a release for `quickget` to download.

## Build

```shell
nix develop --command just build
```

The build needs no root. It writes `build/OpenCore.qcow2`, `build/OpenCore.qcow2.sha256` and `build/NOTICES.txt`. A pushed `v*` tag publishes these three files as a GitHub release.

The image is a 150 MiB GPT disk with one FAT16 EFI partition. It contains:

- OpenCorePkg 1.0.5: `OpenCore.efi`, `BOOTx64.efi`, the `OpenRuntime`, `OpenHfsPlus`, `OpenPartitionDxe` and `ResetNvramEntry` drivers, and `OpenShell.efi`.
- Lilu 1.6.8, WhateverGreen 1.6.7, AppleALC 1.9.0 and CryptexFixup 1.0.1.
- From this repository: [`config.plist`](config.plist), the ACPI tables in [`acpi/`](acpi) and the code-free kexts in [`kexts/`](kexts).

The build downloads each upstream release from GitHub and checks it against the SHA-256 in [`just/project/build.sh`](just/project/build.sh).

## Licence

The build scripts and configuration in this repository use the [Blue Oak Model License 1.0.0](LICENSE). OpenCorePkg and the kexts that the image includes are distributed under their own licences, and each release keeps their notices.
