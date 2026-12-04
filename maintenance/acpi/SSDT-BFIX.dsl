// W650KK after_v2: break BAT0 information-notification feedback in UPBS.
// Requires DSDT-only UPBS method-definition rename to XPBS.
// Preserve the firmware status calculation; normalize capacity like UPBI,
// refresh the cached information before sending a change notification.
DefinitionBlock ("", "SSDT", 2, "HASEE", "BFIX", 0x00000001)
{
    External (\_SB.BAT0, DeviceObj)
    External (\_SB.BAT0.XPBS, MethodObj)
    External (\_SB.BAT0.UPBI, MethodObj)
    External (\_SB.BAT0.IVBS, MethodObj)
    External (\_SB.BAT0.PBST, PkgObj)
    External (\_SB.BAT0.BFCC, IntObj)
    External (\_SB.AC.ACFG, IntObj)
    External (\_SB.PCI0.LPCB.EC.BAT0, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC.BST0, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC.BPR0, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC.BRC0, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC.BPV0, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC.BFC0, FieldUnitObj)

    Scope (\_SB.BAT0)
    {
        Method (UPBS, 0, Serialized)
        {
            If (!_OSI ("Darwin"))
            {
                XPBS ()
                Return (Zero)
            }
            If (\_SB.PCI0.LPCB.EC.BAT0)
            {
                Local0 = Zero
                Local1 = Zero
                If (\_SB.AC.ACFG)
                {
                    If ((\_SB.PCI0.LPCB.EC.BST0 & 0x02) == 0x02)
                    {
                        Local0 |= 0x02
                        Local1 = (\_SB.PCI0.LPCB.EC.BPR0 & 0xFFFF)
                    }
                }
                Else
                {
                    Local0 |= One
                    Local1 = (\_SB.PCI0.LPCB.EC.BPR0 & 0xFFFF)
                }
                Local7 = (Local1 & 0x8000)
                If (Local7 == 0x8000)
                {
                    Local1 ^= 0xFFFF
                }
                Local2 = (\_SB.PCI0.LPCB.EC.BRC0 & 0xFFFF)
                Local3 = (\_SB.PCI0.LPCB.EC.BPV0 & 0xFFFF)
                PBST [Zero] = Local0
                PBST [One] = Local1
                PBST [0x02] = Local2
                PBST [0x03] = Local3
                If (BFCC != (\_SB.PCI0.LPCB.EC.BFC0 & 0xFFFF))
                {
                    UPBI ()
                    Notify (BAT0, 0x81)
                }
            }
            Else
            {
                IVBS ()
            }
            Return (Zero)
        }
    }
}
