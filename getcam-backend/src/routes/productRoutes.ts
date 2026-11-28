
import express from 'express'

import { getProducts } from '../controllers/productController.ts'
import { authMiddleware } from '../middleware/authMiddleware.ts'
import { getProductById } from '../controllers/productController.ts'
import { checkProductAvailability } from '../controllers/productController.ts'
import {createProduct, updateProduct, deleteProduct} from '../controllers/productController.ts'
import { adminMiddleware } from '../middleware/adminMiddleware.ts'
import upload from '../middleware/uploadMiddleware.ts'
import { uploadProductImage } from '../controllers/productController.ts'



const router = express.Router()

router.get('/', authMiddleware, getProducts)
router.get('/:id', authMiddleware, getProductById)
router.get('/:id/availability', authMiddleware, checkProductAvailability)
router.post('/', authMiddleware, adminMiddleware, createProduct)
router.put('/:id', authMiddleware, adminMiddleware, updateProduct)
router.delete('/:id', authMiddleware, adminMiddleware, deleteProduct)
router.post('/upload-image', authMiddleware, adminMiddleware, upload.single('foto'), uploadProductImage)

export default router
