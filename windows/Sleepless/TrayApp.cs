using Microsoft.Win32;

namespace Sleepless;

/// <summary>
/// The notification-area icon (next to Wi‑Fi, volume and Bluetooth).
/// Left click opens the flyout with the switch; right click shows Start with Windows and Quit.
/// </summary>
internal sealed class TrayApp : ApplicationContext
{
    public const string ShowEventName = @"Local\Sleepless.ShowFlyout";
    public const string QuitEventName = @"Local\Sleepless.Quit";

    readonly SleepController _controller;
    readonly NotifyIcon _tray;
    readonly FlyoutForm _flyout;
    readonly Control _invoker = new();
    readonly System.Windows.Forms.Timer _watchdog = new() { Interval = 5000 };
    readonly EventWaitHandle _showEvent;
    readonly RegisteredWaitHandle _showWait;
    readonly EventWaitHandle _quitEvent;
    readonly RegisteredWaitHandle _quitWait;
    readonly ToolStripMenuItem _toggleItem, _startupItem;
    IntPtr _iconHandle;
    bool _quitting;

    public TrayApp()
    {
        _invoker.CreateControl();

        var state = StateStore.Load();
        _controller = new SleepController(state);
        _controller.Changed += UpdateTray;

        _flyout = new FlyoutForm(_controller);

        _toggleItem = new ToolStripMenuItem("Keep running when lid is closed", null, (_, _) => _controller.SetEnabled(!_controller.IsEnabled));
        // Store build: Windows runs the package's startup task, which the user controls in Settings.
        _startupItem = Packaging.IsPackaged
            ? new ToolStripMenuItem("Start with Windows…", null, (_, _) => OpenStartupSettings())
            : new ToolStripMenuItem("Start with Windows", null, (_, _) => ToggleStartup());
        var menu = new ContextMenuStrip();
        menu.Items.Add(_toggleItem);
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add(_startupItem);
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add(new ToolStripMenuItem("Quit " + Packaging.AppName, null, (_, _) => Quit()));
        menu.Opening += (_, _) =>
        {
            _toggleItem.Checked = _controller.IsEnabled;
            if (!Packaging.IsPackaged) _startupItem.Checked = Startup.IsEnabled;
        };

        _tray = new NotifyIcon { ContextMenuStrip = menu, Visible = false };
        _tray.MouseUp += OnTrayMouseUp;

        // First launch: start with Windows by default, like a system tray utility should.
        // (The Store package declares its own startup task, enabled by default.)
        bool firstRun = !state.FirstRunDone;
        if (firstRun)
        {
            if (!Packaging.IsPackaged) TrySetStartup(true);
            state.FirstRunDone = true;
            StateStore.Save(state);
        }
        else if (!Packaging.IsPackaged)
        {
            Startup.RefreshPathIfEnabled();
        }

        _controller.RestoreOnLaunch();
        UpdateTray();
        _tray.Visible = true;

        if (firstRun)
            _tray.ShowBalloonTip(10000, Packaging.AppName + " is running",
                "Click the cup near the clock to keep your PC working with the lid closed. " +
                "If you can't see it, click ^ and drag it onto the taskbar." +
                // A Store app can't run anything when it's uninstalled, so it can't put the lid setting back then.
                (Packaging.IsPackaged ? " Turn the switch off before you uninstall." : ""), ToolTipIcon.Info);

        _watchdog.Tick += (_, _) => _controller.Refresh();
        _watchdog.Start();

        SystemEvents.PowerModeChanged += OnPowerModeChanged;
        SystemEvents.UserPreferenceChanged += OnUserPreferenceChanged;
        SystemEvents.DisplaySettingsChanged += OnDisplaySettingsChanged;

        // A second launch of keepworking.exe just opens this instance's flyout.
        _showEvent = new EventWaitHandle(false, EventResetMode.AutoReset, ShowEventName);
        _showWait = ThreadPool.RegisterWaitForSingleObject(_showEvent,
            (_, _) => _invoker.Post(() => _flyout.ShowNear(Cursor.Position)), null, Timeout.Infinite, false);

        // `keepworking.exe --quit` (run by the uninstaller) asks this instance to quit and restore sleep.
        _quitEvent = new EventWaitHandle(false, EventResetMode.AutoReset, QuitEventName);
        _quitWait = ThreadPool.RegisterWaitForSingleObject(_quitEvent,
            (_, _) => _invoker.Post(Quit), null, Timeout.Infinite, true);
    }

    void OnTrayMouseUp(object? sender, MouseEventArgs e)
    {
        if (e.Button != MouseButtons.Left) return;
        if (_flyout.Visible) { _flyout.Hide(); return; }
        // Clicking the icon while the flyout is open first deactivates (and hides) it; don't reopen it.
        if (Compat.NowMs - _flyout.LastHiddenAt < 300) return;
        _flyout.ShowNear(Cursor.Position);
    }

    void UpdateTray()
    {
        bool on = _controller.IsEnabled;
        var (icon, handle) = Icons.CreateTrayIcon(on, SystemInformation.SmallIconSize.Width);
        var oldHandle = _iconHandle;
        _tray.Icon = icon;
        _iconHandle = handle;
        Icons.Destroy(oldHandle);

        _tray.Text = _controller.LastError != null
            ? Packaging.AppName + ": couldn't change the lid setting"
            : on ? Packaging.AppName + ": On, keeps working with the lid closed"
                 : Packaging.AppName + ": Off, sleeps normally";
    }

    void ToggleStartup() => TrySetStartup(!Startup.IsEnabled);

    static void OpenStartupSettings()
    {
        try { System.Diagnostics.Process.Start("ms-settings:startupapps"); }
        catch { System.Diagnostics.Process.Start("taskmgr.exe", "/0 /startup"); }
    }

    void TrySetStartup(bool enabled)
    {
        try { Startup.Set(enabled); }
        catch (Exception ex)
        {
            _tray.ShowBalloonTip(5000, Packaging.AppName, "Couldn't change Start with Windows: " + ex.Message, ToolTipIcon.Warning);
        }
    }

    void OnPowerModeChanged(object? sender, PowerModeChangedEventArgs e)
    {
        if (e.Mode == PowerModes.Resume || e.Mode == PowerModes.StatusChange)
            _invoker.Post(() => _controller.Refresh());
    }

    void OnUserPreferenceChanged(object? sender, UserPreferenceChangedEventArgs e) =>
        _invoker.Post(UpdateTray); // light/dark taskbar switched

    void OnDisplaySettingsChanged(object? sender, EventArgs e) =>
        _invoker.Post(UpdateTray); // DPI changed

    /// <summary>Quitting puts the original lid action back so the PC sleeps normally again.</summary>
    void Quit()
    {
        if (_quitting) return;
        _quitting = true;
        if (_controller.IsEnabled) _controller.SetEnabled(false);
        ExitThread();
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing)
        {
            SystemEvents.PowerModeChanged -= OnPowerModeChanged;
            SystemEvents.UserPreferenceChanged -= OnUserPreferenceChanged;
            SystemEvents.DisplaySettingsChanged -= OnDisplaySettingsChanged;
            _showWait.Unregister(null);
            _showEvent.Dispose();
            _quitWait.Unregister(null);
            _quitEvent.Dispose();
            _watchdog.Dispose();
            _tray.Visible = false;
            _tray.Dispose();
            Icons.Destroy(_iconHandle);
            _flyout.Dispose();
            _invoker.Dispose();
        }
        base.Dispose(disposing);
    }
}
