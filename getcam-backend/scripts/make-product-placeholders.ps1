# Membuat kartu placeholder untuk setiap produk yang belum punya foto,
# menyimpannya ke public/uploads/products, lalu mencatat path-nya ke
# products.foto_product.
#
# Gambar dibuat lokal dengan System.Drawing (Windows) memakai palet warna
# yang sama dengan lib/config/theme.dart di aplikasi Flutter.
#
# Pemakaian:
#   powershell -ExecutionPolicy Bypass -File scripts/make-product-placeholders.ps1
#
# Aman diulang: file ditimpa dengan nama yang sama, jadi foto asli nanti
# tinggal diletakkan di public/uploads/products/<id>.png.

param(
    [string]$OutDir = (Join-Path (Split-Path $PSScriptRoot -Parent) 'public\uploads\products')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# ---------- Data produk (sumber: tabel products) ----------
$products = @(
    @{ id = 93;  nama = 'Sony FX3';                    cat = 'Kamera' },
    @{ id = 94;  nama = 'Sony FX30';                   cat = 'Kamera' },
    @{ id = 95;  nama = 'Sony A7 IV';                  cat = 'Kamera' },
    @{ id = 96;  nama = 'Sony A7 III';                 cat = 'Kamera' },
    @{ id = 97;  nama = 'Canon EOS R6';                cat = 'Kamera' },
    @{ id = 98;  nama = 'Canon EOS R5';                cat = 'Kamera' },
    @{ id = 99;  nama = 'Blackmagic Pocket Cinema 4K'; cat = 'Kamera' },
    @{ id = 100; nama = 'Blackmagic Pocket Cinema 6K'; cat = 'Kamera' },
    @{ id = 101; nama = 'Sony FE 24-70mm f/2.8 GM';    cat = 'Lensa' },
    @{ id = 102; nama = 'Sony FE 70-200mm f/2.8 GM';   cat = 'Lensa' },
    @{ id = 103; nama = 'Sony FE 16-35mm f/2.8 GM';    cat = 'Lensa' },
    @{ id = 104; nama = 'Sony FE 85mm f/1.8';          cat = 'Lensa' },
    @{ id = 105; nama = 'Canon RF 50mm f/1.8';         cat = 'Lensa' },
    @{ id = 106; nama = 'Sigma 18-35mm f/1.8';         cat = 'Lensa' },
    @{ id = 107; nama = 'Sigma 24-70mm f/2.8';         cat = 'Lensa' },
    @{ id = 108; nama = 'Tamron 28-75mm f/2.8';        cat = 'Lensa' },
    @{ id = 109; nama = 'DJI RS 3 Pro';                cat = 'Stabilizer' },
    @{ id = 110; nama = 'DJI RS 4';                    cat = 'Stabilizer' },
    @{ id = 111; nama = 'DJI RS 4 Pro';                cat = 'Stabilizer' },
    @{ id = 112; nama = 'DJI Ronin-SC';                cat = 'Stabilizer' },
    @{ id = 113; nama = 'Godox SL60W';                 cat = 'Lighting' },
    @{ id = 114; nama = 'Godox SL150III';              cat = 'Lighting' },
    @{ id = 115; nama = 'Aputure Amaran 100d';         cat = 'Lighting' },
    @{ id = 116; nama = 'Aputure Amaran 200d';         cat = 'Lighting' },
    @{ id = 117; nama = 'Godox AD200Pro';              cat = 'Lighting' },
    @{ id = 118; nama = 'Godox V1 Flash';              cat = 'Lighting' },
    @{ id = 119; nama = 'DJI Mic 2';                   cat = 'Audio' },
    @{ id = 120; nama = 'Rode Wireless GO II';         cat = 'Audio' },
    @{ id = 121; nama = 'Rode Wireless PRO';           cat = 'Audio' },
    @{ id = 122; nama = 'Rode VideoMic Pro+';          cat = 'Audio' },
    @{ id = 123; nama = 'Zoom H5 Recorder';            cat = 'Audio' },
    @{ id = 124; nama = 'DJI Mini 3 Pro';              cat = 'Drone' },
    @{ id = 125; nama = 'DJI Mini 4 Pro';              cat = 'Drone' },
    @{ id = 126; nama = 'DJI Air 3';                   cat = 'Drone' },
    @{ id = 127; nama = 'DJI Mavic 3 Pro';             cat = 'Drone' },
    @{ id = 128; nama = 'Green Screen 3x4 Meter';      cat = 'Background & Studio' },
    @{ id = 129; nama = 'White Backdrop 3x6 Meter';    cat = 'Background & Studio' },
    @{ id = 130; nama = 'Black Backdrop 3x6 Meter';    cat = 'Background & Studio' },
    @{ id = 131; nama = 'Backdrop Stand Kit';          cat = 'Background & Studio' },
    @{ id = 132; nama = 'SmallRig Camera Cage';        cat = 'Grip & Rigging' },
    @{ id = 133; nama = 'Magic Arm';                   cat = 'Grip & Rigging' },
    @{ id = 134; nama = 'Manfrotto Video Tripod';      cat = 'Grip & Rigging' },
    @{ id = 135; nama = 'Atomos Ninja V';              cat = 'Monitor & Recorder' },
    @{ id = 136; nama = 'Feelworld LUT7';              cat = 'Monitor & Recorder' },
    @{ id = 137; nama = 'SD Card 128GB';               cat = 'Penyimpanan' },
    @{ id = 138; nama = 'SSD Portable 1TB';            cat = 'Penyimpanan' },
    @{ id = 139; nama = 'Canon EOS R7 Updated';        cat = 'Kamera' }
)

# ---------- Warna dari theme.dart ----------
$palette = @{
    'Kamera'               = @{ fg = '#3B82F6'; soft = '#EFF6FF' }
    'Lensa'                = @{ fg = '#0E7490'; soft = '#ECFEFF' }
    'Stabilizer'           = @{ fg = '#7C3AED'; soft = '#F5F3FF' }
    'Lighting'             = @{ fg = '#B45309'; soft = '#FFFBEB' }
    'Audio'                = @{ fg = '#16A34A'; soft = '#F0FDF4' }
    'Drone'                = @{ fg = '#2563EB'; soft = '#EFF6FF' }
    'Background & Studio'  = @{ fg = '#475569'; soft = '#F8FAFC' }
    'Grip & Rigging'       = @{ fg = '#DC2626'; soft = '#FEF2F2' }
    'Monitor & Recorder'   = @{ fg = '#0F766E'; soft = '#F0FDFA' }
    'Penyimpanan'          = @{ fg = '#9333EA'; soft = '#FAF5FF' }
}

function ConvertTo-Color([string]$hex) {
    [System.Drawing.ColorTranslator]::FromHtml($hex)
}

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function New-GlyphPath([string]$cat) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    switch ($cat) {
        'Kamera' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 20, 55, 160, 90))
            $p.AddEllipse(70, 75, 60, 50)
            $p.AddRectangle((New-Object System.Drawing.RectangleF 35, 35, 55, 20))
            return $p
        }
        'Lensa' {
            $p.AddEllipse(25, 30, 150, 140)
            $p.AddEllipse(55, 60, 90, 80)
            $p.AddEllipse(85, 85, 30, 30)
            return $p
        }
        'Stabilizer' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 95, 20, 14, 70))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 40, 85, 124, 16))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 50, 100, 14, 70))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 140, 100, 14, 70))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 70, 20, 64, 30))
            return $p
        }
        'Lighting' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 30, 25, 140, 110))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 90, 135, 20, 40))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 55, 170, 90, 12))
            return $p
        }
        'Audio' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 78, 15, 44, 90))
            $p.AddArc(48, 80, 104, 80, 0, 180)
            $p.AddRectangle((New-Object System.Drawing.RectangleF 94, 160, 12, 30))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 62, 188, 76, 10))
            return $p
        }
        'Drone' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 85, 85, 30, 30))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 25, 45, 60, 10))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 115, 45, 60, 10))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 25, 145, 60, 10))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 115, 145, 60, 10))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 75, 75, 10, 50))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 115, 75, 10, 50))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 85, 65, 30, 10))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 85, 125, 30, 10))
            return $p
        }
        'Background & Studio' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 20, 25, 160, 130))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 20, 155, 14, 25))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 166, 155, 14, 25))
            return $p
        }
        'Grip & Rigging' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 60, 25, 80, 80))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 90, 105, 20, 60))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 45, 165, 110, 12))
            return $p
        }
        'Monitor & Recorder' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 20, 35, 160, 100))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 90, 135, 20, 30))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 55, 165, 90, 12))
            return $p
        }
        'Penyimpanan' {
            $p.AddRectangle((New-Object System.Drawing.RectangleF 55, 30, 90, 150))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 70, 45, 60, 40))
            $p.AddRectangle((New-Object System.Drawing.RectangleF 75, 110, 50, 55))
            return $p
        }
        default {
            $p.AddEllipse(50, 50, 100, 100)
            return $p
        }
    }
}

