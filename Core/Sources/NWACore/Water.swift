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
  /// The parts it is made up of, in the document's order, which for a river runs
  /// downstream: empty where every Rule holds for the whole Water.
  public let stretches: [Stretch]
  /// The Water's own Rules, in the document's order: empty where it has none,
  /// and nil where nobody has entered them yet.
  public let rules: [Rule]?

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    number = try content.decode(Int.self, forKey: .number)
    name = try content.decode(String.self, forKey: .name)
    kind = try content.decode(WaterKind.self, forKey: .kind)
    state = try content.decode(FederalState.self, forKey: .state)
    place = try content.decode(Place.self, forKey: .place)
    do {
      page = try content.decodeWebAddress(forKey: .page)
      stretches = try content.decodeIfPresent([Stretch].self, forKey: .stretches) ?? []
      rules = try content.decodeIfPresent([Rule].self, forKey: .rules)
    } catch {
      // The error alone names a Water by its place in the document.
      throw DecodingError.dataCorrupted(
        .init(codingPath: content.codingPath, debugDescription: "\(number) \(name): \(error)"))
    }
  }

  private enum CodingKeys: CodingKey {
    case number, name, kind, state, place, page, stretches, rules
  }
}

extension KeyedDecodingContainer {
  /// Decodes the address of a web page. Safari's view within the app crashes on
  /// one that is not over HTTPS.
  func decodeWebAddress(forKey key: Key) throws -> URL {
    let address = try decode(URL.self, forKey: key)
    guard address.scheme == "https", address.host() != nil else {
      throw DecodingError.dataCorruptedError(
        forKey: key, in: self, debugDescription: "\(address) is no HTTPS address")
    }
    return address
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

  /// It is none off the globe, where MapKit crashes.
  public init?(latitude: Double, longitude: Double) {
    guard abs(latitude) <= 90, abs(longitude) <= 180 else { return nil }
    self.latitude = latitude
    self.longitude = longitude
  }

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    let latitude = try content.decode(Double.self, forKey: .latitude)
    let longitude = try content.decode(Double.self, forKey: .longitude)
    guard let place = Place(latitude: latitude, longitude: longitude) else {
      throw DecodingError.dataCorrupted(
        .init(codingPath: content.codingPath, debugDescription: "a point off the globe"))
    }
    self = place
  }

  private enum CodingKeys: CodingKey {
    case latitude, longitude
  }
}
