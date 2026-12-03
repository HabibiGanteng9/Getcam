
import mysql from 'mysql2/promise'
import 'dotenv/config'
import fs from 'fs'

const sslCa = process.env.DB_SSL_CA_BASE64
    ? Buffer.from(process.env.DB_SSL_CA_BASE64, 'base64').toString('utf8')
    : fs.readFileSync(process.env.DB_SSL_CA!, 'utf8')

const pool = mysql.createPool({
    host: process.env.DB_HOST,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    port: Number(process.env.DB_PORT) || 3306,

    ssl: {
        ca: sslCa
    },

    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
})

export default pool
