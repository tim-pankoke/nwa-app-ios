import Foundation

/// The club's website, from which the app reads the News items.
enum ClubsWebsite {
  static let address = URL(string: "https://www.nwaev.de/")!

  /// The address of a page of it, by the names and values of its query.
  static func page(_ query: KeyValuePairs<String, String>) -> URL {
    address.appending(path: "index.php")
      .appending(queryItems: query.map { URLQueryItem(name: $0, value: $1) })
  }

  /// The address that a link or a picture in one of its pages names, or none
  /// where it lies elsewhere.
  static func address(of link: String) -> URL? {
    guard let target = URL(string: link, relativeTo: address)?.absoluteURL,
      target.scheme == address.scheme, target.host() == address.host()
    else { return nil }
    return target
  }
}
