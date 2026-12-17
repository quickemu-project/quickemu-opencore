# Quickemu OpenCore

The OpenCore boot image that [Quickemu](https://github.com/quickemu-project/quickemu) uses to boot macOS virtual machines.

Quickemu downloads its OpenCore image from [OSX-KVM](https://github.com/kholia/OSX-KVM) today. This repository will build that image from upstream [OpenCorePkg](https://github.com/acidanthera/OpenCorePkg) releases with a configuration that Quickemu controls, and publish it as a release that `quickget` downloads.

Nothing is built here yet.

## Licence

The build scripts and configuration in this repository use the [Blue Oak Model License 1.0.0](LICENSE). OpenCorePkg and the kexts that the image includes are distributed under their own licences, and each release keeps their notices.
