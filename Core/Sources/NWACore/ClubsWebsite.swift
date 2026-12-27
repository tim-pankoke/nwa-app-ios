import Foundation

extension WebLink {
  /// The first page of the club's website.
  static let clubsWebsite = WebLink(title: "Website der NWA", address: ClubsWebsite.address)
}

/// The club's website, from which the app reads the News items and the Depth maps.
enum ClubsWebsite {
  static let address = URL(string: "https://www.nwaev.de/")!
  /// The hosts at which it answers, in small letters.
  private static let hosts: Set = ["nwaev.de", "www.nwaev.de"]

  /// Whether the address lies on it, at any of its hosts, in small letters or not.
  static func holds(_ address: URL) -> Bool {
    guard let host = address.host() else { return false }
    return hosts.contains(host.lowercased())
  }

  /// The address of a page of it, by the names and values of its query.
  static func page(_ query: KeyValuePairs<String, String>) -> URL {
    address.appending(path: "index.php")
      .appending(queryItems: query.map { URLQueryItem(name: $0, value: $1) })
  }

  /// The web page that a link in one of its pages leads to, there or elsewhere,
  /// or none where it leads to something else, such as an e-mail address or a
  /// place in the same page.
  static func webPage(of link: String) -> URL? {
    let link = link.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !link.isEmpty, !link.hasPrefix("#"),
      let target = URL(string: link, relativeTo: address)?.absoluteURL,
      var parts = URLComponents(url: target, resolvingAgainstBaseURL: false),
      let scheme = parts.scheme?.lowercased(), ["https", "http"].contains(scheme),
      parts.host?.isEmpty == false
    else { return nil }
    parts.scheme = scheme
    return parts.url
  }

  /// The address that a link or a picture in one of its pages names, or none
  /// where it lies elsewhere.
  static func address(of link: String) -> URL? {
    guard let target = webPage(of: link),
      target.scheme == address.scheme, target.host() == address.host()
    else { return nil }
    return target
  }

  /// The address of a picture of the news, by its `src`, or none where it is
  /// another one. The pages' others are their layout's.
  static func picture(at source: String) -> URL? {
    guard let address = address(of: source), address.lastPathComponent == "script_bild.php"
    else { return nil }
    return address
  }
}
