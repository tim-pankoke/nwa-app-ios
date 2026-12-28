// swift-tools-version: 6.2
import PackageDescription

// The app's logic, apart from the app target in App/, so that `swift test`
// checks it without a simulator (ADR 0002).
let package = Package(
  name: "NWACore",
  platforms: [.iOS(.v26), .macOS(.v26)],
  products: [
    .library(name: "NWACore", targets: ["NWACore"])
  ],
  targets: [
    .target(
      name: "NWACore",
      // The Rule book's document, which is part of the app (ADR 0003).
      resources: [.copy("Resources/rule-book.v1.json")],
      swiftSettings: [.treatAllWarnings(as: .error)]
    ),
    // The commands for the User's Check, make sheet-for-check and make enter-check.
    .executableTarget(
      name: "CheckTool",
      dependencies: ["NWACore"],
      swiftSettings: [.treatAllWarnings(as: .error)]
    ),
    .testTarget(
      name: "NWACoreTests",
      dependencies: ["NWACore"],
      swiftSettings: [.treatAllWarnings(as: .error)]
    ),
  ]
)
