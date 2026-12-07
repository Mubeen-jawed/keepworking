using System.Runtime.InteropServices;

namespace Sleepless;

/// <summary>Whether this copy runs from an MSIX package (the Microsoft Store build).</summary>
internal static class Packaging
{
    public const string AppName = "keepworking";

    const int AppModelErrorNoPackage = 15700;

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern int GetCurrentPackageFullName(ref int packageFullNameLength, System.Text.StringBuilder? packageFullName);

    public static bool IsPackaged { get; } = Detect();

    static bool Detect()
    {
        try
        {
            int length = 0;
            return GetCurrentPackageFullName(ref length, null) != AppModelErrorNoPackage;
        }
        catch (EntryPointNotFoundException)
        {
            return false; // Windows older than 8
        }
    }
}
