import Foundation

/// The repo that the tests are in, for those that check its files.
enum Repo {
  /// Its folder, from Core/Tests/NWACoreTests in it.
  static let folder = URL(filePath: #filePath).deletingLastPathComponent()
    .appending(path: "../../..").standardizedFileURL

  /// The Swift files of the app, in its target and in the package, by their names.
  static func appSources() throws -> [String: String] {
    var sources: [String: String] = [:]
    for path in ["App/NWA", "Core/Sources/NWACore"] {
      let folder = folder.appending(path: path)
      let files = try FileManager.default.contentsOfDirectory(
        at: folder, includingPropertiesForKeys: nil)
      for file in files where file.pathExtension == "swift" {
        sources[file.lastPathComponent] = try String(contentsOf: file, encoding: .utf8)
      }
    }
    return sources
  }
}
