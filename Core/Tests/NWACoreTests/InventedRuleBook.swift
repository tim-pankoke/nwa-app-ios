import Foundation
import NWACore
import Testing

/// Rule books for the tests, as the JSON a document holds. Every Water, name
/// and place in them is invented.
enum InventedRuleBook {
  /// One Water of a document. Its defaults describe a valid still water without
  /// Stretches, whose Rules nobody has entered yet.
  static func water(
    _ number: Int = 505, name: String = "Mustersee", kind: String = "still",
    state: String = "lower-saxony", latitude: Double = 52.4, longitude: Double = 8.0,
    page: String? = nil, stretches: [[String: Any]]? = nil, rules: [[String: Any]]? = nil
  ) -> [String: Any] {
    let list = ["still": "still", "river": "fliess", "canal": "kanal"][kind] ?? kind
    var water: [String: Any] = [
      "number": number, "name": name, "kind": kind, "state": state,
      "place": ["latitude": latitude, "longitude": longitude],
      "page": page
        ?? "https://www.nwaev.de/index.php?section=gew_einz&nr=\(number)&gewaess=\(list)",
    ]
    water["stretches"] = stretches
    water["rules"] = rules
    return water
  }

  /// One Stretch of a Water. Its defaults describe one whose Banks have the same
  /// Rules, whose ends the sources name, and which lies on no Line. Its ends are
  /// given as latitude and longitude.
  static func stretch(
    _ name: String = "Obere Strecke", description: String = "Vom Wehr bis zur Steinbrücke.",
    banks: [String]? = nil, approximateEnd: Bool? = nil, from: [Double]? = nil,
    to: [Double]? = nil
  ) -> [String: Any] {
    var stretch: [String: Any] = ["name": name, "description": description]
    stretch["banks"] = banks
    stretch["approximateEnd"] = approximateEnd
    stretch["from"] = from.map(place)
    stretch["to"] = to.map(place)
    return stretch
  }

  private static func place(_ point: [Double]) -> [String: Any] {
    ["latitude": point[0], "longitude": point[1]]
  }

  /// The Line of a Water, with its points as latitude and longitude.
  static func line(of water: Int, _ points: [[Double]]) -> [String: Any] {
    ["water": water, "points": points]
  }

  /// One Rule of a Water, with its periods as pairs of days such as "02-15".
  /// Its defaults describe a ban that holds all year, by day and at night, at the
  /// whole Water.
  static func rule(
    _ kind: String = "ban", text: String = "Kein Angeln.", periods: [(String, String)]? = nil,
    weekdays: [String]? = nil, atNight: Bool? = nil, onSite: Bool? = nil,
    stretches: [String]? = nil, banks: [String]? = nil,
    source: String? = "https://www.example.com/regeln", note: String? = nil
  ) -> [String: Any] {
    var rule: [String: Any] = ["text": text, "kind": kind]
    rule["periods"] = periods?.map { ["from": $0.0, "to": $0.1] }
    rule["weekdays"] = weekdays
    rule["atNight"] = atNight
    rule["onSite"] = onSite
    rule["stretches"] = stretches
    rule["banks"] = banks
    rule["source"] = source
    rule["note"] = note
    return rule
  }

  /// A Water for each number of the club's list, with the one given in the place
  /// of its number's.
  static func clubsWaters(replacing replacement: [String: Any]? = nil) -> [[String: Any]] {
    ClubsList.kindByNumber.keys.sorted().map { number in
      if let replacement, replacement["number"] as? Int == number { return replacement }
      return water(number, name: "Muster \(number)", kind: ClubsList.kindByNumber[number]!.rawValue)
    }
  }

  /// The Rule book of the Season 2027 with these Waters.
  static func ruleBook(of waters: [[String: Any]]) throws -> RuleBook {
    try #require(try RuleBookDocument(data: document(seasons: [2027: waters])).ruleBooks.first)
  }

  /// A document with one Rule book per Season given, and with the Lines given.
  static func document(
    format: Int = 1, version: Int = 1, seasons: [Int: [[String: Any]]] = [2027: [water()]],
    lines: [[String: Any]]? = nil
  ) throws -> Data {
    let ruleBooks = seasons.sorted { $0.key < $1.key }
      .map { ["season": $0.key, "waters": $0.value] as [String: Any] }
    var document: [String: Any] = ["format": format, "version": version, "ruleBooks": ruleBooks]
    document["openStreetMap"] = lines.map { ["credit": "© Musterkarte", "lines": $0] }
    return try JSONSerialization.data(withJSONObject: document)
  }
}
