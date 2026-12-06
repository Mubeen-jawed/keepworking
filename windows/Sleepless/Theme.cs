using Microsoft.Win32;

namespace Sleepless;

/// <summary>Reads the Windows light/dark and accent settings so the tray icon and flyout match the system.</summary>
internal static class Theme
{
    const string PersonalizeKey = @"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize";

    /// <summary>Windows mode (taskbar, Start, Action Center). Windows 10 and 11 default to dark.</summary>
    public static bool TaskbarIsLight => ReadDword(PersonalizeKey, "SystemUsesLightTheme", 0) == 1;

    /// <summary>App mode, used for the flyout.</summary>
    public static bool AppsAreLight => ReadDword(PersonalizeKey, "AppsUseLightTheme", 1) == 1;

    public static Color Accent
    {
        get
        {
            // Stored as 0xAABBGGRR.
            int abgr = ReadDword(@"Software\Microsoft\Windows\DWM", "AccentColor", unchecked((int)0xFFD47800));
            return Color.FromArgb(255, abgr & 0xFF, (abgr >> 8) & 0xFF, (abgr >> 16) & 0xFF);
        }
    }

    public static Palette Current => AppsAreLight ? Palette.Light : Palette.Dark;

    static int ReadDword(string key, string name, int fallback)
    {
        try
        {
            using var k = Registry.CurrentUser.OpenSubKey(key);
            return k?.GetValue(name) is int v ? v : fallback;
        }
        catch { return fallback; }
    }
}

internal sealed record Palette(Color Background, Color Border, Color Card, Color CardHover, Color Text, Color SubText, Color Error)
{
    public static readonly Palette Dark = new(
        Color.FromArgb(0x20, 0x20, 0x20), Color.FromArgb(0x40, 0x40, 0x40),
        Color.FromArgb(0x2C, 0x2C, 0x2C), Color.FromArgb(0x34, 0x34, 0x34),
        Color.White, Color.FromArgb(0xA8, 0xA8, 0xA8), Color.FromArgb(0xFF, 0x99, 0xA4));

    public static readonly Palette Light = new(
        Color.FromArgb(0xF3, 0xF3, 0xF3), Color.FromArgb(0xCC, 0xCC, 0xCC),
        Color.White, Color.FromArgb(0xF9, 0xF9, 0xF9),
        Color.FromArgb(0x1A, 0x1A, 0x1A), Color.FromArgb(0x5F, 0x5F, 0x5F), Color.FromArgb(0xC4, 0x2B, 0x1C));
}
