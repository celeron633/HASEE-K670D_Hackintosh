// Fn+F1 observed as EC._Q0A three times on this machine, 2026-12-04.
// Requires the paired DSDT method-definition rename and RemapPrntScr=true.
DefinitionBlock ("", "SSDT", 2, "HASEE", "TPAD", 0x00000001)
{
    External (\_SB.PCI0.LPCB.EC, DeviceObj)
    External (\_SB.PCI0.LPCB.EC.XQ0A, MethodObj)
    External (\_SB.PCI0.LPCB.PS2K, DeviceObj)

    Scope (\_SB.PCI0.LPCB.EC)
    {
        Method (_Q0A, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                // VoodooPS2: 04 sends extended scan-code make + break.
                Notify (\_SB.PCI0.LPCB.PS2K, 0x0437)
            }
            Else
            {
                XQ0A ()
            }
        }
    }
}
