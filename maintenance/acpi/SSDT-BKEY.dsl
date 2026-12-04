// HASEE W650KK after_v2: enable the firmware's ACPI brightness mode.
// OEM2 at offset C9 is not a proven direction code; do not map 06/07.
// WINF bit 0 (offset DA) is set by the original EC _REG for supported OSes.
// Requires paired, DSDT-only method-definition renames to XQ11/XQ12.
// Other OSes keep the original query methods and never call BKMD.
DefinitionBlock ("", "SSDT", 2, "HASEE", "BKEY", 0x00000005)
{
    External (\_SB.PCI0.LPCB.EC, DeviceObj)
    External (\_SB.PCI0.LPCB.EC.WINF, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC.XQ11, MethodObj)
    External (\_SB.PCI0.LPCB.EC.XQ12, MethodObj)
    External (\_SB.PCI0.GFX0.DD1F, DeviceObj)

    Scope (\_SB.PCI0.LPCB.EC)
    {
        // No EC._INI exists in the reviewed after_v2 firmware namespace.
        Method (_INI, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                BKMD ()
            }
        }

        // Return the previous mode. Preserve all other WINF bits.
        Method (BKMD, 0, Serialized)
        {
            Local0 = WINF
            If (!(Local0 & One))
            {
                WINF = (Local0 | One)
            }
            Return (Local0 & One)
        }

        Method (_Q11, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                // If firmware reset the mode (e.g. on wake), re-arm it and
                // discard this ambiguous legacy-mode query, not all keys.
                If (!BKMD ()) { Return (Zero) }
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
                If (!BKMD ()) { Return (Zero) }
                If (CondRefOf (\_SB.PCI0.GFX0.DD1F))
                {
                    Notify (\_SB.PCI0.GFX0.DD1F, 0x86)
                    Return (Zero)
                }
            }
            XQ12 ()
            Return (Zero)
        }
    }
}
