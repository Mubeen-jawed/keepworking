namespace Sleepless;

internal static class Program
{
    public const string MutexName = @"Local\Sleepless.SingleInstance";

    [STAThread]
    static void Main(string[] args)
    {
        // Used by the uninstaller: quit any running copy and give the PC its normal sleep back.
        if (args.Any(a => string.Equals(a, "--quit", StringComparison.OrdinalIgnoreCase)))
        {
            QuitAndRestore();
            return;
        }

        using var mutex = new Mutex(true, MutexName, out bool isFirst);
        if (!isFirst)
        {
            // Already running: ask that instance to open its flyout instead.
            Signal(TrayApp.ShowEventName);
            return;
        }

        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        using var app = new TrayApp();
        Application.Run(app);
    }

    static void QuitAndRestore()
    {
        // A running copy restores the lid setting itself when it quits.
        if (Signal(TrayApp.QuitEventName))
        {
            using var mutex = new Mutex(false, MutexName);
            try { if (mutex.WaitOne(TimeSpan.FromSeconds(10))) mutex.ReleaseMutex(); }
            catch (AbandonedMutexException) { }
        }

        // If it had crashed or been killed while on, restore from the saved state instead.
        var state = StateStore.Load();
        if (state.Enabled || state.Scheme != null)
            new SleepController(state).SetEnabled(false);
    }

    static bool Signal(string eventName)
    {
        try
        {
            using var handle = EventWaitHandle.OpenExisting(eventName);
            handle.Set();
            return true;
        }
        catch (WaitHandleCannotBeOpenedException)
        {
            return false;
        }
    }
}
