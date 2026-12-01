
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

/**
 * Memperbarui profil pengguna yang sedang masuk.
 *
 * Hanya kolom yang memang boleh diubah sendiri: `username`, `no_hp`, `alamat`.
 * Email tidak diubah karena dipakai untuk masuk dan wajib unik — bila suatu
 * saat perlu, harus lewat alur verifikasi tersendiri.
 */
export const updateProfile = async (req: Request, res: Response) => {
    try {
        const userId = Number((req as any).user.id_user)

        if (!Number.isInteger(userId) || userId <= 0) {
            return res.status(401).json({
                message: 'Sesi tidak valid, silakan masuk kembali'
            })
        }

        const username = typeof req.body?.username === 'string'
            ? req.body.username.trim()
            : ''
        const noHp = typeof req.body?.no_hp === 'string'
            ? req.body.no_hp.trim()
            : ''
        const alamat = typeof req.body?.alamat === 'string'
            ? req.body.alamat.trim()
            : ''

        if (!username) {
            return res.status(400).json({
                message: 'Nama pengguna wajib diisi'
            })
        }

        if (username.length < 3) {
            return res.status(400).json({
                message: 'Nama pengguna minimal 3 karakter'
            })
        }

        if (noHp && noHp.replace(/\D/g, '').length < 9) {
            return res.status(400).json({
                message: 'Nomor HP tidak valid'
            })
        }

        const [users]: any = await pool.execute(
            `SELECT id_user FROM users WHERE id_user = ?`,
            [userId]
        )

        if (users.length === 0) {
            return res.status(404).json({
                message: 'Pengguna tidak ditemukan'
            })
        }

        await pool.execute(
            `UPDATE users
            SET username = ?, no_hp = ?, alamat = ?
            WHERE id_user = ?`,
            [username, noHp || null, alamat || null, userId]
        )

        const [updated]: any = await pool.execute(
            `SELECT id_user, username, email, no_hp, alamat, role, created_at
            FROM users
            WHERE id_user = ?`,
            [userId]
        )

        return res.status(200).json({
            message: 'Profil berhasil diperbarui',
            user: updated[0]
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Daftar seluruh pengguna untuk admin.
// Password tidak pernah ikut dikirim.
export const getUsers = async (req: Request, res: Response) => {
    try {
        const search = typeof req.query.q === 'string'
            ? req.query.q.trim()
            : ''
        const role = typeof req.query.role === 'string'
            ? req.query.role.trim()
            : ''

        if (role && !['customer', 'admin'].includes(role)) {
            return res.status(400).json({
                message: 'Role tidak valid'
            })
        }

        let query = `
            SELECT
                users.id_user,
                users.username,
                users.email,
                users.no_hp,
                users.alamat,
                users.role,
                users.created_at,
                COUNT(rentals.id_rental) AS total_rental
            FROM users
            LEFT JOIN rentals
                ON rentals.user_id = users.id_user
            WHERE 1 = 1
        `

        const params: string[] = []

        if (role) {
            query += ` AND users.role = ?`
            params.push(role)
        }

        if (search) {
            query += ` AND (users.username LIKE ? OR users.email LIKE ?)`
            params.push(`%${search}%`, `%${search}%`)
        }

        query += `
            GROUP BY
                users.id_user,
                users.username,
                users.email,
                users.no_hp,
                users.alamat,
                users.role,
                users.created_at
            ORDER BY users.created_at DESC, users.id_user DESC
        `

        const [users]: any = await pool.execute(query, params)

        return res.status(200).json({
            message: 'Berhasil mengambil daftar pengguna',
            users
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Detail satu pengguna beserta ringkasan penyewaannya.
export const getUserById = async (req: Request, res: Response) => {
    try {
        const userId = Number(req.params.id)

        if (!Number.isInteger(userId) || userId <= 0) {
            return res.status(400).json({
                message: 'ID pengguna tidak valid'
            })
        }

        const [users]: any = await pool.execute(
            `SELECT id_user, username, email, no_hp, alamat, role, created_at
            FROM users
            WHERE id_user = ?`,
            [userId]
        )

        if (users.length === 0) {
            return res.status(404).json({
                message: 'Pengguna tidak ditemukan'
            })
        }

        const [summary]: any = await pool.execute(
            `SELECT
                COUNT(*) AS total_rental,
                COALESCE(SUM(total_harga), 0) AS total_belanja,
                COALESCE(SUM(denda), 0) AS total_denda,
                COALESCE(SUM(status IN ('paid', 'active')), 0) AS rental_aktif,
                COALESCE(SUM(status = 'completed'), 0) AS rental_selesai
            FROM rentals
            WHERE user_id = ?`,
            [userId]
        )

        return res.status(200).json({
            message: 'Berhasil mengambil detail pengguna',
            user: users[0],
            ringkasan: summary[0] ?? {}
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Mengubah role pengguna.
//
// Dua pengaman: role akun sendiri tidak boleh diubah, dan admin terakhir
// tidak boleh diturunkan agar panel admin tidak terkunci.
export const updateUserRole = async (req: Request, res: Response) => {
    try {
        const userId = Number(req.params.id)
        const role = typeof req.body.role === 'string'
            ? req.body.role.trim()
            : ''
        const currentUserId = Number((req as any).user.id_user)

        if (!Number.isInteger(userId) || userId <= 0) {
            return res.status(400).json({
                message: 'ID pengguna tidak valid'
            })
        }

        if (!['customer', 'admin'].includes(role)) {
            return res.status(400).json({
                message: 'Role tidak valid'
            })
        }

        if (userId === currentUserId) {
            return res.status(400).json({
                message: 'Anda tidak dapat mengubah role akun sendiri'
            })
        }

        const [users]: any = await pool.execute(
            `SELECT id_user, role FROM users WHERE id_user = ?`,
            [userId]
        )

        if (users.length === 0) {
            return res.status(404).json({
                message: 'Pengguna tidak ditemukan'
            })
        }

        if (users[0].role === 'admin' && role !== 'admin') {
            const [admins]: any = await pool.execute(
                `SELECT COUNT(*) AS jumlah FROM users WHERE role = 'admin'`
            )

            if (Number(admins[0]?.jumlah ?? 0) <= 1) {
                return res.status(409).json({
                    message: 'Tidak dapat menurunkan admin terakhir. ' +
                        'Angkat admin lain terlebih dahulu.'
                })
            }
        }

        await pool.execute(
            `UPDATE users SET role = ? WHERE id_user = ?`,
            [role, userId]
        )

        return res.status(200).json({
            message: 'Role pengguna berhasil diperbarui'
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}
