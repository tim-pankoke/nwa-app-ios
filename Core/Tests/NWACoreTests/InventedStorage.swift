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
    let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
    return (files?.allObjects as? [URL] ?? []).compactMap { try? Data(contentsOf: $0) }
  }
}
