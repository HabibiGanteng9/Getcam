
import express from 'express'
import { getBranches } from '../controllers/branchController.ts'
import { authMiddleware } from '../middleware/authMiddleware.ts'
import { adminMiddleware } from '../middleware/adminMiddleware.ts'
import {createBranch, updateBranch, deleteBranch} from '../controllers/branchController.ts'

const router = express.Router()

router.get('/', authMiddleware, getBranches)
router.post('/', authMiddleware, adminMiddleware, createBranch)
router.put('/:id', authMiddleware, adminMiddleware, updateBranch)
router.delete('/:id', authMiddleware, adminMiddleware, deleteBranch)

export default router
