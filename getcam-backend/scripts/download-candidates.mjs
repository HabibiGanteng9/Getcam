/**
 * Mengunduh kandidat dari scripts/out/candidates.json ke scripts/out/cand/
 * dengan nama <id>-<n>.<ext> agar bisa diperiksa manual.
 *
 * Pemakaian: node scripts/download-candidates.mjs
 */
import { readFileSync, mkdirSync, writeFileSync, existsSync } from 'node:fs'
import { extname } from 'node:path'

const UA = 'GetCamKatalogBot/1.0 (tugas katalog kampus) node-fetch'
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

const cands = JSON.parse(readFileSync('scripts/out/candidates.json', 'utf8'))
mkdirSync('scripts/out/cand', { recursive: true })

let ok = 0
let fail = 0

for (const [id, list] of Object.entries(cands)) {
  for (let i = 0; i < list.length; i++) {
    const c = list[i]
    try {
      let res = null
      for (let attempt = 0; attempt < 4; attempt++) {
        res = await fetch(c.url, { headers: { 'user-agent': UA } })
        if (res.ok) break
        await sleep(4000 * (attempt + 1))
      }

      if (!res || !res.ok) {
        console.log(`GAGAL ${id}-${i} status ${res ? res.status : 'network'}`)
        fail++
        continue
      }

      const type = res.headers.get('content-type') || ''
      if (!type.startsWith('image/')) {
        console.log(`LEWATI ${id}-${i} bukan gambar: ${type}`)
        fail++
        continue
      }

      const buf = Buffer.from(await res.arrayBuffer())
      if (buf.length < 10_000) {
        console.log(`LEWATI ${id}-${i} terlalu kecil: ${buf.length} bytes`)
        fail++
        continue
      }

      let ext = extname(new URL(c.url).pathname).toLowerCase()
      if (!['.jpg', '.jpeg', '.png', '.webp'].includes(ext)) ext = '.jpg'

      const file = `scripts/out/cand/${id}-${i}${ext}`
      if (!existsSync(file)) writeFileSync(file, buf)
      console.log(`OK ${id}-${i} ${Math.round(buf.length / 1024)}KB`)
      ok++
      await sleep(500)
    } catch (e) {
      console.log(`ERROR ${id}-${i} ${String(e).slice(0, 80)}`)
      fail++
    }
  }
}

console.log(`\nSelesai. Berhasil ${ok}, gagal ${fail}`)
