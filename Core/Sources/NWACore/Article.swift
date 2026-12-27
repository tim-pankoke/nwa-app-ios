import Foundation

/// The Article of a News item, as the app shows it.
public struct Article: Equatable, Sendable {
  /// What stands below the title and the date, each on lines of its own.
  public enum Part: Equatable, Sendable {
    /// Text, with its bold and italic words and its links.
    case paragraph(AttributedString)
    /// Who wrote the text, or what a picture shows.
    case smallPrint(AttributedString)
    /// The address of a picture on the club's website.
    case picture(URL)
  }

  public let title: String
  /// The moment its day begins in Berlin, or none where it has no day.
  let day: Date?
  /// In the order of the page.
  public let parts: [Part]

  /// Its day, such as "24. Dezember 2026".
  public var germanDay: String? { day?.germanDay }

  /// The addresses of its pictures.
  var pictures: [URL] {
    parts.compactMap { if case .picture(let address) = $0 { address } else { nil } }
  }
}
