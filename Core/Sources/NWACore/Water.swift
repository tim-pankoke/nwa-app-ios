import Foundation

/// One entry of the club's list, with its number and name.
public struct Water: Decodable, Equatable, Sendable {
  public let number: Int
  /// The name in the club's words.
  public let name: String
  public let kind: WaterKind
  /// The state its place lies in.
  public let state: FederalState
  public let place: Place
  /// The club's own page of the Water, always over HTTPS.
  public let page: URL

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    number = try content.decode(Int.self, forKey: .number)
    name = try content.decode(String.self, forKey: .name)
    kind = try content.decode(WaterKind.self, forKey: .kind)
    state = try content.decode(FederalState.self, forKey: .state)
    place = try content.decode(Place.self, forKey: .place)
    page = try content.decode(URL.self, forKey: .page)
    // Safari's view within the app crashes on an address of another kind.
    guard page.scheme == "https", page.host() != nil else {
      throw DecodingError.dataCorruptedError(
        forKey: .page, in: content, debugDescription: "\(number) \(name): no HTTPS address")
    }
  }

  private enum CodingKeys: CodingKey {
    case number, name, kind, state, place, page
  }
}

/// What the club's three lists tell apart.
public enum WaterKind: String, Decodable, Sendable {
  case still
  case river
  /// A Canal Water: the AVN makes its rules, not the club.
  case canal

  /// Whether the app can have Rules for a Water of this kind. It never has any
  /// for a Canal Water.
  var canHaveRules: Bool { self != .canal }

  /// The kind in the club's words.
  var name: String {
    switch self {
    case .still: "Stillgewässer"
    case .river: "Fließgewässer"
    case .canal: "Kanalstrecke"
    }
  }
}

/// The two states the club's Waters lie in.
public enum FederalState: String, Decodable, Sendable {
  case lowerSaxony = "lower-saxony"
  case northRhineWestphalia = "north-rhine-westphalia"
}

/// A point on the map, in degrees.
public struct Place: Decodable, Equatable, Sendable {
  public let latitude: Double
  public let longitude: Double

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    latitude = try content.decode(Double.self, forKey: .latitude)
    longitude = try content.decode(Double.self, forKey: .longitude)
    // MapKit crashes on a point off the globe.
    guard abs(latitude) <= 90, abs(longitude) <= 180 else {
      throw DecodingError.dataCorrupted(
        .init(codingPath: content.codingPath, debugDescription: "a point off the globe"))
    }
  }

  private enum CodingKeys: CodingKey {
    case latitude, longitude
  }
}
