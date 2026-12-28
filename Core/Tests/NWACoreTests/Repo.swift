import Foundation

/// The repo that the tests are in, for those that check its files.
enum Repo {
  /// Its folder, from Core/Tests/NWACoreTests in it.
  static let folder = URL(filePath: #filePath).deletingLastPathComponent()
    .appending(path: "../../..").standardizedFileURL

  /// The Swift files of the app, in its target and in the package, by their paths in the
  /// repo.
  static func appSources() throws -> [String: String] {
    try swiftSources(of: ["App/NWA", "Core/Sources/NWACore"], in: folder)
  }

  /// The Swift files in these folders of the root, by their paths in it.
  static func swiftSources(of folders: [String], in root: URL) throws -> [String: String] {
    var sources: [String: String] = [:]
    for folder in folders {
      let folderPath = root.appending(path: folder).path(percentEncoded: false)
      // At every depth, as the build takes them in.
      for file in try FileManager.default.subpathsOfDirectory(atPath: folderPath)
      where file.hasSuffix(".swift") {
        let path = "\(folder)/\(file)"
        sources[path] = try String(contentsOf: root.appending(path: path), encoding: .utf8)
      }
    }
    return sources
  }
}
