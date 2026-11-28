
import { type Request, type Response } from 'express'
import pool from '../config/database.ts'

export const getProfile = async (req: Request, res: Response) => {
    try {
        const userId = (req as any).user.id_user

        const [users]: any = await pool.execute(
            `SELECT id_user, username, email, no_hp, alamat, role
            FROM users
            WHERE id_user = ?`,
            [userId]
        )

        if (users.length === 0) {
            return res.status(404).json({
                message: 'User tidak ditemukan'
            })
        }

        return res.status(200).json({
            message: 'Berhasil mengambil profil',
            user: users[0]
        })

    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}
