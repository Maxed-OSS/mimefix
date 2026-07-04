# MimeFix for agents

`MimeFix` is a Swift library that re-derives a useful content type for uploaded
documents. Storage backends often report `application/octet-stream` for files
they could not sniff; MimeFix recovers the real type deterministically from the
filename extension and, when provided, the leading magic bytes (bytes win over a
lying extension). Zero dependencies, no network. Library-only: no CLI.

## Swift API (canonical)

```swift
import MimeFix

let result = MimeFix.normalize(
    reported: "application/octet-stream",
    filename: "invoice.pdf",
    magicBytes: nil            // optional leading bytes
)
result.contentType             // "application/pdf"
result.changed                 // true when the reported type was replaced
result.renderableInline        // true when safe to serve inline

MimeFix.contentType(forExtension: "statement.CSV")           // "text/csv"
MimeFix.contentType(forMagicBytes: [0x25, 0x50, 0x44, 0x46]) // "application/pdf"
```

## Decision rules (deterministic)

1. A specific, trustworthy `reported` type is kept untouched (charset params
   ignored when judging).
2. Otherwise derive: magic bytes beat the extension; the extension is used when
   bytes are absent or unrecognized.
3. Nothing determinable: fall back to `application/octet-stream` with
   `renderableInline == false`. Callers always get a valid type and an honest
   signal; MimeFix never guesses beyond its tables.

Known caveat: ZIP-container Office formats (`.docx`, `.xlsx`, `.pptx`) share the
ZIP magic signature, so the extension is the better source there and
`normalize` uses it.

## Backs the MCP tool

None. [maxed-mcp](https://github.com/maxed-oss/maxed-mcp) fronts the suite's
data tools; MimeFix is upload-pipeline plumbing for apps (fixing the content
type before a document ever reaches a classifier or a browser).

## Build / test

`swift build`, `swift test` (Swift 5.7+).
