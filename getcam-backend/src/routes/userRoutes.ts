import express from 'express'
import {
    getProfile,
    updateProfile,
    getUsers,
    getUserById,
    updateUserRole
} from '../controllers/userController.ts'
import { authMiddleware } from '../middleware/authMiddleware.ts'
import { adminMiddleware } from '../middleware/adminMiddleware.ts'

const router = express.Router()

router.get('/profile', authMiddleware, getProfile)
router.put('/profile', authMiddleware, updateProfile)

// Wajib didaftarkan sebelum `/:id`, kalau tidak Express menganggap
// "profile" sebagai id pengguna.
router.get('/', authMiddleware, adminMiddleware, getUsers)
router.get('/:id', authMiddleware, adminMiddleware, getUserById)
router.put('/:id/role', authMiddleware, adminMiddleware, updateUserRole)

export default router
