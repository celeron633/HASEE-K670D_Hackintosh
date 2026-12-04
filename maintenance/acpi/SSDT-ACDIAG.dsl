// Diagnostic only, after_v2 firmware. Enabled for the current hardware test.
// _DSM publishes a boot-time snapshot; it does not call _PSR/ADJP,
// write EC fields, or force AC status. FF bytes mean unavailable/not read.
DefinitionBlock ("", "SSDT", 2, "HASEE", "ACDIAG", 0x00000001)
{
    External (\_SB.AC, DeviceObj)
    External (\_SB.PCI0.LPCB.EC.ADP, FieldUnitObj)
    External (\_SB.AC.ACFG, IntObj)
    External (\_SB.PCI0.LPCB.EC.ECOK, IntObj)
    External (\PSF1, FieldUnitObj)
    External (\_SB.WMI.HKDR, IntObj)
    External (\_PR.CFGD, UnknownObj)
    External (\_PR.CPU0._PSS, MethodObj)
    External (\_PR.CPU0._PPC, MethodObj)
    External (\_TZ.TZ0.PPFG, IntObj)
    Scope (\_SB.AC)
    {
        Method (_DSM, 4, Serialized)
        {
            If (!_OSI ("Darwin")) { Return (Buffer (One) { 0x00 }) }
            If (Arg2 == Zero) { Return (Buffer (One) { 0x03 }) }
            If (Arg2 != One) { Return (Buffer (One) { 0x00 }) }
            Local0 = Package ()
            {
                "acdiag-revision", Buffer () { 0x01 },
                "acdiag-acfg", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-ecok", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-psf1", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-hkdr", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-cfgd", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-adp", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-has-pss", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-has-ppc", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
                "acdiag-has-ppfg", Buffer () { 0xFF, 0xFF, 0xFF, 0xFF },
            }
            If (CondRefOf (\_SB.AC.ACFG)) { Local0 [3] = ToBuffer (\_SB.AC.ACFG) }
            If (CondRefOf (\_SB.PCI0.LPCB.EC.ECOK)) { Local0 [5] = ToBuffer (\_SB.PCI0.LPCB.EC.ECOK) }
            If (CondRefOf (\PSF1)) { Local0 [7] = ToBuffer (\PSF1) }
            If (CondRefOf (\_SB.WMI.HKDR)) { Local0 [9] = ToBuffer (\_SB.WMI.HKDR) }
            If (CondRefOf (\_PR.CFGD)) { Local0 [11] = ToBuffer (\_PR.CFGD) }
            If (CondRefOf (\_SB.PCI0.LPCB.EC.ECOK))
            {
                If (\_SB.PCI0.LPCB.EC.ECOK)
                {
                    If (CondRefOf (\_SB.PCI0.LPCB.EC.ADP))
                    {
                        Local0 [13] = ToBuffer (\_SB.PCI0.LPCB.EC.ADP)
                    }
                }
            }
            Local1 = Zero
            If (CondRefOf (\_PR.CPU0._PSS)) { Local1 = One }
            Local0 [15] = ToBuffer (Local1)
            Local1 = Zero
            If (CondRefOf (\_PR.CPU0._PPC)) { Local1 = One }
            Local0 [17] = ToBuffer (Local1)
            Local1 = Zero
            If (CondRefOf (\_TZ.TZ0.PPFG)) { Local1 = One }
            Local0 [19] = ToBuffer (Local1)
            Return (Local0)
        }
    }
}
