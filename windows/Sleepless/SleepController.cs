namespace Sleepless;

/// <summary>
/// Turns "keep running with the lid closed" on and off.
///
/// On:  remembers the active plan's lid close action, sets it to "Do nothing" (battery and plugged in),
///      and holds an ES_SYSTEM_REQUIRED request so idle sleep can't kick in either.
/// Off: puts the remembered lid action back and releases the request.
/// </summary>
internal sealed class SleepController
{
    readonly AppState _state;

    public event Action? Changed;
    public bool IsEnabled => _state.Enabled;
    public string? LastError { get; private set; }
    public AppState State => _state;

    public SleepController(AppState state) => _state = state;

    /// <summary>Called at launch: if it was on before (crash, restart, login), turn it back on.</summary>
    public void RestoreOnLaunch()
    {
        if (_state.Enabled) SetEnabled(true);
        else if (_state.Scheme != null) Run(RestoreOriginals); // leftover from an interrupted turn-off
    }

    public void SetEnabled(bool on) => Run(() =>
    {
        if (on) Enable(); else Disable();
    });

    /// <summary>Re-checks the live setting. Runs every few seconds and after resume.</summary>
    public void Refresh()
    {
        if (!_state.Enabled) return;
        Run(() =>
        {
            var active = NativePower.GetActiveScheme();
            if (active != _state.Scheme)
            {
                // The user switched power plans: give the old plan its setting back and apply to the new one.
                Enable();
                return;
            }
            var (ac, dc) = NativePower.ReadLidAction(active);
            if (ac != NativePower.LidDoNothing || dc != NativePower.LidDoNothing)
            {
                // Someone changed the lid action in Settings or powercfg. Their choice wins: treat it as turned off.
                NativePower.HoldSystemAwake(false);
                _state.Enabled = false;
                _state.Scheme = null;
                _state.OriginalAc = _state.OriginalDc = null;
                StateStore.Save(_state);
            }
        });
    }

    void Enable()
    {
        var active = NativePower.GetActiveScheme();
        if (_state.Scheme is Guid previous && previous != active)
            RestoreOriginals();

        if (_state.Scheme != active)
        {
            var (ac, dc) = NativePower.ReadLidAction(active);
            _state.Scheme = active;
            _state.OriginalAc = ac;
            _state.OriginalDc = dc;
            StateStore.Save(_state); // save originals before touching anything
        }

        NativePower.WriteLidAction(active, NativePower.LidDoNothing, NativePower.LidDoNothing);
        NativePower.HoldSystemAwake(true);
        _state.Enabled = true;
        StateStore.Save(_state);
    }

    void Disable()
    {
        NativePower.HoldSystemAwake(false);
        _state.Enabled = false;
        StateStore.Save(_state);
        RestoreOriginals();
    }

    void RestoreOriginals()
    {
        if (_state.Scheme is Guid scheme && _state.OriginalAc is uint ac && _state.OriginalDc is uint dc)
        {
            try { NativePower.WriteLidAction(scheme, ac, dc); }
            catch (System.ComponentModel.Win32Exception) when (scheme != SafeActive()) { /* plan was deleted */ }
        }
        _state.Scheme = null;
        _state.OriginalAc = _state.OriginalDc = null;
        StateStore.Save(_state);
    }

    static Guid SafeActive()
    {
        try { return NativePower.GetActiveScheme(); } catch { return Guid.Empty; }
    }

    void Run(Action action)
    {
        bool wasEnabled = _state.Enabled;
        string? oldError = LastError;
        try
        {
            action();
            LastError = null;
        }
        catch (Exception ex)
        {
            LastError = ex.Message;
        }
        if (wasEnabled != _state.Enabled || oldError != LastError) Changed?.Invoke();
    }
}
