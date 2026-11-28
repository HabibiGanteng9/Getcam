import cloudinary from '../config/cloudinary.ts'

const uploadImage = (file: Express.Multer.File): Promise<string> => {
    return new Promise((resolve, reject) => {
        cloudinary.uploader.upload_stream(
            {
                folder: 'getcam/products',
                resource_type: 'image'
            },
            (error, result) => {
    if (error) {
        console.error('UPLOAD DETAILS:', error)
        console.error('FULL ERROR:', JSON.stringify(error, null, 2))
        return reject(error)
    }

    if (!result) {
        return reject(new Error('Upload result kosong'))
    }

    resolve(result.secure_url)
}
        ).end(file.buffer)
    })
}

export default uploadImage