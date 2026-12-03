import { type Request, type Response } from 'express'
import pool from '../config/database.ts'

export const getCategories = async (req: Request, res: Response) => {
    try {
        const [categories]: any = await pool.execute(
            `SELECT id_category, nama_category, deskripsi
            FROM categories
            ORDER BY id_category ASC`
        )

        return res.status(200).json({
            message: 'Berhasil mengambil kategori',
            categories
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Menambahkan kategori
export const createCategory = async (req: Request, res: Response) => {
    try {
        const nama = typeof req.body.nama_category === 'string'
            ? req.body.nama_category.trim()
            : ''
        const deskripsi = typeof req.body.deskripsi === 'string'
            ? req.body.deskripsi.trim()
            : ''

        if (!nama) {
            return res.status(400).json({
                message: 'Nama kategori wajib diisi'
            })
        }

        if (nama.length > 100) {
            return res.status(400).json({
                message: 'Nama kategori maksimal 100 karakter'
            })
        }

        // Tabel `categories` tidak punya UNIQUE pada nama, jadi duplikat
        // dicegah di sini (tanpa membedakan huruf besar/kecil).
        const [existing]: any = await pool.execute(
            `SELECT id_category
            FROM categories
            WHERE LOWER(nama_category) = LOWER(?)`,
            [nama]
        )

        if (existing.length > 0) {
            return res.status(409).json({
                message: 'Kategori dengan nama tersebut sudah ada'
            })
        }

        const [result]: any = await pool.execute(
            `INSERT INTO categories (nama_category, deskripsi)
            VALUES (?, ?)`,
            [nama, deskripsi || null]
        )

        return res.status(201).json({
            message: 'Kategori berhasil ditambahkan',
            category: {
                id_category: result.insertId,
                nama_category: nama,
                deskripsi: deskripsi || null
            }
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Mengubah kategori
export const updateCategory = async (req: Request, res: Response) => {
    try {
        const categoryId = Number(req.params.id)
        const nama = typeof req.body.nama_category === 'string'
            ? req.body.nama_category.trim()
            : ''
        const deskripsi = typeof req.body.deskripsi === 'string'
            ? req.body.deskripsi.trim()
            : ''

        if (!Number.isInteger(categoryId) || categoryId <= 0) {
            return res.status(400).json({
                message: 'ID kategori tidak valid'
            })
        }

        if (!nama) {
            return res.status(400).json({
                message: 'Nama kategori wajib diisi'
            })
        }

        if (nama.length > 100) {
            return res.status(400).json({
                message: 'Nama kategori maksimal 100 karakter'
            })
        }

        const [existing]: any = await pool.execute(
            `SELECT id_category
            FROM categories
            WHERE LOWER(nama_category) = LOWER(?)
            AND id_category <> ?`,
            [nama, categoryId]
        )

        if (existing.length > 0) {
            return res.status(409).json({
                message: 'Kategori dengan nama tersebut sudah ada'
            })
        }

        const [result]: any = await pool.execute(
            `UPDATE categories
            SET nama_category = ?, deskripsi = ?
            WHERE id_category = ?`,
            [nama, deskripsi || null, categoryId]
        )

        if (result.affectedRows === 0) {
            return res.status(404).json({
                message: 'Kategori tidak ditemukan'
            })
        }

        return res.status(200).json({
            message: 'Kategori berhasil diperbarui'
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Menghapus kategori.
//
// Ditolak bila masih dipakai produk: relasi `products_ibfk_1` memakai
// NO ACTION sehingga penghapusan paksa akan gagal di level database.
export const deleteCategory = async (req: Request, res: Response) => {
    try {
        const categoryId = Number(req.params.id)

        if (!Number.isInteger(categoryId) || categoryId <= 0) {
            return res.status(400).json({
                message: 'ID kategori tidak valid'
            })
        }

        const [categories]: any = await pool.execute(
            `SELECT id_category FROM categories WHERE id_category = ?`,
            [categoryId]
        )

        if (categories.length === 0) {
            return res.status(404).json({
                message: 'Kategori tidak ditemukan'
            })
        }

        const [used]: any = await pool.execute(
            `SELECT COUNT(*) AS jumlah
            FROM products
            WHERE category_id = ?`,
            [categoryId]
        )

        const jumlahProduk = Number(used[0]?.jumlah ?? 0)

        if (jumlahProduk > 0) {
            return res.status(409).json({
                message: `Kategori masih dipakai oleh ${jumlahProduk} produk. ` +
                    'Pindahkan produk ke kategori lain terlebih dahulu.',
                jumlah_produk: jumlahProduk
            })
        }

        await pool.execute(
            `DELETE FROM categories WHERE id_category = ?`,
            [categoryId]
        )

        return res.status(200).json({
            message: 'Kategori berhasil dihapus'
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}