import Foundation
import Testing

/// The search through the app's sources, on which the tests of what the app does with the
/// User's data rely.
@Suite("The app's sources in the repo")
struct RepoTests {
  @Test func theyIncludeThoseInFoldersWithinTheFolders() throws {
    let root = InventedStorage.folder()
    for path in ["App/One.swift", "App/Map/One.swift", "App/Map/Pins/Two.swift", "App/Map/a.json"] {
      let file = root.appending(path: path)
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data(path.utf8).write(to: file)
    }

    let sources = try Repo.swiftSources(of: ["App"], in: root)

    #expect(
      sources == [
        "App/One.swift": "App/One.swift", "App/Map/One.swift": "App/Map/One.swift",
        "App/Map/Pins/Two.swift": "App/Map/Pins/Two.swift",
      ])
  }

  @Test func aFolderWithoutSourcesHasNoneAndAMissingOneFails() throws {
    let root = InventedStorage.folder()
    try FileManager.default.createDirectory(
      at: root.appending(path: "App"), withIntermediateDirectories: true)

    #expect(try Repo.swiftSources(of: ["App"], in: root).isEmpty)
    #expect(throws: (any Error).self) { try Repo.swiftSources(of: ["Core"], in: root) }
  }
}
