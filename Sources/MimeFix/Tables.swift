// Static lookup tables for MimeFix: extension -> content type, and a small set
// of byte signatures for the formats where sniffing is unambiguous and useful.

import Foundation

extension MimeFix {

    /// Extension (lowercased, no leading dot) to content type.
    ///
    /// Focused on the document, image, and data formats that actually flow
    /// through document-upload pipelines. It is intentionally not exhaustive:
    /// the goal is to recover inline-renderable types, not to be a full
    /// IANA mirror.
    static let extensionTable: [String: String] = [
        // Documents
        "pdf": "application/pdf",
        "doc": "application/msword",
        "docx": "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        "xls": "application/vnd.ms-excel",
        "xlsx": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        "ppt": "application/vnd.ms-powerpoint",
        "pptx": "application/vnd.openxmlformats-officedocument.presentationml.presentation",
        "rtf": "application/rtf",
        "odt": "application/vnd.oasis.opendocument.text",
        "ods": "application/vnd.oasis.opendocument.spreadsheet",

        // Plain text and data
        "txt": "text/plain",
        "csv": "text/csv",
        "tsv": "text/tab-separated-values",
        "json": "application/json",
        "xml": "application/xml",
        "yaml": "application/yaml",
        "yml": "application/yaml",
        "html": "text/html",
        "htm": "text/html",
        "md": "text/markdown",
        "ofx": "application/x-ofx",
        "qfx": "application/x-ofx",

        // Images
        "png": "image/png",
        "jpg": "image/jpeg",
        "jpeg": "image/jpeg",
        "gif": "image/gif",
        "webp": "image/webp",
        "bmp": "image/bmp",
        "tif": "image/tiff",
        "tiff": "image/tiff",
        "svg": "image/svg+xml",
        "heic": "image/heic",
        "heif": "image/heif",
        "ico": "image/x-icon",

        // Archives
        "zip": "application/zip",
        "gz": "application/gzip",
        "tar": "application/x-tar",
        "7z": "application/x-7z-compressed",

        // Media
        "mp3": "audio/mpeg",
        "wav": "audio/wav",
        "mp4": "video/mp4",
        "mov": "video/quicktime",
        "webm": "video/webm",
    ]

    /// A leading-byte signature. `offset` is where the magic bytes start
    /// (almost always 0). A match requires every byte in `magic` to equal the
    /// corresponding input byte.
    struct Signature {
        let contentType: String
        let offset: Int
        let magic: [UInt8]

        func matches(_ bytes: [UInt8]) -> Bool {
            guard bytes.count >= offset + magic.count else { return false }
            for (i, b) in magic.enumerated() where bytes[offset + i] != b {
                return false
            }
            return true
        }
    }

    /// Unambiguous content signatures, checked in order. Kept small and
    /// confident on purpose: each entry here is a format whose first bytes
    /// uniquely identify it.
    static let signatures: [Signature] = [
        // %PDF
        Signature(contentType: "application/pdf", offset: 0, magic: [0x25, 0x50, 0x44, 0x46]),
        // PNG
        Signature(contentType: "image/png", offset: 0, magic: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        // JPEG (FF D8 FF)
        Signature(contentType: "image/jpeg", offset: 0, magic: [0xFF, 0xD8, 0xFF]),
        // GIF87a / GIF89a
        Signature(contentType: "image/gif", offset: 0, magic: [0x47, 0x49, 0x46, 0x38]),
        // BMP
        Signature(contentType: "image/bmp", offset: 0, magic: [0x42, 0x4D]),
        // TIFF little-endian (II*\0) and big-endian (MM\0*)
        Signature(contentType: "image/tiff", offset: 0, magic: [0x49, 0x49, 0x2A, 0x00]),
        Signature(contentType: "image/tiff", offset: 0, magic: [0x4D, 0x4D, 0x00, 0x2A]),
        // gzip
        Signature(contentType: "application/gzip", offset: 0, magic: [0x1F, 0x8B]),
        // 7z
        Signature(contentType: "application/x-7z-compressed", offset: 0, magic: [0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C]),
        // ZIP (PK\x03\x04). Note: docx/xlsx/pptx are ZIP containers, so a bare
        // ZIP signature is reported as application/zip; the extension is the
        // better source for the specific Office type.
        Signature(contentType: "application/zip", offset: 0, magic: [0x50, 0x4B, 0x03, 0x04]),
    ]
}
