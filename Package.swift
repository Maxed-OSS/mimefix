// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "MimeFix",
    products: [
        .library(name: "MimeFix", targets: ["MimeFix"]),
    ],
    targets: [
        .target(name: "MimeFix"),
        .testTarget(name: "MimeFixTests", dependencies: ["MimeFix"]),
    ]
)
