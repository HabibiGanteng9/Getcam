
import { type Request, type Response } from 'express'
import pool from '../config/database.ts'
import bcrypt from 'bcryptjs'
import jwt from 'jsonwebtoken'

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
