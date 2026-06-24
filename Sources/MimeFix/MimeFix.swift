// MimeFix - re-derive a useful content type for uploaded documents.
//
// Many storage backends and upload paths hand back a content type of
// "application/octet-stream" (or nothing at all) for files they could not
// sniff. When that blob is later served to a browser, an octet-stream is
// treated as a download instead of being rendered inline, so a PDF that the
// user expects to preview ends up as a forced save dialog.
//
// MimeFix fixes that deterministically and offline. It re-derives the real
// content type from the file extension, and optionally confirms it from the
// leading "magic" bytes of the content. There is no network call and no
// platform dependency beyond the Swift standard library.

import Foundation

public enum MimeFix {

    /// Returned by `normalize`, describing what was decided and why.
    public struct Result: Equatable {
        /// The content type to use going forward.
        public let contentType: String
        /// True when MimeFix changed the caller-supplied content type.
        public let changed: Bool
        /// True when the result is safe to render inline in a browser
        /// (it is no longer an opaque octet-stream).
        public let renderableInline: Bool

        public init(contentType: String, changed: Bool, renderableInline: Bool) {
            self.contentType = contentType
            self.changed = changed
            self.renderableInline = renderableInline
        }
    }

    /// The generic "I could not tell" content type that we try to replace.
    public static let octetStream = "application/octet-stream"

    // MARK: - Public API

    /// Look up a content type purely from a filename or extension.
    ///
    /// Accepts a bare extension ("pdf", ".pdf") or a whole filename
    /// ("statement.PDF"). The comparison is case-insensitive. Returns `nil`
    /// when the extension is unknown.
    public static func contentType(forExtension nameOrExt: String) -> String? {
        let ext = extractExtension(from: nameOrExt)
        guard !ext.isEmpty else { return nil }
        return extensionTable[ext]
    }

    /// Sniff a content type from the leading bytes of the content.
    ///
    /// Recognizes a handful of unambiguous document and image signatures
    /// (PDF, PNG, JPEG, GIF, ZIP-based formats, etc.). Returns `nil` when the
    /// bytes do not match a known signature.
    public static func contentType(forMagicBytes bytes: [UInt8]) -> String? {
        for signature in signatures where signature.matches(bytes) {
            return signature.contentType
        }
        return nil
    }

    /// Re-derive a sensible content type for an uploaded file.
    ///
    /// - Parameters:
    ///   - reported: the content type the upload/storage layer gave you, if
    ///     any. Pass `nil` or an empty string when you have none.
    ///   - filename: the original filename or extension, used to recover the
    ///     type when `reported` is missing or generic.
    ///   - magicBytes: optional leading bytes of the content. When provided
    ///     and the extension is unknown or missing, they are used as a
    ///     fallback, and they are trusted over the extension when the two
    ///     disagree.
    ///
    /// The rule of thumb: a specific, trustworthy `reported` type is kept; a
    /// missing or octet-stream type is replaced by what the extension (or the
    /// bytes) say; and if nothing can be determined the value falls back to
    /// `application/octet-stream` so the caller always gets a valid type.
    public static func normalize(
        reported: String?,
        filename: String?,
        magicBytes: [UInt8]? = nil
    ) -> Result {
        let original = cleaned(reported)
        let reportedIsUseful = !original.isEmpty && !isGeneric(original)

        // Trust a specific, non-generic reported type. This avoids overriding
        // a server that actually knows the content type.
        if reportedIsUseful {
            return Result(
                contentType: original,
                changed: false,
                renderableInline: true
            )
        }

        // The reported type is missing or generic; try to do better.
        let fromBytes = magicBytes.flatMap { contentType(forMagicBytes: $0) }
        let fromName = filename.flatMap { contentType(forExtension: $0) }

        // Prefer the bytes when they disagree with the extension: a renamed
        // file should be served as what it actually is.
        let derived = fromBytes ?? fromName

        guard let resolved = derived else {
            // Nothing to go on. Hand back a valid generic type.
            let fallback = original.isEmpty ? octetStream : original
            return Result(
                contentType: fallback,
                changed: false,
                renderableInline: false
            )
        }

        return Result(
            contentType: resolved,
            changed: resolved.caseInsensitiveCompare(original) != .orderedSame,
            renderableInline: true
        )
    }

    // MARK: - Helpers

    /// True when a content type is the generic placeholder (and so worth
    /// trying to replace).
    public static func isGeneric(_ contentType: String) -> Bool {
        let value = cleaned(contentType)
        return value.isEmpty
            || value == octetStream
            || value == "application/binary"
            || value == "binary/octet-stream"
            || value == "*/*"
    }

    private static func cleaned(_ value: String?) -> String {
        guard let value else { return "" }
        // Drop any "; charset=..." parameters and normalize case/whitespace.
        let base = value.split(separator: ";").first.map(String.init) ?? value
        return base.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func extractExtension(from nameOrExt: String) -> String {
        let trimmed = nameOrExt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        // If it looks like a filename, take the part after the last dot.
        if let dot = trimmed.lastIndex(of: ".") {
            let after = trimmed[trimmed.index(after: dot)...]
            return after.lowercased()
        }
        return trimmed.lowercased()
    }
}
