# Сердце для Яны: собирается из кода, бьётся, пишет признание.
# Запуск: Start.bat  или  powershell -ExecutionPolicy Bypass -File .\Yana.ps1
# Разверни окно на весь экран (Alt+Enter или кнопка "развернуть") - будет красивее.
$Host.UI.RawUI.WindowTitle = 'Яна ♥'
$src = @'
using System;
using System.Text;
using System.Diagnostics;
using System.Threading;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class YanaHeart
{
    [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int n);
    [DllImport("kernel32.dll")] static extern bool GetConsoleMode(IntPtr h, out uint m);
    [DllImport("kernel32.dll")] static extern bool SetConsoleMode(IntPtr h, uint m);

    class Cell { public int r, c; public double delay, dur; public bool edge; }
    class Drop { public int c; public double y, speed; public int len; }
    class Fl { public double x, y, vy, ph; }

    const string CODE = "01{}[]();<>=+/&|!$#love";
    static int W, H, hr;
    static double cx, cy, sy;
    static char[,] ch;
    static int[,] co;
    static bool[,] ins;
    static Random rnd = new Random();

    // ---------- helpers ----------
    static int RGB(int r, int g, int b)
    {
        if (r < 0) r = 0; if (r > 255) r = 255;
        if (g < 0) g = 0; if (g > 255) g = 255;
        if (b < 0) b = 0; if (b > 255) b = 255;
        return (r << 16) | (g << 8) | b;
    }
    static int Lerp(int a, int b, double t)
    {
        if (t < 0) t = 0; if (t > 1) t = 1;
        int ar = (a >> 16) & 255, ag = (a >> 8) & 255, ab = a & 255;
        int br = (b >> 16) & 255, bg = (b >> 8) & 255, bb = b & 255;
        return RGB((int)(ar + (br - ar) * t), (int)(ag + (bg - ag) * t), (int)(ab + (bb - ab) * t));
    }
    static double Clamp01(double v) { return v < 0 ? 0 : (v > 1 ? 1 : v); }
    static int Hash(int a, int b, int c)
    {
        unchecked { int h = a * 73856093 ^ b * 19349663 ^ c * 83492791; return h & 0x7fffffff; }
    }
    static char RandCode() { return CODE[rnd.Next(CODE.Length)]; }
    static void Put(int r, int c, char x, int color)
    {
        if (r >= 0 && r < H && c >= 0 && c < W) { ch[r, c] = x; co[r, c] = color; }
    }
    static void PutCentered(int r, string s, int color)
    {
        int c0 = (W - s.Length) / 2;
        for (int i = 0; i < s.Length; i++) Put(r, c0 + i, s[i], color);
    }
    static bool Inside(int r, int c, double s)
    {
        double x = (c - cx) / (2 * sy * s), y = (cy - r) / (sy * s);
        double a = x * x + y * y - 1;
        return a * a * a - x * x * y * y * y <= 0;
    }
    static double G(double x) { return Math.Exp(-Math.Pow(x * 13, 2)); }

    static int HeartColor(int r, int c, bool edge, double pulse)
    {
        double dx = (c - cx) / (2 * sy), dy = (cy - r) / sy;
        double d = Math.Sqrt(dx * dx + dy * dy);
        int col = Lerp(RGB(190, 10, 60), RGB(255, 80, 140), d / 1.2);
        if (edge) col = RGB(255, 170, 205);
        return Lerp(col, RGB(255, 255, 255), 0.28 * pulse);
    }

    static void TryVT()
    {
        try
        {
            IntPtr h = GetStdHandle(-11);
            uint m;
            if (GetConsoleMode(h, out m)) SetConsoleMode(h, m | 0x0004 | 0x0001);
        }
        catch (Exception) { }
    }

    // ---------- main ----------
    public static void Run()
    {
        try { Console.OutputEncoding = new UTF8Encoding(false); } catch (Exception) { }
        TryVT();
        int ww = 100, wh = 30;
        try { ww = Console.WindowWidth; wh = Console.WindowHeight; } catch (Exception) { }
        W = Math.Max(44, ww - 1);
        H = Math.Max(22, wh - 1);
        hr = H - 6;
        sy = Math.Min(hr / 2.5, (W - 2) / 5.0);
        cx = W / 2.0;
        cy = 1 + 1.3 * sy;
        ch = new char[H, W]; co = new int[H, W]; ins = new bool[H, W];

        // heart target cells
        bool[,] ins0 = new bool[H, W];
        for (int r = 0; r < H; r++) for (int c = 0; c < W; c++) ins0[r, c] = r < hr + 3 && Inside(r, c, 1.0);
        List<Cell> cells = new List<Cell>();
        double tForm = 0;
        for (int r = 0; r < H; r++)
            for (int c = 0; c < W; c++)
            {
                if (!ins0[r, c]) continue;
                Cell k = new Cell();
                k.r = r; k.c = c;
                k.delay = rnd.NextDouble() * 1.7 + (Math.Abs(c - cx) / W) * 0.5;
                k.dur = 0.55 + r * 0.03;
                k.edge = (r == 0 || !ins0[r - 1, c]) || (r + 1 >= H || !ins0[r + 1, c]) ||
                         (c == 0 || !ins0[r, c - 1]) || (c + 1 >= W || !ins0[r, c + 1]);
                cells.Add(k);
                if (k.delay + k.dur > tForm) tForm = k.delay + k.dur;
            }
        tForm += 0.6;

        // stars
        int ns = 45;
        int[] sr = new int[ns], sc2 = new int[ns]; double[] sp = new double[ns];
        for (int i = 0; i < ns; i++) { sr[i] = rnd.Next(H); sc2[i] = rnd.Next(W); sp[i] = rnd.NextDouble() * 6.28; }

        List<Drop> drops = new List<Drop>();
        List<Fl> fls = new List<Fl>();
        string[] phrases = {
            "Ты — моё любимое чудо", "С тобой каждый день как праздник", "Ты делаешь мой мир ярче",
            "Моё сердце бьётся для тебя", "Ты — моя нежность и мой свет", "Я так счастлив, что ты есть" };
        string code = "> love.send(to: \"Яна\");";
        string msg = "♥ Люблю тебя, Яна ♥";
        string hint = "нажми любую клавишу — выход";
        double tText = tForm + 0.4;
        double tCode = tText + code.Length / 22.0 + 0.4;
        double tPh = tCode + msg.Length / 10.0 + 0.8;

        StringBuilder sb = new StringBuilder(W * H * 6);
        Stopwatch sw = Stopwatch.StartNew();
        double last = 0; int tick = 0;

        Console.Write("\x1b[?1049h\x1b[2J\x1b[?25l");
        try
        {
            while (true)
            {
                double t = sw.Elapsed.TotalSeconds, dt = t - last; last = t; tick++;
                for (int r = 0; r < H; r++) for (int c = 0; c < W; c++) { ch[r, c] = ' '; co[r, c] = 0; }

                // stars
                for (int i = 0; i < ns; i++)
                {
                    double tw = 0.5 + 0.5 * Math.Sin(t * 2 + sp[i]);
                    Put(sr[i], sc2[i], tw > 0.6 ? '*' : '.', Lerp(RGB(25, 8, 30), RGB(200, 150, 190), tw));
                }

                // code rain
                if (t < tForm - 0.4 && rnd.NextDouble() < 0.6)
                {
                    Drop d = new Drop(); d.c = rnd.Next(W); d.y = 0; d.speed = 14 + rnd.NextDouble() * 14; d.len = 4 + rnd.Next(6);
                    drops.Add(d);
                }
                for (int i = drops.Count - 1; i >= 0; i--)
                {
                    Drop d = drops[i]; d.y += d.speed * dt;
                    if (d.y - d.len > H) { drops.RemoveAt(i); continue; }
                    for (int k = 0; k < d.len; k++)
                    {
                        double f = 1.0 - (double)k / d.len;
                        Put((int)d.y - k, d.c, RandCode(), k == 0 ? RGB(210, 255, 220) : RGB(0, (int)(190 * f), (int)(80 * f)));
                    }
                }

                // floating hearts
                if (t > tForm && fls.Count < 50 && rnd.NextDouble() < dt * 5)
                {
                    Fl f = new Fl(); f.x = rnd.NextDouble() * W; f.y = hr + 2; f.vy = 3 + rnd.NextDouble() * 4; f.ph = rnd.NextDouble() * 6.28;
                    fls.Add(f);
                }
                for (int i = fls.Count - 1; i >= 0; i--)
                {
                    Fl f = fls[i]; f.y -= f.vy * dt;
                    if (f.y < 0) { fls.RemoveAt(i); continue; }
                    double a = Clamp01(f.y / (hr * 0.8));
                    Put((int)f.y, (int)(f.x + Math.Sin(t * 2 + f.ph) * 2), '♥', Lerp(RGB(70, 10, 45), RGB(255, 110, 165), a));
                }

                if (t < tForm)
                {
                    // heart assembles from falling code
                    foreach (Cell k in cells)
                    {
                        double p = (t - k.delay) / k.dur;
                        if (p <= 0) continue;
                        if (p < 1)
                        {
                            int rr = (int)(k.r * p * p);
                            Put(rr, k.c, RandCode(), RGB(215, 255, 225));
                            Put(rr - 1, k.c, RandCode(), RGB(0, 190, 90));
                            Put(rr - 2, k.c, RandCode(), RGB(0, 110, 55));
                        }
                        else
                        {
                            double age = t - (k.delay + k.dur);
                            int col = Lerp(RGB(255, 255, 255), HeartColor(k.r, k.c, k.edge, 0), age / 0.5);
                            Put(k.r, k.c, CODE[Hash(k.r, k.c, tick / 6) % CODE.Length], col);
                        }
                    }
                }
                else
                {
                    // beating heart
                    double amp = Clamp01((t - tForm) / 1.2);
                    double ph = (t % 1.25) / 1.25;
                    double beat = 1 + 0.07 * amp * (G(ph - 0.08) + 0.65 * G(ph - 0.27));
                    double pulse = Clamp01((beat - 1) / 0.07);
                    int lim = Math.Min(H, hr + 4);
                    for (int r = 0; r < lim; r++) for (int c = 0; c < W; c++) ins[r, c] = Inside(r, c, beat);
                    for (int r = 0; r < lim; r++)
                        for (int c = 0; c < W; c++)
                        {
                            if (!ins[r, c]) continue;
                            bool edge = (r == 0 || !ins[r - 1, c]) || (r + 1 >= lim || !ins[r + 1, c]) ||
                                        (c == 0 || !ins[r, c - 1]) || (c + 1 >= W || !ins[r, c + 1]);
                            int col = HeartColor(r, c, edge, pulse);
                            if (Hash(r, c, tick / 2) % 150 == 0) col = RGB(255, 255, 255);
                            int idx = Hash(r, c, tick / (4 + ((r + c) % 5))) % CODE.Length;
                            Put(r, c, CODE[idx], col);
                        }
                }

                // text
                if (t > tForm + 0.3) PutCentered(0, hint, RGB(95, 40, 70));
                if (t > tText)
                {
                    int n = (int)((t - tText) * 22); if (n > code.Length) n = code.Length;
                    int c0 = (W - code.Length) / 2;
                    for (int i = 0; i < n; i++) Put(H - 4, c0 + i, code[i], RGB(90, 255, 150));
                    if (t < tCode && ((int)(t * 3) % 2 == 0)) Put(H - 4, c0 + n, '_', RGB(90, 255, 150));
                }
                if (t > tCode)
                {
                    int m = (int)((t - tCode) * 10);
                    int c0 = (W - msg.Length) / 2;
                    for (int i = 0; i < msg.Length && i < m; i++)
                    {
                        double age = (t - tCode) - i / 10.0;
                        double s = 0.5 + 0.5 * Math.Sin(t * 3 - i * 0.5);
                        int col = Lerp(RGB(255, 90, 150), RGB(255, 205, 228), s);
                        col = Lerp(RGB(255, 255, 255), col, age / 0.4);
                        Put(H - 3, c0 + i, msg[i], col);
                    }
                }
                if (t > tPh)
                {
                    double u = (t - tPh) / 3.5;
                    int idx = (int)u % phrases.Length;
                    double a = Clamp01(Math.Sin(Math.PI * (u - Math.Floor(u))) * 2.5);
                    PutCentered(H - 1, phrases[idx], Lerp(RGB(30, 8, 22), RGB(255, 190, 215), a));
                }

                // emit
                sb.Length = 0;
                for (int r = 0; r < H; r++)
                {
                    sb.Append("\x1b[").Append(r + 1).Append(";1H");
                    int cur = -1;
                    for (int c = 0; c < W; c++)
                    {
                        char x = ch[r, c];
                        if (x == ' ') { sb.Append(' '); continue; }
                        int cc = co[r, c];
                        if (cc != cur)
                        {
                            sb.Append("\x1b[38;2;").Append((cc >> 16) & 255).Append(';').Append((cc >> 8) & 255).Append(';').Append(cc & 255).Append('m');
                            cur = cc;
                        }
                        sb.Append(x);
                    }
                }
                Console.Write(sb.ToString());

                try { if (Console.KeyAvailable) { Console.ReadKey(true); break; } } catch (Exception) { }
                double spent = sw.Elapsed.TotalSeconds - t;
                int sleep = (int)(33 - spent * 1000);
                if (sleep > 1) Thread.Sleep(sleep);
            }
        }
        finally
        {
            Console.Write("\x1b[0m\x1b[?25h\x1b[?1049l");
            Console.WriteLine("Яна, я тебя люблю ♥");
        }
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
[YanaHeart]::Run()
