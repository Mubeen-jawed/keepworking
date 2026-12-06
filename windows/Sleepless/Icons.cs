using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

namespace Sleepless;

/// <summary>
/// The cup glyph, drawn in code so it stays crisp at every DPI:
/// a filled, steaming cup while the PC keeps running, an empty cup on a saucer when it sleeps normally.
/// </summary>
internal static class Icons
{
    [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr hIcon);

    /// <summary>Builds a tray icon. Dispose the returned handle with <see cref="Destroy"/>.</summary>
    public static (Icon Icon, IntPtr Handle) CreateTrayIcon(bool steaming, int size)
    {
        var color = Theme.TaskbarIsLight ? Color.FromArgb(0x1A, 0x1A, 0x1A) : Color.White;
        using var bmp = new Bitmap(size, size, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(bmp))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            DrawCup(g, new RectangleF(0, 0, size, size), color, steaming, stroke: 1.6f, wave: 0.75f);
        }
        var handle = bmp.GetHicon();
        return (Icon.FromHandle(handle), handle);
    }

    public static void Destroy(IntPtr handle)
    {
        if (handle != IntPtr.Zero) DestroyIcon(handle);
    }

    /// <summary>Draws the cup in a 16×16 design grid scaled to <paramref name="r"/>.</summary>
    public static void DrawCup(Graphics g, RectangleF r, Color color, bool steaming, float stroke = 1.3f, float wave = 1.1f)
    {
        float u = r.Width / 16f;
        PointF P(float x, float y) => new(r.X + x * u, r.Y + y * u);

        using var pen = new Pen(color, Math.Max(1f, stroke * u))
        {
            LineJoin = LineJoin.Round,
            StartCap = LineCap.Round,
            EndCap = LineCap.Round,
        };

        using var body = new GraphicsPath();
        body.AddLine(P(2.2f, 6.8f), P(11.4f, 6.8f));
        body.AddBezier(P(11.4f, 6.8f), P(11.4f, 11.2f), P(9.6f, 13.4f), P(6.8f, 13.4f));
        body.AddBezier(P(6.8f, 13.4f), P(4.0f, 13.4f), P(2.2f, 11.2f), P(2.2f, 6.8f));
        body.CloseFigure();

        if (steaming)
        {
            using var fill = new SolidBrush(color);
            g.FillPath(fill, body);
        }
        g.DrawPath(pen, body);

        // Handle
        g.DrawArc(pen, r.X + 9.6f * u, r.Y + 7.6f * u, 4.2f * u, 3.6f * u, -80, 175);

        if (steaming)
        {
            foreach (var x in new[] { 4.3f, 6.8f, 9.3f })
                g.DrawBezier(pen, P(x, 5.0f), P(x - wave, 4.0f), P(x + wave, 2.6f), P(x, 1.4f));
        }
        else
        {
            // Saucer
            g.DrawLine(pen, P(1.2f, 15.0f), P(14.8f, 15.0f));
        }
    }
}
