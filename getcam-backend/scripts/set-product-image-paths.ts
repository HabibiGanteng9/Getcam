/**
 * Menulis path gambar produk ke `products.foto_product`.
 *
 * Nilai yang disimpan adalah path relatif terhadap host backend,
 * mis. `/uploads/products/93.png`. Frontend yang menambahkan base URL-nya
 * (lihat `resolveImageUrl` di lib/services/image_url.dart).
 *
 * Pemakaian:
 *   npx tsx scripts/set-product-image-paths.ts
 */
import { readdirSync } from 'node:fs'
import { join } from 'node:path'
import 'dotenv/config'
import pool from '../src/config/database.ts'

const dir = join(process.cwd(), 'public', 'uploads', 'products')

const run = async () => {
    const ids = readdirSync(dir)
        .map((file) => Number.parseInt(file, 10))
        .filter((id) => Number.isInteger(id))

    if (ids.length === 0) {
        console.error(`Tidak ada file <id>.png di ${dir}`)
        process.exit(1)
    }

    let updated = 0
    let missing = 0

    for (const id of ids) {
        const [result]: any = await pool.execute(
            'UPDATE products SET foto_product = ? WHERE id_product = ?',
            [`/uploads/products/${id}.png`, id],
        )

        if (result.affectedRows === 0) {
            console.warn(`Produk ${id} tidak ada di database, dilewati`)
            missing++
            continue
        }

        updated++
    }

    const [rows]: any = await pool.execute(
        'SELECT COUNT(*) AS total, SUM(foto_product IS NOT NULL) AS terisi FROM products',
    )

    console.log(`Update: ${updated} produk, dilewati: ${missing}`)
    console.log(`Total foto terisi: ${rows[0].terisi} dari ${rows[0].total} produk`)

    await pool.end()
}

run().catch(async (error) => {
    console.error('Fatal:', error)
    await pool.end()
    process.exit(1)
})
