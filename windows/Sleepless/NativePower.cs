using System.ComponentModel;
using System.Runtime.InteropServices;

namespace Sleepless;

/// <summary>
/// Thin wrappers over powrprof.dll (the API behind powercfg) and SetThreadExecutionState.
/// None of these need administrator rights for the active scheme.
/// </summary>
internal static class NativePower
{
    // Power buttons and lid › Lid close action. 0 = Do nothing, 1 = Sleep, 2 = Hibernate, 3 = Shut down.
    public static readonly Guid SubButtons = new("4f971e89-eebd-4455-a8de-9e59040e7347");
    public static readonly Guid LidAction = new("5ca83367-6e45-459f-a27b-476b1d01c936");
    public const uint LidDoNothing = 0;

    const uint ES_CONTINUOUS = 0x80000000;
    const uint ES_SYSTEM_REQUIRED = 0x00000001;

    [DllImport("powrprof.dll")] static extern uint PowerGetActiveScheme(IntPtr userRootPowerKey, out IntPtr activePolicyGuid);
    [DllImport("powrprof.dll")] static extern uint PowerSetActiveScheme(IntPtr userRootPowerKey, ref Guid schemeGuid);
    [DllImport("powrprof.dll")] static extern uint PowerReadACValueIndex(IntPtr rootPowerKey, ref Guid schemeGuid, ref Guid subGroup, ref Guid setting, out uint value);
    [DllImport("powrprof.dll")] static extern uint PowerReadDCValueIndex(IntPtr rootPowerKey, ref Guid schemeGuid, ref Guid subGroup, ref Guid setting, out uint value);
    [DllImport("powrprof.dll")] static extern uint PowerWriteACValueIndex(IntPtr rootPowerKey, ref Guid schemeGuid, ref Guid subGroup, ref Guid setting, uint value);
    [DllImport("powrprof.dll")] static extern uint PowerWriteDCValueIndex(IntPtr rootPowerKey, ref Guid schemeGuid, ref Guid subGroup, ref Guid setting, uint value);
    [DllImport("kernel32.dll")] static extern IntPtr LocalFree(IntPtr hMem);
    [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint esFlags);

    static void Check(uint result, string what)
    {
        if (result != 0) throw new Win32Exception((int)result, $"{what} failed ({result})");
    }

    public static Guid GetActiveScheme()
    {
        Check(PowerGetActiveScheme(IntPtr.Zero, out var ptr), "Reading the active power plan");
        try { return Marshal.PtrToStructure<Guid>(ptr); }
        finally { LocalFree(ptr); }
    }

    public static (uint Ac, uint Dc) ReadLidAction(Guid scheme)
    {
        Guid sub = SubButtons, setting = LidAction;
        Check(PowerReadACValueIndex(IntPtr.Zero, ref scheme, ref sub, ref setting, out var ac), "Reading the lid action");
        Check(PowerReadDCValueIndex(IntPtr.Zero, ref scheme, ref sub, ref setting, out var dc), "Reading the lid action");
        return (ac, dc);
    }

    public static void WriteLidAction(Guid scheme, uint ac, uint dc)
    {
        Guid sub = SubButtons, setting = LidAction;
        Check(PowerWriteACValueIndex(IntPtr.Zero, ref scheme, ref sub, ref setting, ac), "Changing the lid action");
        Check(PowerWriteDCValueIndex(IntPtr.Zero, ref scheme, ref sub, ref setting, dc), "Changing the lid action");
        // Values written to the active plan only take effect once the plan is re-applied.
        if (scheme == GetActiveScheme())
            Check(PowerSetActiveScheme(IntPtr.Zero, ref scheme), "Applying the power plan");
    }

    /// <summary>Blocks idle sleep for as long as the calling (UI) thread lives, or until released.</summary>
    public static void HoldSystemAwake(bool hold) =>
        SetThreadExecutionState(hold ? ES_CONTINUOUS | ES_SYSTEM_REQUIRED : ES_CONTINUOUS);
}
