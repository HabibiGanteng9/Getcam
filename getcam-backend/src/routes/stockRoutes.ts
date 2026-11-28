import { Router } from 'express'
import {
    getStocks,
    createStock,
    updateStock,
    deleteStock
} from '../controllers/stockController.ts'

import { authMiddleware } from '../middleware/authMiddleware.ts'
import { adminMiddleware } from '../middleware/adminMiddleware.ts'

const router = Router()

router.get('/', authMiddleware, getStocks)

router.post('/', authMiddleware, adminMiddleware, createStock)
router.put('/:id', authMiddleware, adminMiddleware, updateStock)
router.delete('/:id', authMiddleware, adminMiddleware, deleteStock)

export default router