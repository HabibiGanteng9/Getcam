/**
 * Upload foto produk lokal ke Cloudinary lalu simpan URL-nya ke kolom
 * `products.foto_product`.
 *
 * Pemakaian:
 *   npx tsx scripts/upload-product-images.ts <folder-gambar>
 *
 * Nama file harus `<id_product>.<ext>`, mis. `93.png`.
 * Script aman diulang: public_id Cloudinary bersifat tetap dan overwrite aktif.
 */
import { readdirSync, statSync } from 'node:fs'
import { join, extname, basename } from 'node:path'
import 'dotenv/config'
import cloudinary from '../src/config/cloudinary.ts'
import pool from '../src/config/database.ts'

const IMAGE_EXTENSIONS = new Set(['.png', '.jpg', '.jpeg', '.webp'])

const folder = process.argv[2]

if (!folder) {
    console.error('Folder gambar wajib diisi. Contoh: npx tsx scripts/upload-product-images.ts ./images')
    process.exit(1)
}

if (!statSync(folder, { throwIfNoEntry: false })?.isDirectory()) {
    console.error(`Folder tidak ditemukan: ${folder}`)
    process.exit(1)
}

const slugify = (value: string) =>
    value
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, '-')
        .replace(/^-+|-+$/g, '')

const uploadOne = async (filePath: string) => {
    const id = Number.parseInt(basename(filePath, extname(filePath)), 10)

    if (!Number.isInteger(id)) {
        return { id: null, file: basename(filePath), skipped: 'nama file bukan id produk' }
    }

    const [rows]: any = await pool.execute(
        'SELECT id_product, nama_product, foto_product FROM products WHERE id_product = ?',
        [id],
    )

    if (rows.length === 0) {
        return { id, file: basename(filePath), skipped: 'produk tidak ada di database' }
    }

    const product = rows[0]
    const publicId = `getcam/products/${product.id_product}-${slugify(product.nama_product)}`

    const result = await cloudinary.uploader.upload(filePath, {
        public_id: publicId,
        overwrite: true,
        invalidate: true,
        resource_type: 'image',
        folder: undefined,
    })

    await pool.execute('UPDATE products SET foto_product = ? WHERE id_product = ?', [
        result.secure_url,
        product.id_product,
    ])

    return {
        id: product.id_product,
        nama: product.nama_product,
        replaced: product.foto_product ? 'ya' : 'tidak',
        url: result.secure_url,
    }
}

const run = async () => {
    const files = readdirSync(folder)
        .filter((file) => IMAGE_EXTENSIONS.has(extname(file).toLowerCase()))
        .map((file) => join(folder, file))
        .sort((a, b) => Number.parseInt(basename(a), 10) - Number.parseInt(basename(b), 10))

    console.log(`Ditemukan ${files.length} gambar di ${folder}`)

    const ok: any[] = []
    const failed: any[] = []

    for (const file of files) {
        try {
            const result = await uploadOne(file)

            if ('skipped' in result) {
                console.warn(`LEWATI ${result.file}: ${result.skipped}`)
                failed.push(result)
                continue
            }

            ok.push(result)
            console.log(`OK ${result.id} ${result.nama} -> ${result.url}`)
        } catch (error: any) {
            console.error(`GAGAL ${basename(file)}: ${error.message}`)
            failed.push({ file: basename(file), error: error.message })
        }
    }

    console.log(`\nSelesai. Berhasil: ${ok.length}, gagal/dilewati: ${failed.length}`)

    if (failed.length > 0) {
        console.log('Daftar gagal:', JSON.stringify(failed, null, 2))
    }

    await pool.end()
}

run().catch(async (error) => {
    console.error('Fatal:', error)
    await pool.end()
    process.exit(1)
})
