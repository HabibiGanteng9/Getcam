
import express from 'express'
import { getProfile } from '../controllers/userController.ts'
import { authMiddleware } from '../middleware/authMiddleware.ts'

const router = express.Router()

router.get('/profile', authMiddleware, getProfile)

export default router
