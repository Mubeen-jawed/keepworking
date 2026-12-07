using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Runtime.InteropServices;

namespace Sleepless;

/// <summary>
/// The small panel that opens above the tray icon, like the Wi‑Fi and Bluetooth flyouts.
/// It holds a single switch. Everything is painted by hand so it scales cleanly and follows light/dark mode.
/// </summary>
internal sealed class FlyoutForm : Form
{
    const int DesignWidth = 340;
    const int DesignHeight = 140;

    readonly SleepController _controller;
    readonly System.Windows.Forms.Timer _animation = new() { Interval = 15 };

    Palette _palette = Theme.Current;
    Color _accent = Theme.Accent;
    float _knob;          // 0 = off, 1 = on (animated)
    bool _hover, _pressed;
    Font? _titleFont, _labelFont, _subFont;
    int _fontDpi;

    public long LastHiddenAt { get; private set; }

    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);

    public FlyoutForm(SleepController controller)
    {
        _controller = controller;
        _knob = controller.IsEnabled ? 1 : 0;

        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        TopMost = true;
        StartPosition = FormStartPosition.Manual;
        KeyPreview = true;
        AutoScaleMode = AutoScaleMode.None;
        DoubleBuffered = true;
        Text = Packaging.AppName;
        AccessibleName = Packaging.AppName;

        _animation.Tick += (_, _) => StepAnimation();
        _controller.Changed += OnControllerChanged;
    }

    protected override CreateParams CreateParams
    {
        get
        {
            var cp = base.CreateParams;
            cp.ClassStyle |= 0x00020000; // CS_DROPSHADOW
            cp.ExStyle |= 0x00000080;    // WS_EX_TOOLWINDOW: keep out of Alt+Tab
            return cp;
        }
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        int round = 2; // DWMWCP_ROUND on Windows 11; ignored on Windows 10
        DwmSetWindowAttribute(Handle, 33, ref round, sizeof(int));
    }

    int S(float v) => (int)Math.Round(v * DeviceDpi / 96f);

    Rectangle CardRect => new(S(12), S(54), ClientSize.Width - S(24), S(74));
    Rectangle ToggleRect
    {
        get
        {
            var card = CardRect;
            return new Rectangle(card.Right - S(18) - S(40), card.Top + (card.Height - S(20)) / 2, S(40), S(20));
        }
    }

    /// <summary>Opens the flyout next to the tray, on whichever edge the taskbar is.</summary>
    public void ShowNear(Point cursor)
    {
        _palette = Theme.Current;
        _accent = Theme.Accent;
        _knob = _controller.IsEnabled ? 1 : 0;

        var screen = Screen.FromPoint(cursor);
        var wa = screen.WorkingArea;
        var b = screen.Bounds;

        if (!IsHandleCreated) CreateHandle();
        ClientSize = new Size(S(DesignWidth), S(DesignHeight));
        int w = Width, h = Height, m = S(12);
        int x, y;

        if (wa.Bottom < b.Bottom) { x = cursor.X - w / 2; y = wa.Bottom - h - m; }
        else if (wa.Top > b.Top) { x = cursor.X - w / 2; y = wa.Top + m; }
        else if (wa.Left > b.Left) { x = wa.Left + m; y = cursor.Y - h / 2; }
        else if (wa.Right < b.Right) { x = wa.Right - w - m; y = cursor.Y - h / 2; }
        else { x = wa.Right - w - m; y = wa.Bottom - h - m; }

        x = Compat.Clamp(x, wa.Left + m, wa.Right - w - m);
        y = Compat.Clamp(y, wa.Top + m, wa.Bottom - h - m);
        Location = new Point(x, y);

        Show();
        Activate();
        SetForegroundWindow(Handle);
        Invalidate();
    }

    protected override void OnDeactivate(EventArgs e)
    {
        base.OnDeactivate(e);
        HideFlyout();
    }

    void HideFlyout()
    {
        if (!Visible) return;
        LastHiddenAt = Compat.NowMs;
        _hover = _pressed = false;
        Hide();
    }

    protected override void OnDpiChanged(DpiChangedEventArgs e)
    {
        base.OnDpiChanged(e);
        ClientSize = new Size(S(DesignWidth), S(DesignHeight));
        Invalidate();
    }

    void Toggle()
    {
        _controller.SetEnabled(!_controller.IsEnabled);
        _animation.Start();
        Invalidate();
    }

    void OnControllerChanged()
    {
        if (!IsHandleCreated) return;
        this.Post(() => { _animation.Start(); Invalidate(); });
    }

    void StepAnimation()
    {
        float target = _controller.IsEnabled ? 1 : 0;
        float step = 0.16f;
        _knob = _knob < target ? Math.Min(target, _knob + step) : Math.Max(target, _knob - step);
        if (_knob == target) _animation.Stop();
        Invalidate();
    }

    // ── Input ────────────────────────────────────────────────────────────────

    protected override void OnMouseMove(MouseEventArgs e)
    {
        bool hover = CardRect.Contains(e.Location);
        if (hover != _hover) { _hover = hover; Cursor = hover ? Cursors.Hand : Cursors.Default; Invalidate(); }
    }

    protected override void OnMouseLeave(EventArgs e)
    {
        _hover = _pressed = false;
        Cursor = Cursors.Default;
        Invalidate();
    }

    protected override void OnMouseDown(MouseEventArgs e)
    {
        if (e.Button == MouseButtons.Left && CardRect.Contains(e.Location)) { _pressed = true; Invalidate(); }
    }

    protected override void OnMouseUp(MouseEventArgs e)
    {
        bool click = _pressed && CardRect.Contains(e.Location);
        _pressed = false;
        if (click) Toggle(); else Invalidate();
    }

    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        switch (keyData)
        {
            case Keys.Escape: HideFlyout(); return true;
            case Keys.Space:
            case Keys.Enter: Toggle(); return true;
        }
        return base.ProcessCmdKey(ref msg, keyData);
    }

    // ── Painting ─────────────────────────────────────────────────────────────

    void EnsureFonts()
    {
        if (_fontDpi == DeviceDpi && _titleFont != null) return;
        _titleFont?.Dispose(); _labelFont?.Dispose(); _subFont?.Dispose();
        _titleFont = new Font("Segoe UI Semibold", S(14), GraphicsUnit.Pixel);
        _labelFont = new Font("Segoe UI", S(14), GraphicsUnit.Pixel);
        _subFont = new Font("Segoe UI", S(12), GraphicsUnit.Pixel);
        _fontDpi = DeviceDpi;
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        EnsureFonts();
        var g = e.Graphics;
        var p = _palette;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;
        g.Clear(p.Background);

        using (var border = new Pen(p.Border))
            g.DrawRectangle(border, 0, 0, ClientSize.Width - 1, ClientSize.Height - 1);

        bool on = _controller.IsEnabled;

        // Header: cup + app name + one-line status
        var iconRect = new RectangleF(S(18), S(17), S(20), S(20));
        Icons.DrawCup(g, iconRect, on ? _accent : p.Text, on);
        TextRenderer.DrawText(g, Packaging.AppName, _titleFont, new Point(S(46), S(10)), p.Text, p.Background, TextFormatFlags.NoPadding);
        string status = on ? "Your PC keeps working with the lid closed" : "Your PC sleeps normally";
        TextRenderer.DrawText(g, status, _subFont, new Point(S(46), S(29)), p.SubText, p.Background, TextFormatFlags.NoPadding);

        // Card with the switch
        var card = CardRect;
        var cardColor = _hover ? (_pressed ? p.Card : p.CardHover) : p.Card;
        using (var path = RoundedRect(card, S(6)))
        using (var fill = new SolidBrush(cardColor))
        using (var outline = new Pen(p.Border))
        {
            g.FillPath(fill, path);
            g.DrawPath(outline, path);
        }

        var toggle = ToggleRect;
        int textLeft = card.Left + S(16);
        int textWidth = toggle.Left - S(12) - textLeft;
        TextRenderer.DrawText(g, "Keep running when lid is closed", _labelFont,
            new Rectangle(textLeft, card.Top + S(16), textWidth, S(20)), p.Text, cardColor,
            TextFormatFlags.NoPadding | TextFormatFlags.EndEllipsis);

        string detail = _controller.LastError is string err
            ? err
            : on ? "On · apps and agents keep working" : "Off · closing the lid sleeps the PC";
        TextRenderer.DrawText(g, detail, _subFont,
            new Rectangle(textLeft, card.Top + S(40), textWidth, S(18)),
            _controller.LastError != null ? p.Error : p.SubText, cardColor,
            TextFormatFlags.NoPadding | TextFormatFlags.EndEllipsis);

        DrawSwitch(g, toggle, _knob, p);
    }

    void DrawSwitch(Graphics g, Rectangle r, float t, Palette p)
    {
        float radius = r.Height / 2f;
        using var track = new GraphicsPath();
        track.AddArc(r.X, r.Y, r.Height, r.Height, 90, 180);
        track.AddArc(r.Right - r.Height, r.Y, r.Height, r.Height, 270, 180);
        track.CloseFigure();

        var offColor = p.SubText;
        if (t > 0)
        {
            using var fill = new SolidBrush(Color.FromArgb((int)(255 * t), _accent));
            g.FillPath(fill, track);
        }
        if (t < 1)
        {
            using var outline = new Pen(Color.FromArgb((int)(255 * (1 - t)), offColor), Math.Max(1f, S(1)));
            g.DrawPath(outline, track);
        }

        float knobOff = S(12), knobOn = S(14);
        float d = knobOff + (knobOn - knobOff) * t;
        float left = r.X + radius;
        float right = r.Right - radius;
        float cx = left + (right - left) * t;
        float cy = r.Y + radius;
        var knobColor = Blend(offColor, IsLight(_accent) ? Color.Black : Color.White, t);
        using var knob = new SolidBrush(knobColor);
        g.FillEllipse(knob, cx - d / 2, cy - d / 2, d, d);
    }

    static GraphicsPath RoundedRect(Rectangle r, int radius)
    {
        int d = radius * 2;
        var path = new GraphicsPath();
        path.AddArc(r.X, r.Y, d, d, 180, 90);
        path.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        path.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
        path.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        path.CloseFigure();
        return path;
    }

    static Color Blend(Color a, Color b, float t) => Color.FromArgb(
        (int)(a.R + (b.R - a.R) * t), (int)(a.G + (b.G - a.G) * t), (int)(a.B + (b.B - a.B) * t));

    static bool IsLight(Color c) => (c.R * 299 + c.G * 587 + c.B * 114) / 1000 > 160;

    protected override void Dispose(bool disposing)
    {
        if (disposing)
        {
            _controller.Changed -= OnControllerChanged;
            _animation.Dispose();
            _titleFont?.Dispose(); _labelFont?.Dispose(); _subFont?.Dispose();
        }
        base.Dispose(disposing);
    }
}
