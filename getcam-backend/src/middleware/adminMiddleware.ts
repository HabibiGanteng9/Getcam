import { type Request, type Response, type NextFunction } from 'express'

export const adminMiddleware = (
    req: Request,
    res: Response,
    next: NextFunction
) => {
    const user = (req as any).user

    if (!user) {
        return res.status(401).json({
            message: 'Silakan login terlebih dahulu'
        })
    }

    if (user.role !== 'admin') {
        return res.status(403).json({
            message: 'Akses ditolak. Khusus admin.'
        })
    }

    next()
}