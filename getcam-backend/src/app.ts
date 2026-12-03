import express from 'express'
import cors from 'cors'
import { fileURLToPath } from 'node:url'
import { dirname, join } from 'node:path'
import authRoutes from './routes/authRoutes.ts'
import { authMiddleware } from './middleware/authMiddleware.ts'
import userRoutes from './routes/userRoutes.ts'
import branchRoutes from './routes/branchRoutes.ts'
import productRoutes from './routes/productRoutes.ts'
import categoryRoutes from './routes/categoryRoutes.ts'
import rentalRoutes from './routes/rentalRoutes.ts'
import { returnRental } from './controllers/rentalController.ts'
import stockRoutes from './routes/stockRoutes.ts'


const app = express()

// Folder public/ menyimpan gambar produk lokal (hasil placeholder maupun
// foto asli). Disajikan tanpa autentikasi karena `Image.network` di Flutter
// tidak mengirim header Authorization.
const publicDir = join(dirname(fileURLToPath(import.meta.url)), '..', 'public')

app.use(cors())
app.use(express.json())
app.use('/uploads', express.static(join(publicDir, 'uploads'), { maxAge: '7d' }))

app.get('/', (req, res) => {
    res.json({
        message: 'GetCam API is running!'
    })
})
app.get('/api/auth/profile', authMiddleware, (req, res) => {
    res.json({
        message: 'Berhasil mengakses profile',
        user: (req as any).user
    })
})
app.use('/api/branches', branchRoutes)
app.use('/api/users', userRoutes)
app.use('/api/auth', authRoutes)
app.use('/api/categories', categoryRoutes)
app.use('/api/products', productRoutes)
app.use('/api/rentals', rentalRoutes)
app.use('/api/stocks', stockRoutes)

export default app