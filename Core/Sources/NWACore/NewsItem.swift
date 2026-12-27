import Foundation

/// One article of the club's news, as the club's list of them has it.
public struct NewsItem: Codable, Equatable, Identifiable, Sendable {
  /// The number of its article on the club's website.
  public let id: Int
  public let title: String
  /// The moment its day begins in Berlin, or none where the list has no day.
  let day: Date?
  /// The first words of its article, which may be none.
  public let excerpt: String
  /// The address of its picture on the club's website.
  public let picture: URL?

  /// Its day, such as "24. Dezember 2026".
  public var germanDay: String? { day?.germanDay }

  /// The address of its article on the club's website.
  public var article: URL { ClubsWebsite.page(["section": "artikel", "id": String(id)]) }
}
