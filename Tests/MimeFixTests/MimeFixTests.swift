import XCTest
@testable import MimeFix

final class MimeFixTests: XCTestCase {

    func testContentTypeFromExtensionAndFilename() {
        XCTAssertEqual(MimeFix.contentType(forExtension: "pdf"), "application/pdf")
        XCTAssertEqual(MimeFix.contentType(forExtension: ".pdf"), "application/pdf")
        XCTAssertEqual(MimeFix.contentType(forExtension: "statement.PDF"), "application/pdf")
        XCTAssertEqual(MimeFix.contentType(forExtension: "report.final.csv"), "text/csv")
        XCTAssertNil(MimeFix.contentType(forExtension: "no-extension"))
        XCTAssertNil(MimeFix.contentType(forExtension: ""))
    }

    func testContentTypeFromMagicBytes() {
        let pdf: [UInt8] = [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x37]
        XCTAssertEqual(MimeFix.contentType(forMagicBytes: pdf), "application/pdf")

        let png: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00]
        XCTAssertEqual(MimeFix.contentType(forMagicBytes: png), "image/png")

        let jpeg: [UInt8] = [0xFF, 0xD8, 0xFF, 0xE0]
        XCTAssertEqual(MimeFix.contentType(forMagicBytes: jpeg), "image/jpeg")

        XCTAssertNil(MimeFix.contentType(forMagicBytes: [0x00, 0x01, 0x02]))
        XCTAssertNil(MimeFix.contentType(forMagicBytes: []))
    }

    func testNormalizeReplacesOctetStreamUsingExtension() {
        let result = MimeFix.normalize(reported: "application/octet-stream", filename: "invoice.pdf")
        XCTAssertEqual(result.contentType, "application/pdf")
        XCTAssertTrue(result.changed)
        XCTAssertTrue(result.renderableInline)
    }

    func testNormalizeReplacesMissingReportedType() {
        let result = MimeFix.normalize(reported: nil, filename: "ledger.csv")
        XCTAssertEqual(result.contentType, "text/csv")
        XCTAssertTrue(result.changed)
        XCTAssertTrue(result.renderableInline)
    }

    func testNormalizeKeepsSpecificReportedType() {
        let result = MimeFix.normalize(reported: "image/png", filename: "anything.bin")
        XCTAssertEqual(result.contentType, "image/png")
        XCTAssertFalse(result.changed)
        XCTAssertTrue(result.renderableInline)
    }

    func testNormalizeStripsCharsetParameterWhenDeciding() {
        // A real reported type with a charset is still specific and kept.
        let result = MimeFix.normalize(reported: "text/html; charset=utf-8", filename: "page.bin")
        XCTAssertEqual(result.contentType, "text/html")
        XCTAssertFalse(result.changed)
    }

    func testNormalizePrefersMagicBytesOverExtensionOnConflict() {
        // A PNG that was uploaded with a misleading .pdf name. The bytes win.
        let png: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        let result = MimeFix.normalize(
            reported: "application/octet-stream",
            filename: "screenshot.pdf",
            magicBytes: png
        )
        XCTAssertEqual(result.contentType, "image/png")
        XCTAssertTrue(result.changed)
    }

    func testNormalizeFallsBackToOctetStreamWhenUnknown() {
        let result = MimeFix.normalize(reported: nil, filename: "mystery.unknownext")
        XCTAssertEqual(result.contentType, MimeFix.octetStream)
        XCTAssertFalse(result.changed)
        XCTAssertFalse(result.renderableInline)
    }

    func testIsGenericRecognizesPlaceholders() {
        XCTAssertTrue(MimeFix.isGeneric("application/octet-stream"))
        XCTAssertTrue(MimeFix.isGeneric("binary/octet-stream"))
        XCTAssertTrue(MimeFix.isGeneric("*/*"))
        XCTAssertTrue(MimeFix.isGeneric(""))
        XCTAssertFalse(MimeFix.isGeneric("application/pdf"))
    }
}