$W = 800
$H = 600

if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

$made = 0
foreach ($item in $products) {
    $colors = $palette[$item.cat]
    if (-not $colors) { $colors = @{ fg = '#3B82F6'; soft = '#EFF6FF' } }

    $fg = ConvertTo-Color $colors.fg
    $soft = ConvertTo-Color $colors.soft

    $bmp = New-Object System.Drawing.Bitmap($W, $H)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit

    # Latar bergradasi halus: soft -> putih
    $rect = New-Object System.Drawing.Rectangle(0, 0, $W, $H)
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $soft, [System.Drawing.Color]::White, 90)
    $g.FillRectangle($brush, $rect)
    $brush.Dispose()

    # Lingkaran dekoratif
    $halo = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(28, $fg))
    $g.FillEllipse($halo, 250, 90, 300, 300)
    $halo.Dispose()

    # Glyph kategori
    $glyph = New-GlyphPath $item.cat
    $glyphBrush = New-Object System.Drawing.SolidBrush($fg)
    $g.TranslateTransform(300, 110)
    $g.ScaleTransform(1, 1)
    $g.FillPath($glyphBrush, $glyph)
    $g.ResetTransform()
    $glyphBrush.Dispose()
    $glyph.Dispose()

    # Label kategori
    $catFont = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
    $catBrush = New-Object System.Drawing.SolidBrush($fg)
    $catSize = $g.MeasureString($item.cat.ToUpper(), $catFont)
    $g.DrawString($item.cat.ToUpper(), $catFont, $catBrush, (($W - $catSize.Width) / 2), 428)
    $catFont.Dispose()
    $catBrush.Dispose()

    # Nama produk
    $nameFont = New-Object System.Drawing.Font('Segoe UI', 30, [System.Drawing.FontStyle]::Bold)
    $nameBrush = New-Object System.Drawing.SolidBrush((ConvertTo-Color '#0F172A'))
    $maxWidth = 680
    $name = $item.nama
    while ($g.MeasureString($name, $nameFont).Width -gt $maxWidth -and $nameFont.Size -gt 16) {
        $nameFont.Dispose()
        $nameFont = New-Object System.Drawing.Font('Segoe UI', ($nameFont.Size - 2), [System.Drawing.FontStyle]::Bold)
    }
    $nameSize = $g.MeasureString($name, $nameFont)
    $g.DrawString($name, $nameFont, $nameBrush, (($W - $nameSize.Width) / 2), 462)
    $nameFont.Dispose()
    $nameBrush.Dispose()

    # Garis aksen
    $linePen = New-Object System.Drawing.Pen($fg, 4)
    $g.DrawLine($linePen, ($W / 2 - 40), 530, ($W / 2 + 40), 530)
    $linePen.Dispose()

    $path = Join-Path $OutDir "$($item.id).png"
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()

    $made++
}

Write-Host "Selesai membuat $made placeholder di $OutDir"

Write-Host 'Memperbarui kolom products.foto_product...'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    npx tsx scripts/set-product-image-paths.ts
} finally {
    Pop-Location
}
