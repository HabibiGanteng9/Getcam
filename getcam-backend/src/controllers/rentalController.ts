import { type Request, type Response } from 'express'
import pool from '../config/database.ts'

export const createRental = async (req: Request, res: Response) => {
    const connection = await pool.getConnection()

    try {
        const userId = (req as any).user.id_user
        const { branch_id, tanggal_mulai, tanggal_selesai, products } = req.body

        if (
            !branch_id ||
            !tanggal_mulai ||
            !tanggal_selesai ||
            !Array.isArray(products) ||
            products.length === 0
        ) {
            return res.status(400).json({
                message: 'Data penyewaan belum lengkap'
            })
        }

        const isValidDate = (date: unknown): date is string => {
            if (
                typeof date !== 'string' ||
                !/^\d{4}-\d{2}-\d{2}$/.test(date)
            ) {
                return false
            }

            const parsedDate = new Date(`${date}T00:00:00.000Z`)

            return (
                !isNaN(parsedDate.getTime()) &&
                parsedDate.toISOString().slice(0, 10) === date
            )
        }

        if (
            !isValidDate(tanggal_mulai) ||
            !isValidDate(tanggal_selesai) ||
            tanggal_mulai > tanggal_selesai
        ) {
            return res.status(400).json({
                message: 'Tanggal penyewaan tidak valid'
            })
        }

        const branchId = Number(branch_id)

        if (!Number.isInteger(branchId) || branchId <= 0) {
            return res.status(400).json({
                message: 'ID cabang tidak valid'
            })
        }

        const rentalDays =
            Math.floor(
                (
                    new Date(`${tanggal_selesai}T00:00:00.000Z`).getTime() -
                    new Date(`${tanggal_mulai}T00:00:00.000Z`).getTime()
                ) / 86400000
            ) + 1

        const normalizedProducts = new Map<number, number>()

        for (const item of products) {
            const productId = Number(item.product_id)
            const quantity = Number(item.jumlah)

            if (
                !Number.isInteger(productId) || productId <= 0 ||
                !Number.isInteger(quantity) || quantity <= 0
            ) {
                return res.status(400).json({
                    message: 'Data produk atau jumlah tidak valid'
                })
            }

            normalizedProducts.set(
                productId,
                (normalizedProducts.get(productId) || 0) + quantity
            )
        }

        await connection.beginTransaction()

        const [branches]: any = await connection.execute(
            `SELECT id_branch
            FROM branches
            WHERE id_branch = ?
            AND status = 'active'`,
            [branchId]
        )

        if (branches.length === 0) {
            await connection.rollback()

            return res.status(404).json({
                message: 'Cabang tidak ditemukan atau tidak aktif'
            })
        }

        let totalHarga = 0
        const rentalItems: any[] = []

        for (const [productId, quantity] of normalizedProducts) {
            const [stocks]: any = await connection.execute(
                `SELECT
                    products.id_product,
                    products.nama_product,
                    products.harga_sewa,
                    product_stocks.stok,
                    COALESCE(
                        (
                            SELECT SUM(rental_details.jumlah)
                            FROM rental_details
                            JOIN rentals
                                ON rental_details.rental_id = rentals.id_rental
                            WHERE rental_details.product_id = products.id_product
                            AND rentals.branch_id = product_stocks.branch_id
                            AND rentals.status IN ('pending', 'paid', 'active')
                            AND rentals.tanggal_mulai <= ?
                            AND rentals.tanggal_selesai >= ?
                        ),
                        0
                    ) AS stok_disewa
                FROM products
                JOIN product_stocks
                    ON products.id_product = product_stocks.product_id
                WHERE products.id_product = ?
                AND product_stocks.branch_id = ?
                AND products.status = 'active'
                FOR UPDATE`,
                [tanggal_selesai, tanggal_mulai, productId, branchId]
            )

            if (stocks.length === 0) {
                await connection.rollback()

                return res.status(404).json({
                    message: `Produk ID ${productId} tidak ditemukan di cabang ini`
                })
            }

            const availableStock =
                Number(stocks[0].stok) - Number(stocks[0].stok_disewa)

            if (availableStock < quantity) {
                await connection.rollback()

                return res.status(400).json({
                    message: `Stok ${stocks[0].nama_product} tidak mencukupi`,
                    stok_tersedia: Math.max(availableStock, 0)
                })
            }

            const hargaPerHari = Number(stocks[0].harga_sewa)
            const subtotal = hargaPerHari * quantity * rentalDays

            totalHarga += subtotal

            rentalItems.push({
                productId,
                quantity,
                hargaPerHari,
                subtotal
            })
        }

        const [rentalResult]: any = await connection.execute(
            `INSERT INTO rentals (
                user_id,
                branch_id,
                tanggal_mulai,
                tanggal_selesai,
                total_harga,
                status
            ) VALUES (?, ?, ?, ?, ?, 'pending')`,
            [
                userId,
                branchId,
                tanggal_mulai,
                tanggal_selesai,
                totalHarga
            ]
        )

        const rentalId = rentalResult.insertId

        for (const item of rentalItems) {
            await connection.execute(
                `INSERT INTO rental_details (
                    rental_id,
                    product_id,
                    jumlah,
                    harga_per_hari,
                    subtotal
                ) VALUES (?, ?, ?, ?, ?)`,
                [
                    rentalId,
                    item.productId,
                    item.quantity,
                    item.hargaPerHari,
                    item.subtotal
                ]
            )
        }

        await connection.commit()

        return res.status(201).json({
            message: 'Penyewaan berhasil dibuat',
            rental: {
                id_rental: rentalId,
                branch_id: branchId,
                tanggal_mulai,
                tanggal_selesai,
                jumlah_hari: rentalDays,
                total_harga: totalHarga,
                status: 'pending',
                products: rentalItems
            }
        })

    } catch (error) {
        await connection.rollback()
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    } finally {
        connection.release()
    }
}

