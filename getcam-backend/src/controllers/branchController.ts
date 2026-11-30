
import { type Request, type Response } from 'express'
import pool from '../config/database.ts'

export const getBranches = async (req: Request, res: Response) => {
    try {
        const [branches]: any = await pool.execute(
            `SELECT id_branch, nama_cabang, alamat, no_hp
            FROM branches
            WHERE status = 'active'
            ORDER BY nama_cabang ASC`
        )

        return res.status(200).json({
            message: 'Berhasil mengambil daftar cabang',
            branches
        })

    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Mengambil seluruh cabang, termasuk yang sudah nonaktif.
// Dipakai panel admin agar cabang nonaktif masih bisa diaktifkan kembali.
export const getAllBranchesAdmin = async (req: Request, res: Response) => {
    try {
        const [branches]: any = await pool.execute(
            `SELECT id_branch, nama_cabang, alamat, no_hp, status
            FROM branches
            ORDER BY status ASC, nama_cabang ASC`
        )

        return res.status(200).json({
            message: 'Berhasil mengambil seluruh cabang',
            branches
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Menambahkan cabang
export const createBranch = async (req: Request, res: Response) => {
    try {
        const { nama_cabang, alamat, no_hp } = req.body

        if (!nama_cabang || !alamat || !no_hp) {
            return res.status(400).json({
                message: 'Semua data wajib diisi'
            })
        }

        await pool.execute(
            `INSERT INTO branches (nama_cabang, alamat, no_hp)
            VALUES (?, ?, ?)`,
            [nama_cabang, alamat, no_hp]
        )

        return res.status(201).json({
            message: 'Cabang berhasil ditambahkan'
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Mengubah data cabang
export const updateBranch = async (req: Request, res: Response) => {
    try {
        const { id } = req.params
        const { nama_cabang, alamat, no_hp, status } = req.body

        if (
            !nama_cabang ||
            !alamat ||
            !no_hp ||
            !['active', 'inactive'].includes(status)
        ) {
            return res.status(400).json({
                message: 'Data cabang tidak valid'
            })
        }

        const [result]: any = await pool.execute(
            `UPDATE branches
            SET nama_cabang = ?, alamat = ?, no_hp = ?, status = ?
            WHERE id_branch = ?`,
            [nama_cabang, alamat, no_hp, status, id]
        )

        if (result.affectedRows === 0) {
            return res.status(404).json({
                message: 'Cabang tidak ditemukan'
            })
        }

        return res.status(200).json({
            message: 'Cabang berhasil diperbarui'
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Menonaktifkan cabang
export const deleteBranch = async (req: Request, res: Response) => {
    try {
        const { id } = req.params

        const [result]: any = await pool.execute(
            `UPDATE branches
            SET status = 'inactive'
            WHERE id_branch = ? AND status = 'active'`,
            [id]
        )

        if (result.affectedRows === 0) {
            return res.status(404).json({
                message: 'Cabang tidak ditemukan atau sudah nonaktif'
            })
        }

        return res.status(200).json({
            message: 'Cabang berhasil dinonaktifkan'
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Mengambil produk di cabang
export const getBranchProducts = async (req: Request, res: Response) => {
    try {
        const branchId = Number(req.params.id)

        if (!Number.isInteger(branchId) || branchId <= 0) {
            return res.status(400).json({
                message: 'ID cabang tidak valid'
            })
        }

        const [branches]: any = await pool.execute(
            `SELECT id_branch, nama_cabang
            FROM branches
            WHERE id_branch = ? AND status = 'active'`,
            [branchId]
        )

        if (branches.length === 0) {
            return res.status(404).json({
                message: 'Cabang tidak ditemukan'
            })
        }

        const [products]: any = await pool.execute(
            `SELECT
                products.id_product,
                products.nama_product,
                products.deskripsi,
                products.harga_sewa,
                products.foto_product,
                products.status,
                categories.id_category,
                categories.nama_category,
                product_stocks.id_stock,
                product_stocks.stok
            FROM product_stocks
            JOIN products
                ON product_stocks.product_id = products.id_product
            JOIN categories
                ON products.category_id = categories.id_category
            WHERE product_stocks.branch_id = ?
            ORDER BY products.nama_product ASC`,
            [branchId]
        )

        return res.status(200).json({
            message: 'Berhasil mengambil produk cabang',
            branch: branches[0],
            products
        })
    } catch (error) {
        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Menambahkan produk ke cabang
export const addProductToBranch = async (req: Request, res: Response) => {
    try {
        const branchId = Number(req.params.id)
        const { product_id, stok } = req.body
        const productId = Number(product_id)
        const stockValue = Number(stok)

        if (!Number.isInteger(branchId) || branchId <= 0) {
            return res.status(400).json({
                message: 'ID cabang tidak valid'
            })
        }

        if (
            !Number.isInteger(productId) ||
            productId <= 0 ||
            !Number.isInteger(stockValue) ||
            stockValue < 0
        ) {
            return res.status(400).json({
                message: 'Data produk atau stok tidak valid'
            })
        }

        const [branches]: any = await pool.execute(
            `SELECT id_branch
            FROM branches
            WHERE id_branch = ? AND status = 'active'`,
            [branchId]
        )

        if (branches.length === 0) {
            return res.status(404).json({
                message: 'Cabang tidak ditemukan'
            })
        }

        const [products]: any = await pool.execute(
            `SELECT id_product
            FROM products
            WHERE id_product = ? AND status = 'active'`,
            [productId]
        )

        if (products.length === 0) {
            return res.status(404).json({
                message: 'Produk tidak ditemukan'
            })
        }

        const [result]: any = await pool.execute(
            `INSERT INTO product_stocks (branch_id, product_id, stok)
            VALUES (?, ?, ?)`,
            [branchId, productId, stockValue]
        )

        return res.status(201).json({
            message: 'Produk berhasil ditambahkan ke cabang',
            stock: {
                id_stock: result.insertId,
                branch_id: branchId,
                product_id: productId,
                stok: stockValue
            }
        })
    } catch (error: any) {
        if (error.code === 'ER_DUP_ENTRY') {
            return res.status(409).json({
                message: 'Produk sudah tersedia di cabang tersebut'
            })
        }

        console.error(error)
        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}