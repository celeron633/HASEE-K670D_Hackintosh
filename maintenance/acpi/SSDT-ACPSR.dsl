// TEST ONLY: after_v2 AC._PSR invokes legacy CPU adjustment through ADJP.
// Runtime diagnostics found CPU0._PSS/_PPC absent with CFGD bit 0 set.
// Keep the original firmware return value and its existing update paths.
// Requires the paired DSDT-only method-definition rename _PSR -> XPSR.
DefinitionBlock ("", "SSDT", 2, "HASEE", "ACPSR", 0x00000001)
{
    External (\_SB.AC, DeviceObj)
    External (\_SB.AC.ACFG, IntObj)
    External (\_SB.AC.XPSR, MethodObj)

    Scope (\_SB.AC)
    {
        Method (_PSR, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                Return (ACFG)
            }
            Return (XPSR ())
        }
    }
}
