/**
 * CA sertifikat Aiven MySQL untuk project GetCam.
 *
 * Kenapa isi sertifikat ditanam di sini, bukan dibaca dari file atau dari
 * environment variable?
 *
 * - `fs.readFileSync(process.env.DB_SSL_CA)` tidak andal di Vercel: bundler
 *   hanya menyalin file yang terdeteksi lewat analisis statis, sedangkan path
 *   yang berasal dari env var tidak terdeteksi. Hasilnya `ENOENT` saat cold
 *   start, atau fallback senyap ke trust store Node yang tidak mengenal CA
 *   Aiven sehingga muncul `self-signed certificate in certificate chain`.
 * - `DB_SSL_CA_BASE64` mudah rusak saat di-paste ke dashboard (terpotong,
 *   masih berbentuk PEM, escape `\n` literal, atau terbungkus tanda kutip).
 *   Semua bentuk rusak itu menghasilkan error SSL yang sama sehingga sulit
 *   dibedakan dari masalah lain.
 *
 * Sertifikat CA bersifat publik (bukan private key), jadi aman berada di repo.
 * Perbarui isinya bila project Aiven memutar CA-nya.
 */
export const AIVEN_PROJECT_CA = `-----BEGIN CERTIFICATE-----
MIIERDCCAqygAwIBAgIUXf159WsZeh1GxVmW2UM35j8vwDEwDQYJKoZIhvcNAQEM
BQAwOjE4MDYGA1UEAwwvYWVkMzlmYmItZTc1ZS00YTlmLTgxMjItZWZjOWFmODgx
MmIzIFByb2plY3QgQ0EwHhcNMjYxMDE5MDQwNzIzWhcNMzYxMDE2MDQwNzIzWjA6
MTgwNgYDVQQDDC9hZWQzOWZiYi1lNzVlLTRhOWYtODEyMi1lZmM5YWY4ODEyYjMg
UHJvamVjdCBDQTCCAaIwDQYJKoZIhvcNAQEBBQADggGPADCCAYoCggGBALAif9jy
86+CYOwJLBRr7EPORCBLZJAdRcg7EQMVkc4v2HyEaZmz+N3FywbnjW9gxzjte1TE
K+ocvT4eqZxIA/C/c0VtQ/3UuqPdOiCboJepFyazwqr0ceAZHhl32N/ylHP3JG97
FE65LhjGI0K8pq//Bo3Vi3KidT0RqdnFeiUKLkZWB5JN7aaUrsVYljIy9vgaiiZB
8uPPeEOFj2GlbVFvGXU87GIdqK3XnXIOjR3zqwwIbj7evwtY08RpQeEM3OmPJi9w
HZc9PZpH6uQUZwJOinW52uIInGT+jkGfvUqXwhT5yQfAXFdO3wlOTHSPP1+ADA/A
PffZR4YLoSUU26IXSbANND3c+QyOrHw+pD/xBc0NO1lGu+yA0nw1lUj9NnVSpIHw
bgojUZoS6BaovdxvdVmnTSvLNgqnmAkFl9IgKo0W/fIVxt8GdjBIrmohQntvT9R9
/TT/8uUpo7onEk8JlZfKBcAtKlVG4x62MsaGfEhKXYXajYyaZBOW3Kih3wIDAQAB
o0IwQDAdBgNVHQ4EFgQUN1QHsj7OmN2BODJryxGpC7lrPE4wEgYDVR0TAQH/BAgw
BgEB/wIBADALBgNVHQ8EBAMCAQYwDQYJKoZIhvcNAQEMBQADggGBADqk/eGNm9sY
cX/QWFSl0dMWiUao5w5yjjfpC9Xi3pmk7cd89hn9cp3w/QrabKXVC5m3WF3d60IC
eHLcQK5vaWL8+sYoVxyzwLfTEkE13AxTgZc4U5tBT4D0lvYuj/LcFiOxdHNU1RPR
ZStuDRGrNhv7n5vrTMZxGspfCnnOHCj6ShiRAxjrLdzXAn3yoVQfXv162x5yLTAB
1UeA4/vzXmKpwmWf+onurbqcOi6wu9AKlID3TMRPxcFa0Cf85vBC0E6AxVeL1riI
T8JolYu8out6OJjf69Cek+NCDTLZaipFP0e7OqhiYDuKhC96DWbUHWbhqfoefPO9
FNpi2DxHNmV1XD+nt/gis9C241p5TPGv/IUuw3A3eCxIgDB7hhNs5erNTIDS5LNa
WQQX+gfIUDfDEJGvRXtWHDbdudlSZBnlgFXi/ZQw0BA+m3KRpuqAOz9jYcmXB9nn
SrsR/Qz6q5MNjDHbmASiN1TcYY8wtFOgrOQUrjcsoH2NAXP5yoos+A==
-----END CERTIFICATE-----
`

import { X509Certificate } from 'node:crypto'

const PEM_BEGIN = '-----BEGIN CERTIFICATE-----'
const PEM_END = '-----END CERTIFICATE-----'

/**
 * Merapikan PEM yang berasal dari environment variable.
 *
 * Dashboard Vercel kadang menyimpan escape `\n` secara literal, atau membawa
 * `\r\n`. Keduanya membuat OpenSSL gagal mem-parse dan memunculkan error yang
 * menyesatkan.
 */
const normalisePem = (value: string): string => {
    const unified = value
        .replace(/\\r\\n/g, '\n')
        .replace(/\\n/g, '\n')
        .replace(/\r\n/g, '\n')
        .replace(/\r/g, '')
        .trim()

    return `${unified}\n`
}

const isCertificatePem = (value: string): boolean => {
    if (!value.includes(PEM_BEGIN) || !value.includes(PEM_END)) {
        return false
    }

    // Pemeriksaan substring saja tidak cukup: prefix `data:...;base64,` atau
    // baris terpotong masih mengandung kedua penanda tadi. Parsing memastikan
    // OpenSSL benar-benar menerima sertifikatnya.
    try {
        new X509Certificate(value)
        return true
    } catch {
        return false
    }
}

/**
 * Menentukan CA yang dipakai koneksi MySQL.
 *
 * Urutan: `DB_SSL_CA_BASE64` bila berisi PEM valid, lalu CA bawaan di atas.
 * Nilai env yang rusak tidak pernah dipakai diam-diam — dicatat sebagai
 * peringatan (tanpa mencetak isinya) lalu diganti CA bawaan, supaya koneksi
 * tetap aman dan tetap terverifikasi.
 */
export const resolveAivenCa = (): string => {
    const base64 = process.env.DB_SSL_CA_BASE64?.trim()

    if (base64) {
        const decoded = normalisePem(
            Buffer.from(base64, 'base64').toString('utf8')
        )

        if (isCertificatePem(decoded)) {
            return decoded
        }

        console.warn(
            'DB_SSL_CA_BASE64 tidak berisi sertifikat PEM yang valid; ' +
                'memakai CA bawaan aplikasi.'
        )
    }

    return AIVEN_PROJECT_CA
}
