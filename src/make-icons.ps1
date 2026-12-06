# make-icons.ps1 - v2 icon builder.
# Takes each app's real icon, adds a high-contrast "LOCAL" badge, writes a
# multi-resolution .ico (16-256 px, PNG-compressed) so it stays sharp everywhere.
param([string]$Root = 'C:\Tools\OpenCodeLaunch')

Add-Type -AssemblyName System.Drawing

$srcDir  = Join-Path $Root 'src\app-icons'
$outDir  = Join-Path $Root 'icons'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$defs = @(
    @{ Name='ClaudeCode-LOCAL';        Base='claude-code.png';    Accent='#D97757'; Letter='L' },
    @{ Name='ClaudeCodeDesktop-LOCAL'; Base='claude-code.png';    Accent='#F59E0B'; Letter='L' },
    @{ Name='ClaudeDesktop-LOCAL';     Base='claude-desktop.png'; Accent='#7C3AED'; Letter='L' },
    @{ Name='Codex-LOCAL';         Base='codex.png';          Accent='#10B981'; Letter='L' },
    @{ Name='ChatGPT-LOCAL';       Base='chatgpt.png';        Accent='#0EA5E9'; Letter='L' }
)

$sizes = 16, 20, 24, 32, 40, 48, 64, 128, 256

function New-Canvas([System.Drawing.Image]$base, [int]$s, [string]$hex, [string]$letter) {
    $bmp = [System.Drawing.Bitmap]::new($s, $s, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g   = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode     = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode   = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear([System.Drawing.Color]::Transparent)

    # --- base app icon, inset a touch so the badge has room ---
    $pad = 0
    $inner = $s
    $g.DrawImage($base, [System.Drawing.Rectangle]::new($pad, $pad, $inner, $inner))

    $accent = [System.Drawing.ColorTranslator]::FromHtml($hex)

    # --- border ring so it reads as a different tile at any size ---
    $bw = [Math]::Max(1.0, $s * 0.035)
    $ringRect = [System.Drawing.RectangleF]::new($bw / 2, $bw / 2, $s - $bw, $s - $bw)
    $ringPen  = [System.Drawing.Pen]::new($accent, [float]$bw)
    $rad = [Math]::Max(2.0, $s * 0.20)
    $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
    $path.AddArc($ringRect.X, $ringRect.Y, $rad, $rad, 180, 90)
    $path.AddArc($ringRect.Right - $rad, $ringRect.Y, $rad, $rad, 270, 90)
    $path.AddArc($ringRect.Right - $rad, $ringRect.Bottom - $rad, $rad, $rad, 0, 90)
    $path.AddArc($ringRect.X, $ringRect.Bottom - $rad, $rad, $rad, 90, 90)
    $path.CloseFigure()
    $g.DrawPath($ringPen, $path)

    # --- corner badge ---
    $d = $s * 0.38
    $bx = $s - $d - ($s * 0.01)
    $by = $s - $d - ($s * 0.01)
    $badge = [System.Drawing.RectangleF]::new($bx, $by, $d, $d)
    $shadow = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(90, 0, 0, 0))
    $g.FillEllipse($shadow, $bx + ($s * 0.02), $by + ($s * 0.02), $d, $d)
    $fill = [System.Drawing.SolidBrush]::new($accent)
    $g.FillEllipse($fill, $badge)
    $edge = [System.Drawing.Pen]::new([System.Drawing.Color]::White, [float][Math]::Max(1.0, $s * 0.028))
    $g.DrawEllipse($edge, $badge)

    # --- "L" glyph (only where it can actually be read) ---
    if ($s -ge 28) {
        $fs = [float]($d * 0.72)
        $font = [System.Drawing.Font]::new('Segoe UI', $fs, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
        $sf = [System.Drawing.StringFormat]::new()
        $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
        $tf = [System.Drawing.RectangleF]::new($bx, $by + ($d * 0.02), $d, $d)
        $g.DrawString('L', $font, [System.Drawing.Brushes]::White, $tf, $sf)
        $font.Dispose(); $sf.Dispose()
    }

    $path.Dispose(); $ringPen.Dispose(); $fill.Dispose(); $shadow.Dispose(); $edge.Dispose(); $g.Dispose()
    return $bmp
}

function Write-Ico([string]$Path, [System.Drawing.Bitmap[]]$Bitmaps) {
    $pngs = @()
    foreach ($b in $Bitmaps) {
        $ms = [System.IO.MemoryStream]::new()
        $b.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $pngs += ,($ms.ToArray())
        $ms.Dispose()
    }
    $fs = [System.IO.File]::Create($Path)
    $bw = [System.IO.BinaryWriter]::new($fs)
    $bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$Bitmaps.Count)
    $offset = 6 + (16 * $Bitmaps.Count)
    for ($i = 0; $i -lt $Bitmaps.Count; $i++) {
        $sz = $Bitmaps[$i].Width
        $bw.Write([Byte]$(if ($sz -ge 256) { 0 } else { $sz }))
        $bw.Write([Byte]$(if ($sz -ge 256) { 0 } else { $sz }))
        $bw.Write([Byte]0); $bw.Write([Byte]0)
        $bw.Write([UInt16]1); $bw.Write([UInt16]32)
        $bw.Write([UInt32]$pngs[$i].Length)
        $bw.Write([UInt32]$offset)
        $offset += $pngs[$i].Length
    }
    foreach ($p in $pngs) { $bw.Write($p) }
    $bw.Flush(); $bw.Close(); $fs.Close()
}

foreach ($d in $defs) {
    $basePath = Join-Path $srcDir $d.Base
    $base = [System.Drawing.Image]::FromFile($basePath)
    $imgs = @()
    foreach ($s in $sizes) { $imgs += New-Canvas $base $s $d.Accent $d.Letter }
    $out = Join-Path $outDir ($d.Name + '.ico')
    Write-Ico $out $imgs
    # preview at 256 and 48
    $imgs[-1].Save((Join-Path $outDir ($d.Name + '-256.png')), [System.Drawing.Imaging.ImageFormat]::Png)
    $imgs[5].Save((Join-Path $outDir ($d.Name + '-48.png')), [System.Drawing.Imaging.ImageFormat]::Png)
    foreach ($i in $imgs) { $i.Dispose() }
    $base.Dispose()
    Write-Output ("wrote {0}  ({1:N1} KB)" -f $out, ((Get-Item $out).Length / 1KB))
}
