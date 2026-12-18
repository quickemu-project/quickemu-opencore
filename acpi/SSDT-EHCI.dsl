/*
 * Names the QEMU ICH9 USB controllers EH01 and UHC1 to UHC3 so that
 * USBPorts.kext matches them. S38 is the QEMU name for the device at
 * slot 7 function 0, so it is hidden in favour of UHC1.
 */
DefinitionBlock ("", "SSDT", 2, "QUICK", "QemuUsb", 0x00001000)
{
    External (_SB_.PCI0, DeviceObj)
    External (_SB_.PCI0.S38_, DeviceObj)

    Scope (\_SB.PCI0)
    {
        Device (EH01)
        {
            Name (_ADR, 0x00070007)  // _ADR: Address
        }

        Scope (S38)
        {
            Name (_STA, Zero)  // _STA: Status
        }

        Device (UHC1)
        {
            Name (_ADR, 0x00070000)  // _ADR: Address
        }

        Device (UHC2)
        {
            Name (_ADR, 0x00070001)  // _ADR: Address
        }

        Device (UHC3)
        {
            Name (_ADR, 0x00070002)  // _ADR: Address
        }
    }
}
