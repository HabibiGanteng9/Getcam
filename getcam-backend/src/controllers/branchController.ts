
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