export const getMyRentals = async (req: Request, res: Response) => {
    try {
        const userId = (req as any).user.id_user

        const [rentals]: any = await pool.execute(
            `SELECT
                rentals.id_rental,
                branches.nama_cabang,
                rentals.tanggal_mulai,
                rentals.tanggal_selesai,
                rentals.tanggal_pengembalian,
                rentals.total_harga,
                rentals.denda,
                rentals.status,
                rentals.created_at
            FROM rentals
            JOIN branches
                ON rentals.branch_id = branches.id_branch
            WHERE rentals.user_id = ?
            ORDER BY rentals.created_at DESC`,
            [userId]
        )

        return res.status(200).json({
            message: 'Berhasil mengambil riwayat penyewaan',
            rentals
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

export const getRentalById = async (req: Request, res: Response) => {
    try {
        const userId = (req as any).user.id_user
        const rentalId = Number(req.params.id)

        if (!Number.isInteger(rentalId) || rentalId <= 0) {
            return res.status(400).json({
                message: 'ID rental tidak valid'
            })
        }

        const [rentals]: any = await pool.execute(
            `SELECT
                rentals.id_rental,
                branches.nama_cabang,
                branches.alamat AS alamat_cabang,
                rentals.tanggal_mulai,
                rentals.tanggal_selesai,
                rentals.tanggal_pengembalian,
                rentals.total_harga,
                rentals.denda,
                rentals.status,
                rentals.created_at
            FROM rentals
            JOIN branches
                ON rentals.branch_id = branches.id_branch
            WHERE rentals.id_rental = ?
            AND rentals.user_id = ?`,
            [rentalId, userId]
        )

        if (rentals.length === 0) {
            return res.status(404).json({
                message: 'Penyewaan tidak ditemukan'
            })
        }

        const [details]: any = await pool.execute(
            `SELECT
                rental_details.id_detail,
                products.id_product,
                products.nama_product,
                products.foto_product,
                rental_details.jumlah,
                rental_details.harga_per_hari,
                rental_details.subtotal
            FROM rental_details
            JOIN products
                ON rental_details.product_id = products.id_product
            WHERE rental_details.rental_id = ?`,
            [rentalId]
        )

        return res.status(200).json({
            message: 'Berhasil mengambil detail penyewaan',
            rental: rentals[0],
            products: details
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

export const simulatePayment = async (req: Request, res: Response) => {
    const connection = await pool.getConnection()

    try {
        const userId = (req as any).user.id_user
        const rentalId = Number(req.params.id)
        const { metode_pembayaran } = req.body

        if (!Number.isInteger(rentalId) || rentalId <= 0) {
            return res.status(400).json({
                message: 'ID rental tidak valid'
            })
        }

        const metodeValid = ['transfer', 'e-wallet', 'cash']

        if (!metodeValid.includes(metode_pembayaran)) {
            return res.status(400).json({
                message: 'Metode pembayaran tidak valid'
            })
        }

        await connection.beginTransaction()

        const [rentals]: any = await connection.execute(
            `SELECT id_rental, total_harga, status
            FROM rentals
            WHERE id_rental = ?
            AND user_id = ?
            FOR UPDATE`,
            [rentalId, userId]
        )

        if (rentals.length === 0) {
            await connection.rollback()

            return res.status(404).json({
                message: 'Penyewaan tidak ditemukan'
            })
        }

        if (rentals[0].status !== 'pending') {
            await connection.rollback()

            return res.status(400).json({
                message: 'Penyewaan tidak dapat dibayar'
            })
        }

        const jumlahBayar = rentals[0].total_harga

        await connection.execute(
            `INSERT INTO payments (
                rental_id,
                metode_pembayaran,
                jumlah_bayar,
                status,
                tanggal_pembayaran
            ) VALUES (?, ?, ?, 'success', NOW())`,
            [rentalId, metode_pembayaran, jumlahBayar]
        )

        await connection.execute(
            `UPDATE rentals
            SET status = 'paid'
            WHERE id_rental = ?`,
            [rentalId]
        )

        await connection.commit()

        return res.status(200).json({
            message: 'Pembayaran simulasi berhasil',
            payment: {
                rental_id: rentalId,
                metode_pembayaran,
                jumlah_bayar: jumlahBayar,
                status: 'success'
            },
            rental_status: 'paid'
        })

    } catch (error) {
        await connection.rollback()
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    } finally {
        connection.release()
    }
}

export const returnRental = async (req: Request, res: Response) => {
    const connection = await pool.getConnection()

    try {
        const rentalId = Number(req.params.id)

        if (!Number.isInteger(rentalId) || rentalId <= 0) {
            return res.status(400).json({
                message: 'ID rental tidak valid'
            })
        }

        await connection.beginTransaction()

        const [rentals]: any = await connection.execute(
            `SELECT
                id_rental,
                tanggal_selesai,
                status,
                DATEDIFF(CURDATE(), tanggal_selesai) AS hari_terlambat,
                (
                    SELECT COALESCE(SUM(jumlah), 0)
                    FROM rental_details
                    WHERE rental_id = rentals.id_rental
                ) AS total_barang
            FROM rentals
            WHERE id_rental = ?
            FOR UPDATE`,
            [rentalId]
        )

        if (rentals.length === 0) {
            await connection.rollback()

            return res.status(404).json({
                message: 'Penyewaan tidak ditemukan'
            })
        }

        const rental = rentals[0]

        if (!['paid', 'active'].includes(rental.status)) {
            await connection.rollback()

            return res.status(400).json({
                message: 'Penyewaan belum dibayar atau sudah dikembalikan'
            })
        }

        const hariTerlambat = Math.max(
            Number(rental.hari_terlambat),
            0
        )

        const totalBarang = Number(rental.total_barang)
        const dendaPerBarang = 50000

        const totalDenda =
            hariTerlambat * totalBarang * dendaPerBarang

        await connection.execute(
            `UPDATE rentals
            SET
                tanggal_pengembalian = CURDATE(),
                denda = ?,
                status = 'completed'
            WHERE id_rental = ?`,
            [totalDenda, rentalId]
        )

        await connection.commit()

        return res.status(200).json({
            message: 'Pengembalian barang berhasil',
            rental: {
                id_rental: rentalId,
                tanggal_pengembalian: new Date().toISOString().slice(0, 10),
                total_barang: totalBarang,
                hari_terlambat: hariTerlambat,
                denda_per_barang: dendaPerBarang,
                total_denda: totalDenda,
                status: 'completed'
            }
        })

    } catch (error) {
        await connection.rollback()
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    } finally {
        connection.release()
    }
}

export const getAllRentals = async (req: Request, res: Response) => {
    try {
        // `payments.rental_id` bersifat UNIQUE sehingga join ini tidak
        // menggandakan baris rental.
        const [rentals]: any = await pool.execute(
            `SELECT
                rentals.id_rental,
                users.username,
                users.email,
                branches.nama_cabang,
                rentals.tanggal_mulai,
                rentals.tanggal_selesai,
                rentals.tanggal_pengembalian,
                rentals.total_harga,
                rentals.denda,
                rentals.status,
                rentals.created_at,
                payments.metode_pembayaran,
                payments.jumlah_bayar,
                payments.status AS status_pembayaran,
                payments.tanggal_pembayaran
            FROM rentals
            JOIN users
                ON rentals.user_id = users.id_user
            JOIN branches
                ON rentals.branch_id = branches.id_branch
            LEFT JOIN payments
                ON payments.rental_id = rentals.id_rental
            ORDER BY rentals.created_at DESC`
        )

        return res.status(200).json({
            message: 'Berhasil mengambil semua data rental',
            rentals
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}

// Detail satu penyewaan untuk admin: data penyewa, rincian barang, dan
// pembayaran. Berbeda dari `GET /rentals/:id` yang hanya boleh diakses
// pemilik rental.
export const getRentalDetailAdmin = async (req: Request, res: Response) => {
    try {
        const rentalId = Number(req.params.id)

        if (!Number.isInteger(rentalId) || rentalId <= 0) {
            return res.status(400).json({
                message: 'ID rental tidak valid'
            })
        }

        const [rentals]: any = await pool.execute(
            `SELECT
                rentals.id_rental,
                rentals.user_id,
                users.username,
                users.email,
                users.no_hp,
                branches.id_branch,
                branches.nama_cabang,
                branches.alamat AS alamat_cabang,
                rentals.tanggal_mulai,
                rentals.tanggal_selesai,
                rentals.tanggal_pengembalian,
                rentals.total_harga,
                rentals.denda,
                rentals.status,
                rentals.created_at
            FROM rentals
            JOIN users
                ON rentals.user_id = users.id_user
            JOIN branches
                ON rentals.branch_id = branches.id_branch
            WHERE rentals.id_rental = ?`,
            [rentalId]
        )

        if (rentals.length === 0) {
            return res.status(404).json({
                message: 'Penyewaan tidak ditemukan'
            })
        }

        const [details]: any = await pool.execute(
            `SELECT
                rental_details.id_detail,
                products.id_product,
                products.nama_product,
                products.foto_product,
                rental_details.jumlah,
                rental_details.harga_per_hari,
                rental_details.subtotal
            FROM rental_details
            JOIN products
                ON rental_details.product_id = products.id_product
            WHERE rental_details.rental_id = ?
            ORDER BY rental_details.id_detail ASC`,
            [rentalId]
        )

        const [payments]: any = await pool.execute(
            `SELECT
                id_payment,
                metode_pembayaran,
                jumlah_bayar,
                status,
                tanggal_pembayaran
            FROM payments
            WHERE rental_id = ?`,
            [rentalId]
        )

        return res.status(200).json({
            message: 'Berhasil mengambil detail penyewaan',
            rental: rentals[0],
            details,
            payment: payments[0] ?? null
        })
    } catch (error) {
        console.error(error)

        return res.status(500).json({
            message: 'Terjadi kesalahan pada server'
        })
    }
}