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