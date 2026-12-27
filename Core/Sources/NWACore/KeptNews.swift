import CryptoKit
import Foundation

/// The club's list of News items, as it was at one time.
struct NewsList: Codable, Equatable, Sendable {
  let items: [NewsItem]
  let loadedAt: Date
}

/// What the app keeps of the news for use without a network: the last list, and
/// the pictures of its items that were loaded.
actor KeptNews {
  private static let listName = "list.json"

  /// The list as it was kept when the app started.
  nonisolated let listAtLaunch: NewsList?

  private let files: KeptFiles
  /// The names of the files that belong to the list's items.
  private var names: Set<String>

  init(in storage: URL) {
    files = KeptFiles(folder: "news", in: storage)
    // One that a version of the app with other News items has written is none.
    listAtLaunch = files.read(Self.listName)
      .flatMap { try? JSONDecoder().decode(NewsList.self, from: $0) }
    names = Self.names(for: listAtLaunch)
  }

  /// Keeps the list in the place of the one before, and deletes what belongs to
  /// none of its items. Where the phone has no room for it, the files stay as
  /// they are.
  func keep(_ list: NewsList) {
    names = Self.names(for: list)
    guard (try? files.write(JSONEncoder().encode(list), as: Self.listName)) != nil else { return }
    files.deleteAll(but: names.union([Self.listName]))
  }

  /// The picture with that address, or none where it is not kept.
  func picture(at address: URL) -> Data? { files.read(Self.name(for: address)) }

  /// Keeps the picture, unless its item has left the list since.
  func keep(_ picture: Data, from address: URL) {
    let name = Self.name(for: address)
    guard names.contains(name) else { return }
    try? files.write(picture, as: name)
  }

  private static func names(for list: NewsList?) -> Set<String> {
    Set((list?.items ?? []).compactMap(\.picture).map(name))
  }

  /// A name for the file of that address, which can hold what no name of a file
  /// may.
  private static func name(for address: URL) -> String {
    SHA256.hash(data: Data(address.absoluteString.utf8))
      .map { String(format: "%02x", $0) }.joined()
  }
}
