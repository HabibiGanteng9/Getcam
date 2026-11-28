import { type Request, type Response } from 'express'
import pool from '../config/database.ts'

// Melihat stok produk
export const getStocks = async (req: Request, res: Response) => {
    try {
        const { branch_id } = req.query

        let query = `
            SELECT
                product_stocks.id_stock,
                branches.id_branch,
                branches.nama_cabang,
                products.id_product,
                products.nama_product,
                product_stocks.stok
            FROM product_stocks
            JOIN branches
                ON product_stocks.branch_id = branches.id_branch
            JOIN products
                ON product_stocks.product_id = products.id_product
        `

        const params: any[] = []

        if (branch_id) {
            query += ' WHERE branches.id_branch = ?'
            params.push(branch_id)
        }

        query += ' ORDER BY branches.nama_cabang, products.nama_product'

        const [stocks]: any = await pool.execute(query, params)

        return res.status(200).json({
            message: 'Berhasil mengambil data stok',
            stocks
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Menambahkan stok produk
export const createStock = async (req: Request, res: Response) => {
    try {
        const { branch_id, product_id, stok } = req.body

        if (
            !Number.isInteger(Number(branch_id)) ||
            !Number.isInteger(Number(product_id)) ||
            !Number.isInteger(Number(stok)) ||
            Number(stok) < 0
        ) {
            return res.status(400).json({
                message: 'Data stok tidak valid'
            })
        }

        await pool.execute(
            `INSERT INTO product_stocks (branch_id, product_id, stok)
            VALUES (?, ?, ?)`,
            [branch_id, product_id, stok]
        )

        return res.status(201).json({
            message: 'Stok berhasil ditambahkan'
        })
    } catch (error: any) {
        if (error.code === 'ER_DUP_ENTRY') {
            return res.status(409).json({
                message: 'Stok produk di cabang tersebut sudah tersedia'
            })
        }

        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Mengubah stok produk
export const updateStock = async (req: Request, res: Response) => {
    try {
        const { id } = req.params
        const { stok } = req.body

        if (
            !Number.isInteger(Number(id)) ||
            !Number.isInteger(Number(stok)) ||
            Number(stok) < 0
        ) {
            return res.status(400).json({
                message: 'Data stok tidak valid'
            })
        }

        const [result]: any = await pool.execute(
            `UPDATE product_stocks
            SET stok = ?
            WHERE id_stock = ?`,
            [stok, id]
        )

        if (result.affectedRows === 0) {
            return res.status(404).json({
                message: 'Data stok tidak ditemukan'
            })
        }

        return res.status(200).json({
            message: 'Stok berhasil diperbarui'
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Menghapus data stok
export const deleteStock = async (req: Request, res: Response) => {
    try {
        const { id } = req.params

        const [result]: any = await pool.execute(
            `DELETE FROM product_stocks
            WHERE id_stock = ?`,
            [id]
        )

        if (result.affectedRows === 0) {
            return res.status(404).json({
                message: 'Data stok tidak ditemukan'
            })
        }

        return res.status(200).json({
            message: 'Data stok berhasil dihapus'
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}