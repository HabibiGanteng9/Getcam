import { Router } from 'express'
import { createRental, getMyRentals, getRentalById, simulatePayment} from '../controllers/rentalController.ts'
import { authMiddleware } from '../middleware/authMiddleware.ts'
import { returnRental } from '../controllers/rentalController.ts'
import { adminMiddleware } from '../middleware/adminMiddleware.ts'
import { getAllRentals } from '../controllers/rentalController.ts'

const router = Router()

router.post('/', authMiddleware, createRental)
router.get('/my-rentals', authMiddleware, getMyRentals)
router.get('/admin/all', authMiddleware, adminMiddleware, getAllRentals)
router.get('/:id', authMiddleware, getRentalById)
router.post('/:id/payment', authMiddleware, simulatePayment)
router.put('/:id/return', authMiddleware, adminMiddleware, returnRental)


export default router