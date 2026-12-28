import CryptoKit
import Foundation

/// The files the app keeps in one folder of its storage. What it keeps can be
/// loaded again, or chosen or confirmed again with one tap, so the folder stays out of
/// the phone's backup.
struct KeptFiles: Sendable {
  private let folder: URL

  init(folder: String, in storage: URL) {
    self.folder = storage.appending(path: folder, directoryHint: .isDirectory)
  }

  /// A name for the file of what lies at that address, which can hold what no name of a
  /// file may.
  static func name(for address: URL) -> String {
    SHA256.hash(data: Data(address.absoluteString.utf8))
      .map { String(format: "%02x", $0) }.joined()
  }

  /// The content of the file, or none where there is no such file.
  func read(_ name: String) -> Data? {
    try? Data(contentsOf: folder.appending(path: name))
  }

  /// Writes the file as a whole or not at all.
  func write(_ data: Data, as name: String) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var folder = folder
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try folder.setResourceValues(values)
    try data.write(to: folder.appending(path: name), options: .atomic)
  }

  /// Deletes every file but those with these names.
  func deleteAll(but names: Set<String>) {
    let path = folder.path(percentEncoded: false)
    let files = try? FileManager.default.contentsOfDirectory(atPath: path)
    for name in files ?? [] where !names.contains(name) {
      try? FileManager.default.removeItem(at: folder.appending(path: name))
    }
  }
}
