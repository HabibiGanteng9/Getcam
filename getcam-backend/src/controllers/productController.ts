import { type Request, type Response } from "express";
import pool from "../config/database.ts";
import uploadImage from "../utils/uploadImage.ts";

// Daftar seluruh produk lintas cabang untuk admin.
//
// Berbeda dengan `GET /products`, endpoint ini tidak memfilter status maupun
// stok, dan memakai LEFT JOIN sehingga produk yang belum punya baris
// `product_stocks` tetap muncul. Stok diagregasi per produk.
export const getAllProductsAdmin = async (req: Request, res: Response) => {
  try {
    const search = typeof req.query.q === "string" ? req.query.q.trim() : "";
    const categoryId = req.query.category_id
      ? Number(req.query.category_id)
      : null;

    if (
      categoryId !== null &&
      (!Number.isInteger(categoryId) || categoryId <= 0)
    ) {
      return res.status(400).json({
        message: "ID kategori tidak valid",
      });
    }

    let query = `
            SELECT
                products.id_product,
                products.nama_product,
                products.deskripsi,
                products.harga_sewa,
                products.foto_product,
                products.status,
                categories.id_category,
                categories.nama_category,
                COALESCE(SUM(product_stocks.stok), 0) AS total_stok,
                COUNT(product_stocks.id_stock) AS jumlah_cabang
            FROM products
            JOIN categories
                ON products.category_id = categories.id_category
            LEFT JOIN product_stocks
                ON products.id_product = product_stocks.product_id
            WHERE 1 = 1
        `;

    const params: (string | number)[] = [];

    if (categoryId !== null) {
      query += ` AND products.category_id = ?`;
      params.push(categoryId);
    }

    if (search) {
      query += ` AND products.nama_product LIKE ?`;
      params.push(`%${search}%`);
    }

    query += `
            GROUP BY
                products.id_product,
                products.nama_product,
                products.deskripsi,
                products.harga_sewa,
                products.foto_product,
                products.status,
                categories.id_category,
                categories.nama_category
            ORDER BY products.nama_product ASC
        `;

    const [products]: any = await pool.execute(query, params);

    return res.status(200).json({
      message: "Berhasil mengambil seluruh produk",
      products,
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({
      message: "Terjadi kesalahan pada server",
    });
  }
};

export const getProducts = async (req: Request, res: Response) => {
  try {
    const branchId = Number(req.query.branch_id);
    const categoryId = req.query.category_id
      ? Number(req.query.category_id)
      : null;

    const search = typeof req.query.q === "string" ? req.query.q.trim() : "";

    if (!Number.isInteger(branchId) || branchId <= 0) {
      return res.status(400).json({
        message: "ID cabang tidak valid",
      });
    }

    if (
      categoryId !== null &&
      (!Number.isInteger(categoryId) || categoryId <= 0)
    ) {
      return res.status(400).json({
        message: "ID kategori tidak valid",
      });
    }

    let query = `
            SELECT
                products.id_product,
                products.nama_product,
                products.deskripsi,
                products.harga_sewa,
                products.foto_product,
                categories.nama_category,
                product_stocks.stok
            FROM products
            JOIN categories
                ON products.category_id = categories.id_category
            JOIN product_stocks
                ON products.id_product = product_stocks.product_id
            WHERE product_stocks.branch_id = ?
            AND products.status = 'active'
            AND product_stocks.stok > 0
        `;

    const params: (string | number)[] = [branchId];

    if (categoryId !== null) {
      query += ` AND products.category_id = ?`;
      params.push(categoryId);
    }

    if (search) {
      query += ` AND products.nama_product LIKE ?`;
      params.push(`%${search}%`);
    }

    query += ` ORDER BY products.nama_product ASC`;

    const [products]: any = await pool.execute(query, params);

    return res.status(200).json({
      message: "Berhasil mengambil produk",
      products,
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({
      message: "Terjadi kesalahan pada server",
    });
  }
};

export const getProductById = async (req: Request, res: Response) => {
  try {
    const productId = Number(req.params.id);
    const branchId = Number(req.query.branch_id);

    if (!Number.isInteger(productId) || productId <= 0) {
      return res.status(400).json({
        message: "ID produk tidak valid",
      });
    }

    if (!Number.isInteger(branchId) || branchId <= 0) {
      return res.status(400).json({
        message: "ID cabang tidak valid",
      });
    }

    const [products]: any = await pool.execute(
      `SELECT
                products.id_product,
                products.nama_product,
                products.deskripsi,
                products.harga_sewa,
                products.foto_product,
                categories.nama_category,
                product_stocks.stok
            FROM products
            JOIN categories
                ON products.category_id = categories.id_category
            JOIN product_stocks
                ON products.id_product = product_stocks.product_id
            WHERE products.id_product = ?
            AND product_stocks.branch_id = ?
            AND products.status = 'active'`,
      [productId, branchId],
    );

    if (products.length === 0) {
      return res.status(404).json({
        message: "Produk tidak ditemukan di cabang ini",
      });
    }

    return res.status(200).json({
      message: "Berhasil mengambil detail produk",
      product: products[0],
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({
      message: "Terjadi kesalahan pada server",
    });
  }
};

export const checkProductAvailability = async (req: Request, res: Response) => {
  try {
    const productId = Number(req.params.id);
    const branchId = Number(req.query.branch_id);

    const tanggalMulai = req.query.tanggal_mulai;
    const tanggalSelesai = req.query.tanggal_selesai;

    if (
      !Number.isInteger(productId) ||
      productId <= 0 ||
      !Number.isInteger(branchId) ||
      branchId <= 0
    ) {
      return res.status(400).json({
        message: "ID produk atau cabang tidak valid",
      });
    }

    const isValidDate = (date: unknown): date is string => {
      if (typeof date !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
        return false;
      }

      const parsedDate = new Date(`${date}T00:00:00.000Z`);

      return (
        !isNaN(parsedDate.getTime()) &&
        parsedDate.toISOString().slice(0, 10) === date
      );
    };

    if (!isValidDate(tanggalMulai) || !isValidDate(tanggalSelesai)) {
      return res.status(400).json({
        message: "Format tanggal harus YYYY-MM-DD",
      });
    }

    if (tanggalMulai > tanggalSelesai) {
      return res.status(400).json({
        message: "Tanggal mulai tidak boleh melebihi tanggal selesai",
      });
    }

    const [products]: any = await pool.execute(
      `SELECT
                products.id_product,
                products.nama_product,
                products.harga_sewa,
                product_stocks.stok AS stok_total,
                COALESCE(rental_summary.stok_disewa, 0) AS stok_disewa,
                GREATEST(
                    product_stocks.stok - COALESCE(rental_summary.stok_disewa, 0),
                    0
                ) AS stok_tersedia
            FROM products
            JOIN product_stocks
                ON products.id_product = product_stocks.product_id
            LEFT JOIN (
                SELECT
                    rental_details.product_id,
                    rentals.branch_id,
                    SUM(rental_details.jumlah) AS stok_disewa
                FROM rental_details
                JOIN rentals
                    ON rental_details.rental_id = rentals.id_rental
                WHERE rentals.status IN ('pending', 'paid', 'active')
                AND rentals.tanggal_mulai <= ?
                AND rentals.tanggal_selesai >= ?
                GROUP BY
                    rental_details.product_id,
                    rentals.branch_id
            ) AS rental_summary
                ON rental_summary.product_id = products.id_product
                AND rental_summary.branch_id = product_stocks.branch_id
            WHERE products.id_product = ?
            AND product_stocks.branch_id = ?
            AND products.status = 'active'`,
      [tanggalSelesai, tanggalMulai, productId, branchId],
    );

    if (products.length === 0) {
      return res.status(404).json({
        message: "Produk tidak ditemukan di cabang ini",
      });
    }

    return res.status(200).json({
      message: "Berhasil mengecek ketersediaan produk",
      product: products[0],
    });
  } catch (error) {
    console.error(error);

    return res.status(500).json({
      message: "Terjadi kesalahan pada server",
    });
  }
};

export const createProduct = async (req: Request, res: Response) => {
  try {
    const { category_id, nama_product, deskripsi, harga_sewa, foto_product } =
      req.body;

    if (
      !category_id ||
      !nama_product ||
      harga_sewa === undefined ||
      !Number.isFinite(Number(harga_sewa)) ||
      Number(harga_sewa) <= 0
    ) {
      return res.status(400).json({
        message: "Data produk tidak valid",
      });
    }

    const [categories]: any = await pool.execute(
      `SELECT id_category FROM categories WHERE id_category = ?`,
      [category_id],
    );

    if (categories.length === 0) {
      return res.status(404).json({
        message: "Kategori tidak ditemukan",
      });
    }

    const [result]: any = await pool.execute(
      `INSERT INTO products (
                category_id,
                nama_product,
                deskripsi,
                harga_sewa,
                foto_product
            ) VALUES (?, ?, ?, ?, ?)`,
      [
        category_id,
        nama_product,
        deskripsi || null,
        harga_sewa,
        foto_product || null,
      ],
    );

    return res.status(201).json({
      message: "Produk berhasil ditambahkan",
      id_product: result.insertId,
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({
      message: "Terjadi kesalahan pada server",
    });
  }
};

export const updateProduct = async (req: Request, res: Response) => {
  try {
    const productId = Number(req.params.id);

    const {
      category_id,
      nama_product,
      deskripsi,
      harga_sewa,
      foto_product,
      status,
    } = req.body;

    if (!Number.isInteger(productId) || productId <= 0) {
      return res.status(400).json({
        message: "ID produk tidak valid",
      });
    }

    if (
      !category_id ||
      !nama_product ||
      harga_sewa === undefined ||
      !Number.isFinite(Number(harga_sewa)) ||
      Number(harga_sewa) <= 0 ||
      !["active", "inactive"].includes(status)
    ) {
      return res.status(400).json({
        message: "Data produk tidak valid",
      });
    }

    const [categories]: any = await pool.execute(
      `SELECT id_category FROM categories WHERE id_category = ?`,
      [category_id],
    );

    if (categories.length === 0) {
      return res.status(404).json({
        message: "Kategori tidak ditemukan",
      });
    }

    const [result]: any = await pool.execute(
      `UPDATE products
            SET
                category_id = ?,
                nama_product = ?,
                deskripsi = ?,
                harga_sewa = ?,
                foto_product = ?,
                status = ?
            WHERE id_product = ?`,
      [
        category_id,
        nama_product,
        deskripsi || null,
        harga_sewa,
        foto_product || null,
        status,
        productId,
      ],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: "Produk tidak ditemukan",
      });
    }

    return res.status(200).json({
      message: "Produk berhasil diperbarui",
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({
      message: "Terjadi kesalahan pada server",
    });
  }
};

export const deleteProduct = async (req: Request, res: Response) => {
  try {
    const productId = Number(req.params.id);

    if (!Number.isInteger(productId) || productId <= 0) {
      return res.status(400).json({
        message: "ID produk tidak valid",
      });
    }

    const [result]: any = await pool.execute(
      `UPDATE products
            SET status = 'inactive'
            WHERE id_product = ?
            AND status = 'active'`,
      [productId],
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: "Produk tidak ditemukan atau sudah dihapus",
      });
    }

    return res.status(200).json({
      message: "Produk berhasil dihapus",
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({
      message: "Terjadi kesalahan pada server",
    });
  }
};

export const uploadProductImage = async (req: Request, res: Response) => {
    try {
        if (!req.file) {
            return res.status(400).json({
                message: 'Pilih gambar terlebih dahulu'
            })
        }

        console.log('FILE INFO:', {
            originalname: req.file.originalname,
            mimetype: req.file.mimetype,
            size: req.file.size
        })

        const imageUrl = await uploadImage(req.file)

        return res.status(200).json({
            message: 'Foto produk berhasil diupload',
            foto_product: imageUrl
        })

    } catch (error: any) {
        console.error('CLOUDINARY ERROR:', error)

        return res.status(500).json({
            message: 'Gagal mengupload foto produk',
            error: error.message
        })
    }
}