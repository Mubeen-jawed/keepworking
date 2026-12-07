using System.Diagnostics;

// Small helpers so the app builds against .NET Framework 4.8, which ships with every supported
// Windows 10 and 11. That keeps keepworking.exe tiny with nothing extra for users to install.

namespace System.Runtime.CompilerServices
{
    /// <summary>Lets C# records compile on .NET Framework.</summary>
    internal static class IsExternalInit { }
}

namespace Sleepless
{
    internal static class Compat
    {
        static readonly Stopwatch Clock = Stopwatch.StartNew();

        /// <summary>Monotonic milliseconds, like Environment.TickCount64.</summary>
        public static long NowMs => Clock.ElapsedMilliseconds;

        public static int Clamp(int value, int min, int max) => value < min ? min : value > max ? max : value;

        /// <summary>Control.BeginInvoke that takes a lambda.</summary>
        public static void Post(this Control control, Action action) => control.BeginInvoke(action);
    }
}
