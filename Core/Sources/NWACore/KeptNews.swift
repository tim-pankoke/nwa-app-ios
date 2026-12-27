import CryptoKit
import Foundation

/// The club's list of News items, as it was at one time.
struct NewsList: Codable, Equatable, Sendable {
  let items: [NewsItem]
  let loadedAt: Date
}

/// What the app keeps of the news for use without a network: the last list, the
/// pages of the Articles of its items that were opened, and the pictures of both
/// that were loaded.
actor KeptNews {
  private static let listName = "list.json"

  /// The list as it was kept when the app started.
  nonisolated let listAtLaunch: NewsList?

  private let files: KeptFiles
  /// The names of the files that belong to the list's items.
  private lazy var names = names(for: listAtLaunch)

  init(in storage: URL) {
    files = KeptFiles(folder: "news", in: storage)
    // One that a version of the app with other News items has written is none.
    listAtLaunch = files.read(Self.listName)
      .flatMap { try? JSONDecoder().decode(NewsList.self, from: $0) }
  }

  /// Keeps the list in the place of the one before, and deletes what belongs to
  /// none of its items. Where the phone has no room for it, the files stay as
  /// they are.
  func keep(_ list: NewsList) {
    names = names(for: list)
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

  /// The Article of the News item, or none where it is not kept.
  func article(of item: NewsItem) -> Article? {
    files.read(Self.name(for: item.original))
      .flatMap { try? ArticlePage.article(in: $0, of: item) }
  }

  /// Keeps the Article with its page, unless its item has left the list since.
  func keep(_ article: Article, page: Data, of item: NewsItem) {
    let name = Self.name(for: item.original)
    guard names.contains(name), (try? files.write(page, as: name)) != nil else { return }
    names.formUnion(article.pictures.map(Self.name))
  }

  private func names(for list: NewsList?) -> Set<String> {
    let addresses = (list?.items ?? []).flatMap { item in
      [item.original] + [item.picture].compactMap(\.self) + (article(of: item)?.pictures ?? [])
    }
    return Set(addresses.map(Self.name))
  }

  /// A name for the file of that address, which can hold what no name of a file
  /// may.
  private static func name(for address: URL) -> String {
    SHA256.hash(data: Data(address.absoluteString.utf8))
      .map { String(format: "%02x", $0) }.joined()
  }
}
