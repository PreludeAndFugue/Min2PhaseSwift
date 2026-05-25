// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Min2Phase",
    products: [
        .library(name: "Min2Phase", targets: ["Min2Phase"])
    ],
    targets: [
        .target(name: "Min2Phase"),
        .testTarget(name: "Min2PhaseTests", dependencies: ["Min2Phase"])
    ]
)
