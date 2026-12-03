/**
 * Memasang gambar terpilih ke public/uploads/products/<id>.png.
 *
 * Sumber: scripts/out/cand/<id>-<n>.<ext> (hasil download-candidates.mjs).
 * Pilihan per produk dibaca dari scripts/out/selection.json, mis.
 *   { "93": "93-0.jpg", "97": "97-2.jpg" }
 * Produk yang tidak ada di selection.json dibiarkan memakai placeholder.
 *
 * Gambar dinormalisasi ke 4:3 (800x600) dengan latar putih agar seragam
 * dengan placeholder yang sudah ada.
 *
 * Pemakaian: node scripts/install-selected.mjs
 */
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { join } from 'node:path'

const selection = JSON.parse(readFileSync('scripts/out/selection.json', 'utf8'))
const outDir = join(process.cwd(), 'public', 'uploads', 'products')
mkdirSync(outDir, { recursive: true })

const W = 800
const H = 600

const psScript = `
Add-Type -AssemblyName System.Drawing
$src = $env:SRC
$dst = $env:DST
$img = [System.Drawing.Image]::FromFile($src)
try {
  $bmp = New-Object System.Drawing.Bitmap(${W}, ${H})
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.Clear([System.Drawing.Color]::White)

  # Skala agar seluruh gambar masuk (contain), lalu tengahkan
  $scale = [Math]::Min(${W} / $img.Width, ${H} / $img.Height)
  $nw = [int]($img.Width * $scale)
  $nh = [int]($img.Height * $scale)
  $x = [int](((${W} - $nw) / 2))
  $y = [int](((${H} - $nh) / 2))
  $g.DrawImage($img, $x, $y, $nw, $nh)
  $g.Dispose()
  $bmp.Save($dst, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
} finally {
  $img.Dispose()
}
`

let ok = 0
let fail = 0

for (const [id, file] of Object.entries(selection)) {
  const src = join(process.cwd(), 'scripts', 'out', 'cand', file)
  const dst = join(outDir, `${id}.png`)

  if (!existsSync(src)) {
    console.log(`LEWATI ${id}: file tidak ada (${file})`)
    fail++
    continue
  }

  try {
    execFileSync(
      'powershell',
      ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', psScript],
      { env: { ...process.env, SRC: src, DST: dst }, stdio: 'pipe' },
    )
    console.log(`OK ${id} <- ${file}`)
    ok++
  } catch (e) {
    console.log(`GAGAL ${id}: ${String(e.message).slice(0, 120)}`)
    fail++
  }
}

console.log(`\nSelesai. Terpasang ${ok}, gagal ${fail}`)
console.log('Jalankan: npx tsx scripts/set-product-image-paths.ts')
