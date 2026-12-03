// HASEE W650KK after_v2: runtime routes both brightness keys through _Q12.
// Observed EC.OEM2: 0x06 = down, 0x07 = up. Read once per event.
// Requires paired, DSDT-only method-definition renames to XQ11/XQ12.
// Darwin bypasses WINF/OSYS/PSF0/CDDS gating; other OSes keep firmware behavior.
DefinitionBlock ("", "SSDT", 2, "HASEE", "BKEY", 0x00000004)
{
    External (\_SB.PCI0.LPCB.EC, DeviceObj)
    External (\_SB.PCI0.LPCB.EC.OEM2, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC.XQ11, MethodObj)
    External (\_SB.PCI0.LPCB.EC.XQ12, MethodObj)
    External (\_SB.PCI0.GFX0.DD1F, DeviceObj)

    Scope (\_SB.PCI0.LPCB.EC)
    {
        Method (_Q11, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                If (CondRefOf (\_SB.PCI0.GFX0.DD1F))
                {
                    Notify (\_SB.PCI0.GFX0.DD1F, 0x87)
                    Return (Zero)
                }
            }
            XQ11 ()
            Return (Zero)
        }

        Method (_Q12, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                If (CondRefOf (\_SB.PCI0.GFX0.DD1F))
                {
                    Local0 = OEM2
                    If (Local0 == 0x06)
                    {
                        Notify (\_SB.PCI0.GFX0.DD1F, 0x87)
                        Return (Zero)
                    }
                    If (Local0 == 0x07)
                    {
                        Notify (\_SB.PCI0.GFX0.DD1F, 0x86)
                        Return (Zero)
                    }
                }
            }
            XQ12 ()
            Return (Zero)
        }
    }
}
