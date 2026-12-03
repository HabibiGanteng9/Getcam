
import mysql from 'mysql2/promise'
import 'dotenv/config'
import { resolveAivenCa } from './aivenCa.ts'

// `ssl.rejectUnauthorized` dan `ssl.verifyIdentity` dibiarkan aktif secara
// eksplisit: koneksi hanya boleh terjadi kalau rantai sertifikat terverifikasi
// ke CA Aiven DAN hostname di `DB_HOST` cocok dengan SAN sertifikat server.
const pool = mysql.createPool({
    host: process.env.DB_HOST,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    port: Number(process.env.DB_PORT) || 3306,

    ssl: {
        ca: resolveAivenCa(),
        rejectUnauthorized: true,
        verifyIdentity: true
    },

    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
})

export default pool
