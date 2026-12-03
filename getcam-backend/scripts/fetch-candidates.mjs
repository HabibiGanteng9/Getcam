/**
 * Mencari kandidat foto produk dari Wikimedia Commons.
 *
 * Hasil ditulis ke scripts/out/candidates.json untuk diperiksa manual
 * sebelum dipakai. Filter ketat: judul file wajib memuat token model,
 * gambar minimal 800px, dan harus image/*.
 *
 * Pemakaian: node scripts/fetch-candidates.mjs
 */
import { writeFileSync, mkdirSync } from 'node:fs'

const UA = 'GetCamKatalogBot/1.0 (tugas katalog kampus) node-fetch'
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

const spec = {
  93: { q: ['Sony FX3'], tok: ['fx3'] },
  94: { q: ['Sony FX30'], tok: ['fx30'] },
  95: { q: ['Sony A7 IV'], tok: ['a7 iv', 'a7iv', '7m4'] },
  96: { q: ['Sony A7 III'], tok: ['a7 iii', 'a7iii', '7m3'] },
  97: { q: ['Canon EOS R6'], tok: ['eos r6', 'eosr6'] },
  98: { q: ['Canon EOS R5'], tok: ['eos r5', 'eosr5'] },
  99: { q: ['Blackmagic Pocket Cinema Camera 4K'], tok: ['pocket cinema'] },
  100: { q: ['Blackmagic Pocket Cinema Camera 6K'], tok: ['pocket cinema'] },
  101: { q: ['Sony FE 24-70mm'], tok: ['24-70'] },
  102: { q: ['Sony FE 70-200mm'], tok: ['70-200'] },
  103: { q: ['Sony FE 16-35mm'], tok: ['16-35'] },
  104: { q: ['Sony FE 85mm'], tok: ['85mm'] },
  105: { q: ['Canon RF 50mm'], tok: ['rf 50', 'rf50'] },
  106: { q: ['Sigma 18-35mm'], tok: ['18-35'] },
  107: { q: ['Sigma 24-70mm'], tok: ['24-70'] },
  108: { q: ['Tamron 28-75mm'], tok: ['28-75'] },
  109: { q: ['DJI RS 3'], tok: ['rs 3', 'rs3'] },
  110: { q: ['DJI RS 4'], tok: ['rs 4', 'rs4'] },
  111: { q: ['DJI RS 4 Pro'], tok: ['rs 4', 'rs4'] },
  112: { q: ['DJI Ronin-SC'], tok: ['ronin-sc', 'ronin sc'] },
  113: { q: ['Godox SL60'], tok: ['sl60', 'sl-60'] },
  114: { q: ['Godox SL150'], tok: ['sl150', 'sl-150'] },
  115: { q: ['Aputure Amaran'], tok: ['amaran'] },
  116: { q: ['Aputure Amaran 200'], tok: ['amaran'] },
  117: { q: ['Godox AD200'], tok: ['ad200'] },
  118: { q: ['Godox V1'], tok: ['godox v1', 'v1 flash'] },
  119: { q: ['DJI Mic'], tok: ['dji mic'] },
  120: { q: ['Rode Wireless Go'], tok: ['wireless go'] },
  121: { q: ['Rode Wireless Pro'], tok: ['wireless pro'] },
  122: { q: ['Rode VideoMic'], tok: ['videomic'] },
  123: { q: ['Zoom H5'], tok: ['zoom h5'] },
  124: { q: ['DJI Mini 3'], tok: ['mini 3'] },
  125: { q: ['DJI Mini 4'], tok: ['mini 4'] },
  126: { q: ['DJI Air 3'], tok: ['air 3'] },
  127: { q: ['DJI Mavic 3'], tok: ['mavic 3'] },
  128: { q: ['green screen studio'], tok: ['green screen'] },
  129: { q: ['photography backdrop'], tok: ['backdrop'] },
  130: { q: ['black backdrop'], tok: ['backdrop'] },
  131: { q: ['backdrop stand'], tok: ['backdrop stand', 'background stand'] },
  132: { q: ['SmallRig camera cage'], tok: ['smallrig', 'cage'] },
  133: { q: ['magic arm'], tok: ['magic arm'] },
  134: { q: ['Manfrotto tripod'], tok: ['manfrotto'] },
  135: { q: ['Atomos Ninja'], tok: ['ninja v', 'atomos'] },
  136: { q: ['Feelworld monitor'], tok: ['feelworld'] },
  137: { q: ['SD card'], tok: ['sd card'] },
  138: { q: ['portable SSD'], tok: ['ssd'] },
  139: { q: ['Canon EOS R7'], tok: ['eos r7', 'eosr7'] },
}

async function getJSON(url, tries = 5) {
  for (let i = 0; i < tries; i++) {
    try {
      const r = await fetch(url, { headers: { 'user-agent': UA } })
      if (r.ok) {
        const text = await r.text()
        try {
          return JSON.parse(text)
        } catch {
          /* body bukan JSON */
        }
      }
      if (r.status === 429) {
        await sleep(5000 * (i + 1))
        continue
      }
      await sleep(2000)
    } catch {
      await sleep(2000)
    }
  }
  return null
}

const out = {}

for (const [idStr, s] of Object.entries(spec)) {
  const id = Number(idStr)
  const cands = []

  for (const query of s.q) {
    const url =
      'https://commons.wikimedia.org/w/api.php?action=query&generator=search' +
      `&gsrsearch=${encodeURIComponent(query)}&gsrnamespace=6&gsrlimit=10` +
      '&prop=imageinfo&iiprop=url|size|mime&iiurlwidth=1400&format=json'

    const j = await getJSON(url)
    const pages = j?.query?.pages ? Object.values(j.query.pages) : []

    for (const p of pages) {
      const ii = p.imageinfo?.[0]
      if (!ii || !ii.mime?.startsWith('image/')) continue
      if (ii.width < 800) continue
      const t = p.title.toLowerCase()
      if (!s.tok.some((k) => t.includes(k))) continue
      cands.push({
        title: p.title.replace('File:', ''),
        url: ii.thumburl || ii.url,
        w: ii.width,
        h: ii.height,
      })
      if (cands.length >= 3) break
    }

    await sleep(800)
    if (cands.length >= 3) break
  }

  out[id] = cands
  console.log(`${cands.length ? 'OK  ' : 'MISS'} ${id} -> ${cands.length}`)
}

mkdirSync('scripts/out', { recursive: true })
writeFileSync('scripts/out/candidates.json', JSON.stringify(out, null, 2))
console.log('\nDitulis ke scripts/out/candidates.json')
