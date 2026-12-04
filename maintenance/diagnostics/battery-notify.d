/* Read-only, bounded runtime trace. Run: sudo dtrace -qs battery-notify.d
 * Counts OSString returns carrying ACPI method names, not AML entry probes.
 * Notification code is the UInt32 pointed to by messageArgument.
 * This script requires the relevant FBT probes to be available.
 */
#pragma D option quiet

fbt:mach_kernel:*getCStringNoCopy*:return
/pid == 0 && arg1 != 0/
{
    self->method = stringof(arg1);
}

fbt:mach_kernel:*getCStringNoCopy*:return
/pid == 0 && arg1 != 0 && (self->method == "_BST" ||
 self->method == "_PSR" || self->method == "_STA" ||
 self->method == "_BIF" || self->method == "_BIX")/
{
    @methods[self->method] = count();
}

fbt:mach_kernel:_ZN9IOService14messageClientsEjPvm:entry
/pid == 0 && arg1 == 0xe0028010 && arg2 != 0/
{
    @notifications[*(uint32_t *)arg2] = count();
}

tick-5s
{
    exit(0);
}

END
{
    printf("ACPI method-name observations (5 seconds):\n");
    printa("%-6s %@d\n", @methods);
    printf("ACPI notification codes (all devices, 5 seconds):\n");
    printa("0x%x %@d\n", @notifications);
}
