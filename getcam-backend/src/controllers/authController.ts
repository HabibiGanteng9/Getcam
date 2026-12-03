
import { type Request, type Response } from 'express'
import pool from '../config/database.ts'
import bcrypt from 'bcryptjs'
import jwt from 'jsonwebtoken'

/// Menyamarkan nomor HP agar bisa dipakai memastikan identitas tanpa
/// membocorkan nomor lengkap: `087845350572` -> `0878*****72`.
const maskPhone = (phone: string) => {
    const digits = phone.replace(/\s+/g, '')

    if (digits.length <= 6) {
        return '*'.repeat(digits.length)
    }

    const head = digits.slice(0, 4)
    const tail = digits.slice(-2)
    const middle = '*'.repeat(Math.max(digits.length - 6, 1))

    return `${head}${middle}${tail}`
}

export const register = async (req: Request, res: Response) => {
    try {
        const { username, email, password, no_hp, alamat } = req.body

        if (!username || !email || !password) {
            return res.status(400).json({
                message: 'Username, email, dan password wajib diisi'
            })
        }

        const [existingUser]: any = await pool.execute(
            'SELECT id_user FROM users WHERE email = ?',
            [email]
        )

        if (existingUser.length > 0) {
            return res.status(400).json({
                message: 'Email sudah terdaftar'
            })
        }

        const hashedPassword = await bcrypt.hash(password, 10)

        await pool.execute(
            `INSERT INTO users
            (username, email, password, no_hp, alamat)
            VALUES (?, ?, ?, ?, ?)`,
            [username, email, hashedPassword, no_hp || null, alamat || null]
        )

        return res.status(201).json({
            message: 'Register berhasil'
        })

    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

export const login = async (req: Request, res: Response) => {
    try {
        const { email, password } = req.body

        if (!email || !password) {
            return res.status(400).json({
                message: 'Email dan password wajib diisi'
            })
        }

        const [users]: any = await pool.execute(
            'SELECT * FROM users WHERE email = ?',
            [email]
        )

        if (users.length === 0) {
            return res.status(404).json({
                message: 'Akun tidak ditemukan'
            })
        }

        const user = users[0]

        const isMatch = await bcrypt.compare(password, user.password)

        if (!isMatch) {
            return res.status(401).json({
                message: 'Password salah'
            })
        }

        const token = jwt.sign(
            {
                id_user: user.id_user,
                role: user.role
            },
            process.env.JWT_SECRET as string,
            { expiresIn: '1d' }
        )

        return res.status(200).json({
            message: 'Login berhasil',
            token,
            user: {
                id_user: user.id_user,
                username: user.username,
                email: user.email,
                role: user.role
            }
        })

    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

/**
 * Langkah 1 lupa password: memastikan email terdaftar dan mengembalikan
 * petunjuk nomor HP untuk verifikasi.
 *
 * Tabel `users` tidak punya kolom token dan backend belum punya layanan
 * email, jadi identitas diverifikasi lewat nomor HP yang sudah tersimpan
 * saat pendaftaran.
 */
export const forgotPassword = async (req: Request, res: Response) => {
    try {
        const email = typeof req.body?.email === 'string'
            ? req.body.email.trim().toLowerCase()
            : ''

        if (!email) {
            return res.status(400).json({
                message: 'Email wajib diisi'
            })
        }

        const [users]: any = await pool.execute(
            `SELECT id_user, no_hp
            FROM users
            WHERE LOWER(email) = ?`,
            [email]
        )

        if (users.length === 0) {
            return res.status(404).json({
                message: 'Email belum terdaftar'
            })
        }

        const noHp = users[0].no_hp

        if (!noHp) {
            return res.status(400).json({
                message: 'Akun ini belum memiliki nomor HP. Hubungi admin untuk bantuan.'
            })
        }

        return res.status(200).json({
            message: 'Akun ditemukan',
            no_hp_hint: maskPhone(String(noHp))
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

/// Menyamakan format nomor HP: `+62 878-4535-0572` -> `087845350572`.
const normalizePhone = (phone: string) => {
    const digits = phone.replace(/\D/g, '')

    if (digits.startsWith('62')) return `0${digits.slice(2)}`
    if (digits.startsWith('8')) return `0${digits}`

    return digits
}

/**
 * Langkah 2 lupa password: memverifikasi email + nomor HP terdaftar lalu
 * menyimpan password baru.
 */
export const resetPassword = async (req: Request, res: Response) => {
    try {
        const email = typeof req.body?.email === 'string'
            ? req.body.email.trim().toLowerCase()
            : ''
        const noHp = typeof req.body?.no_hp === 'string'
            ? req.body.no_hp.trim()
            : ''
        const password = typeof req.body?.password === 'string'
            ? req.body.password
            : ''

        if (!email || !noHp || !password) {
            return res.status(400).json({
                message: 'Email, nomor HP, dan password baru wajib diisi'
            })
        }

        if (password.length < 6) {
            return res.status(400).json({
                message: 'Password minimal 6 karakter'
            })
        }

        const [users]: any = await pool.execute(
            `SELECT id_user, no_hp, password
            FROM users
            WHERE LOWER(email) = ?`,
            [email]
        )

        if (users.length === 0) {
            return res.status(404).json({
                message: 'Email belum terdaftar'
            })
        }

        const user = users[0]

        if (!user.no_hp) {
            return res.status(400).json({
                message: 'Akun ini belum memiliki nomor HP. Hubungi admin untuk bantuan.'
            })
        }

        if (normalizePhone(String(user.no_hp)) !== normalizePhone(noHp)) {
            return res.status(401).json({
                message: 'Nomor HP tidak cocok dengan data akun'
            })
        }

        // Password lama tidak boleh dipakai ulang agar reset tidak sia-sia.
        const isSamePassword = await bcrypt.compare(password, user.password)

        if (isSamePassword) {
            return res.status(400).json({
                message: 'Password baru harus berbeda dari password lama'
            })
        }

        const hashedPassword = await bcrypt.hash(password, 10)

        await pool.execute(
            'UPDATE users SET password = ? WHERE id_user = ?',
            [hashedPassword, user.id_user]
        )

        return res.status(200).json({
            message: 'Password berhasil diubah. Silakan masuk dengan password baru.'
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}
