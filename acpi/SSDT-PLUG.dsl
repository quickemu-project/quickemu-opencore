/*
 * Sets plugin-type to 1 on the first QEMU CPU so that macOS loads
 * X86PlatformPlugin for CPU power management.
 */
DefinitionBlock ("", "SSDT", 2, "QUICK", "CpuPlug", 0x00001000)
{
    External (_SB_.CPUS.C000, DeviceObj)

    Scope (\_SB.CPUS.C000)
    {
        Method (_DSM, 4, NotSerialized)  // _DSM: Device-Specific Method
        {
            If ((Arg0 == ToUUID ("a0b5b7c6-1318-441c-b0c9-fe695eaf949b")))
            {
                If ((Arg1 == One))
                {
                    If ((Arg2 == Zero))
                    {
                        Return (Buffer (One)
                        {
                            0x03
                        })
                    }

                    If ((Arg2 == One))
                    {
                        Return (Package (0x02)
                        {
                            "plugin-type",
                            One
                        })
                    }
                }
            }

            Return (Buffer (One)
            {
                0x00
            })
        }
    }
}
