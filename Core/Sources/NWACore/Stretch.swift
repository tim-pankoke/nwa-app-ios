import Foundation

/// A part of a Water: of a river between two points, or a marked part of a lake.
/// The Stretches of a Water make up the whole of it, so the ones without Rules
/// of their own are among them. What the Permit doesn't cover is in none.
public struct Stretch: Decodable, Equatable, Sendable {
  /// Its German name, by which the Rules name it. No other Stretch of the Water
  /// has the same.
  public let name: String
  /// From where to where it goes, in German.
  public let description: String
  /// The Banks it is made up of, each of which has a Status of its own. It is
  /// none where both have the same Rules, and a single one where the other is not a
  /// part of the Stretch.
  public let banks: [Bank]
  /// Whether the sources leave open where exactly one of its ends is.
  public let hasApproximateEnd: Bool
  /// Where it lies on a Line of its Water. It is none where the Water has no
  /// Line.
  public let ends: Ends?

  /// The two points between which a Stretch lies on a Line, the upper one first.
  public struct Ends: Equatable, Sendable {
    public let from: Place
    public let to: Place
  }

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    name = try content.decode(String.self, forKey: .name)
    description = try content.decode(String.self, forKey: .description)
    let banks = try content.decodeIfPresent(Set<Bank>.self, forKey: .banks) ?? []
    self.banks = Bank.allCases.filter(banks.contains)
    hasApproximateEnd = try content.decodeIfPresent(Bool.self, forKey: .approximateEnd) ?? false
    ends =
      content.contains(.from) || content.contains(.to)
      ? Ends(
        from: try content.decode(Place.self, forKey: .from),
        to: try content.decode(Place.self, forKey: .to)) : nil
  }

  private enum CodingKeys: CodingKey {
    case name, description, banks, approximateEnd, from, to
  }
}

/// One side of a river.
public enum Bank: String, Decodable, CaseIterable, Sendable {
  /// As seen downstream.
  case left, right
  /// By the compass, where the club names it so.
  case north, east, south, west

  /// Its name in the middle of a sentence, such as "linkes Ufer".
  var name: String {
    switch self {
    case .left: "linkes Ufer"
    case .right: "rechtes Ufer"
    case .north: "Nordufer"
    case .east: "Ostufer"
    case .south: "Südufer"
    case .west: "Westufer"
    }
  }
}
