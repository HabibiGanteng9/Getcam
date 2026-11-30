
import express from 'express'
import { authMiddleware } from '../middleware/authMiddleware.ts'
import { adminMiddleware } from '../middleware/adminMiddleware.ts'
import {
    getBranches,
    getAllBranchesAdmin,
    createBranch,
    updateBranch,
    deleteBranch,
    getBranchProducts,
    addProductToBranch
} from '../controllers/branchController.ts'

const router = express.Router()

router.get('/', authMiddleware, getBranches)
router.get('/admin/all', authMiddleware, adminMiddleware, getAllBranchesAdmin)
router.post('/', authMiddleware, adminMiddleware, createBranch)
router.get('/:id/products', authMiddleware, getBranchProducts)
router.post('/:id/products', authMiddleware, adminMiddleware, addProductToBranch)
router.put('/:id', authMiddleware, adminMiddleware, updateBranch)
router.delete('/:id', authMiddleware, adminMiddleware, deleteBranch)

export default router
