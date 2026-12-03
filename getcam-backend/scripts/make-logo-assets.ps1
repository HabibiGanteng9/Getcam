# Membuat aset logo GetCam (ikon + wordmark) sebagai PNG transparan.
#
# Logo digambar ulang secara vektor-lewat-GDI+ agar tajam di semua ukuran dan
# warnanya bisa disesuaikan untuk latar terang maupun gelap.
#
# Pemakaian:
#   powershell -ExecutionPolicy Bypass -File scripts/make-logo-assets.ps1
#
# Output:
#   ../getcam-frontend/getcam/assets/images/logo_full.png   (ikon + wordmark)
#   ../getcam-frontend/getcam/assets/images/logo_mark.png   (ikon saja)
#   ../getcam-frontend/getcam/assets/images/logo_full_dark.png (untuk latar gelap)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$outDir = Join-Path $PSScriptRoot '..\..\getcam-frontend\getcam\assets\images'
$outDir = [System.IO.Path]::GetFullPath($outDir)
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$accent = [System.Drawing.ColorTranslator]::FromHtml('#3B82F6')
$ink    = [System.Drawing.ColorTranslator]::FromHtml('#101B2D')
$white  = [System.Drawing.Color]::White

function New-AperturePath([float]$cx, [float]$cy, [float]$r, [float]$inner, [float]$bladeTwist) {
    # Aperture 6 bilah: tiap bilah adalah segitiga melengkung dari tepi luar
    # menuju dalam, diputar bertahap agar menyerupai diafragma kamera.
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $blades = 6
    for ($i = 0; $i -lt $blades; $i++) {
        $a0 = (360 / $blades) * $i
        $a1 = $a0 + (360 / $blades) * 0.62
        $p0 = [System.Drawing.PointF]::new(
            $cx + $r * [Math]::Cos($a0 * [Math]::PI / 180),
            $cy + $r * [Math]::Sin($a0 * [Math]::PI / 180))
        $p1 = [System.Drawing.PointF]::new(
            $cx + $r * [Math]::Cos($a1 * [Math]::PI / 180),
            $cy + $r * [Math]::Sin($a1 * [Math]::PI / 180))
        $mid = ($a1 + $bladeTwist)
        $p2 = [System.Drawing.PointF]::new(
            $cx + $inner * [Math]::Cos($mid * [Math]::PI / 180),
            $cy + $inner * [Math]::Sin($mid * [Math]::PI / 180))
        $path.AddPolygon([System.Drawing.PointF[]]@($p0, $p1, $p2))
    }
    return $path
}

function New-RoundRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function New-LogoMark([int]$size, [System.Drawing.Color]$frameColor) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)

    $s = $size / 100.0

    # Body kamera: persegi membulat
    $bodyPen = New-Object System.Drawing.Pen($frameColor, (7 * $s))
    $bodyPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $body = New-RoundRect (10 * $s) (28 * $s) (80 * $s) (46 * $s) (11 * $s)
    $g.DrawPath($bodyPen, $body)

    # Tombol flash datar di kiri atas (bukan punuk seperti pegangan koper)
    $flash = New-RoundRect (24 * $s) (21 * $s) (16 * $s) (8 * $s) (4 * $s)
    $g.FillPath((New-Object System.Drawing.SolidBrush($frameColor)), $flash)
    $flash.Dispose()

    # Lampu kecil di kanan atas
    $g.FillEllipse((New-Object System.Drawing.SolidBrush($frameColor)), (72 * $s), (38 * $s), (7 * $s), (7 * $s))

    # Cincin lensa
    $g.DrawEllipse($bodyPen, (33 * $s), (37 * $s), (34 * $s), (34 * $s))

    # Aperture biru di tengah lensa
    $ap = New-AperturePath (50 * $s) (54 * $s) (13 * $s) (3 * $s) 30
    $g.FillPath((New-Object System.Drawing.SolidBrush($accent)), $ap)
    $ap.Dispose()

    $body.Dispose()
    $bodyPen.Dispose()
    $g.Dispose()
    return $bmp
}

function New-Wordmark([int]$height, [System.Drawing.Color]$getColor, [System.Drawing.Color]$camColor) {
    $font = New-Object System.Drawing.Font('Segoe UI', (46 * ($height / 100.0)), [System.Drawing.FontStyle]::Bold)
    $fmt = [System.Drawing.StringFormat]::GenericTypographic
    $fmt.FormatFlags = $fmt.FormatFlags -bor [System.Drawing.StringFormatFlags]::MeasureTrailingSpaces

    $tmp = New-Object System.Drawing.Bitmap(1, 1)
    $tg = [System.Drawing.Graphics]::FromImage($tmp)
    $tg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    # GenericTypographic membuang padding bawaan MeasureString sehingga
    # "Get" dan "Cam" bisa ditempel rapat tanpa celah.
    $wGet = $tg.MeasureString('Get', $font, [System.Drawing.PointF]::Empty, $fmt).Width
    $wCam = $tg.MeasureString('Cam', $font, [System.Drawing.PointF]::Empty, $fmt).Width
    $hLine = $tg.MeasureString('GetCam', $font, [System.Drawing.PointF]::Empty, $fmt).Height
    $tg.Dispose(); $tmp.Dispose()

    # Kerning rapat: wordmark logo tidak memakai jarak antar-kata.
    $tracking = -2.0
    $w = [int][Math]::Ceiling($wGet + $wCam + $tracking) + 4
    $bmp = New-Object System.Drawing.Bitmap($w, $height)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear([System.Drawing.Color]::Transparent)

    $y = ($height - $hLine) / 2
    $g.DrawString('Get', $font, (New-Object System.Drawing.SolidBrush($getColor)), 0, $y, $fmt)
    $g.DrawString('Cam', $font, (New-Object System.Drawing.SolidBrush($camColor)), ($wGet + $tracking), $y, $fmt)

    $g.Dispose()
    return $bmp
}

function Save-Full([string]$path, [System.Drawing.Color]$getColor, [System.Drawing.Color]$frameColor) {
    $mark = New-LogoMark 220 $frameColor
    $word = New-Wordmark 90 $getColor $accent

    $pad = 24
    $gap = 22
    $W = [Math]::Max($mark.Width, $word.Width) + ($pad * 2)
    $H = $mark.Height + $gap + $word.Height + ($pad * 2)

    $bmp = New-Object System.Drawing.Bitmap($W, $H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.DrawImage($mark, [int](($W - $mark.Width) / 2), $pad)
    $g.DrawImage($word, [int](($W - $word.Width) / 2), ($pad + $mark.Height + $gap))
    $g.Dispose()

    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose(); $mark.Dispose(); $word.Dispose()
}

# Versi latar terang: "Get" gelap, "Cam" biru, ikon gelap
Save-Full (Join-Path $outDir 'logo_full.png') $ink $ink
# Versi latar gelap: "Get" putih, "Cam" biru, ikon putih
Save-Full (Join-Path $outDir 'logo_full_dark.png') $white $white
# Ikon saja (untuk app icon / favicon)
(New-LogoMark 512 $ink).Save((Join-Path $outDir 'logo_mark.png'), [System.Drawing.Imaging.ImageFormat]::Png)

Write-Host "Aset logo ditulis ke $outDir"
Get-ChildItem $outDir | Select-Object Name, Length
