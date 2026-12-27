import Foundation

/// One entry of the club's news, as the club's list of them has it.
public struct NewsItem: Codable, Hashable, Identifiable, Sendable {
  /// The number of its Article on the club's website.
  public let id: Int
  public let title: String
  /// The moment its day begins in Berlin, or none where the list has no day.
  let day: Date?
  /// The first words of its Article, which may be none.
  public let excerpt: String
  /// The address of its picture on the club's website.
  public let picture: URL?

  /// Its day, such as "24. Dezember 2026".
  public var germanDay: String? { day?.germanDay }

  /// The address of the original, the page of its Article on the club's website.
  public var original: URL { ClubsWebsite.page(["section": "artikel", "id": String(id)]) }
}
