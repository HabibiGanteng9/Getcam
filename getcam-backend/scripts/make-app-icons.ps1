# Menimpa ikon aplikasi (web & Android) dengan logo GetCam.
#
# Sumber: ../getcam-frontend/getcam/assets/images/logo_mark.png
# Ikon dibuat di atas latar putih penuh agar aman untuk launcher Android
# (tanpa alpha) dan untuk favicon.
#
# Pemakaian:
#   powershell -ExecutionPolicy Bypass -File scripts/make-app-icons.ps1

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\getcam-frontend\getcam'))
$src = Join-Path $root 'assets\images\logo_mark.png'

if (-not (Test-Path $src)) {
    throw "logo_mark.png tidak ditemukan di $src. Jalankan make-logo-assets.ps1 dulu."
}

$source = [System.Drawing.Image]::FromFile($src)

function Save-Icon([string]$path, [int]$size, [double]$paddingRatio, [bool]$whiteBackground) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    if ($whiteBackground) {
        $g.Clear([System.Drawing.Color]::White)
    } else {
        $g.Clear([System.Drawing.Color]::Transparent)
    }

    $pad = [int]($size * $paddingRatio)
    $box = $size - ($pad * 2)
    $scale = [Math]::Min($box / $source.Width, $box / $source.Height)
    $w = [int]($source.Width * $scale)
    $h = [int]($source.Height * $scale)
    $g.DrawImage($source, [int](($size - $w) / 2), [int](($size - $h) / 2), $w, $h)

    $g.Dispose()
    $dir = Split-Path $path -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "OK $path"
}

# Web: ikon PWA & favicon
Save-Icon (Join-Path $root 'web\icons\Icon-192.png') 192 0.10 $true
Save-Icon (Join-Path $root 'web\icons\Icon-512.png') 512 0.10 $true
Save-Icon (Join-Path $root 'web\icons\Icon-maskable-192.png') 192 0.20 $true
Save-Icon (Join-Path $root 'web\icons\Icon-maskable-512.png') 512 0.20 $true
Save-Icon (Join-Path $root 'web\favicon.png') 64 0.06 $true

# Android launcher
$densities = @{
    'mipmap-mdpi'    = 48
    'mipmap-hdpi'    = 72
    'mipmap-xhdpi'   = 96
    'mipmap-xxhdpi'  = 144
    'mipmap-xxxhdpi' = 192
}
foreach ($d in $densities.Keys) {
    Save-Icon (Join-Path $root "android\app\src\main\res\$d\ic_launcher.png") $densities[$d] 0.12 $true
}

$source.Dispose()
Write-Host 'Selesai.'
