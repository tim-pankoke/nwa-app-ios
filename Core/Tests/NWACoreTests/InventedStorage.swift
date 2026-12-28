import Foundation

/// Folders for the app to store in, one for each test.
enum InventedStorage {
  /// A folder that is not there yet. It has a space in its path, as the app's own
  /// has one.
  static func folder() -> URL {
    .temporaryDirectory.appending(path: "Storage \(UUID().uuidString)")
  }

  /// The content of every file in the folder.
  static func files(in folder: URL) -> [Data] {
    contents(in: folder).compactMap { try? Data(contentsOf: $0) }
  }

  /// Gives every file in the folder the content made from its own.
  static func replaceFiles(in folder: URL, with content: (Data) -> Data) throws {
    for file in contents(in: folder) {
      if let data = try? Data(contentsOf: file) { try content(data).write(to: file) }
    }
  }

  /// The files and the folders in the folder, at every depth.
  private static func contents(in folder: URL) -> [URL] {
    let contents = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
    return contents?.allObjects as? [URL] ?? []
  }
}
