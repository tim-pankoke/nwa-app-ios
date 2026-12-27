extension MapModel {
  /// What the search lists for a text.
  public struct SearchResults: Equatable, Sendable {
    /// The Waters found, as their pins have them: the one with exactly that number
    /// first, and the others in the document's order.
    public let waters: [WaterPin]
    /// What the list says where it is empty.
    public let hint: String?
  }

  /// Finds the Waters whose name has the text in it, and those whose number begins with
  /// it, also with the name after the number. These are all of them where there is no
  /// text.
  public func search(for text: String) -> SearchResults {
    let text = SearchedText(text)
    let found = pins.filter { text.isIn($0.name) || text.isAtTheStart(of: $0.title) }
    let exact = found.filter { text.isExactly(String($0.number)) }
    return SearchResults(
      waters: exact + found.filter { !exact.contains($0) },
      hint: found.isEmpty ? "Kein Gewässer gefunden" : nil)
  }
}

/// A text to search for, whatever its case, with "ß" or "ss", and with its umlauts
/// written in one of three ways, such as "Düte", "Dute" or "Duete".
private struct SearchedText {
  private static let withoutDots: [Character: String] = ["ä": "a", "ö": "o", "ü": "u"]
  private static let writtenOut: [Character: String] = ["ä": "ae", "ö": "oe", "ü": "ue"]

  private let text: String

  init(_ text: String) { self.text = text.withSingleSpaces }

  func isExactly(_ other: String) -> Bool { text == other }

  func isIn(_ other: String) -> Bool { matches(other) { $0.contains($1) } }

  func isAtTheStart(of other: String) -> Bool { matches(other) { $0.hasPrefix($1) } }

  /// Whether one text has the other as asked, in either spelling. An umlaut in the text
  /// to search for stands for the umlaut alone, and not for the letter without its dots.
  private func matches(_ other: String, _ has: (String, String) -> Bool) -> Bool {
    has(Self.spell(other, Self.withoutDots), Self.spell(text, [:]))
      || has(Self.spell(other, Self.writtenOut), Self.spell(text, Self.writtenOut))
  }

  private static func spell(_ text: String, _ umlauts: [Character: String]) -> String {
    text.lowercased().map { umlauts[$0] ?? ($0 == "ß" ? "ss" : String($0)) }.joined()
  }
}
