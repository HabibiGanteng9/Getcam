import { Router } from 'express'
import { getCategories } from '../controllers/categoryController.ts'
import { authMiddleware } from '../middleware/authMiddleware.ts'

const router = Router()

router.get('/', authMiddleware, getCategories)

export default router   