import Foundation
import NWACore

/// Rule books for the tests, as the JSON a document holds. Every Water, name
/// and place in them is invented.
enum InventedRuleBook {
  /// One Water of a document. Its defaults describe a valid still water.
  static func water(
    _ number: Int = 505, name: String = "Mustersee", kind: String = "still",
    state: String = "lower-saxony", latitude: Double = 52.4, longitude: Double = 8.0,
    page: String? = nil
  ) -> [String: Any] {
    let list = ["still": "still", "river": "fliess", "canal": "kanal"][kind] ?? kind
    return [
      "number": number, "name": name, "kind": kind, "state": state,
      "place": ["latitude": latitude, "longitude": longitude],
      "page": page
        ?? "https://www.nwaev.de/index.php?section=gew_einz&nr=\(number)&gewaess=\(list)",
    ]
  }

  /// A Water for each number of the club's list, with the one given in the place
  /// of its number's.
  static func clubsWaters(replacing replacement: [String: Any]? = nil) -> [[String: Any]] {
    ClubsList.kindByNumber.keys.sorted().map { number in
      if let replacement, replacement["number"] as? Int == number { return replacement }
      return water(number, name: "Muster \(number)", kind: ClubsList.kindByNumber[number]!.rawValue)
    }
  }

  /// A document with one Rule book per Season given.
  static func document(
    format: Int = 1, version: Int = 1, seasons: [Int: [[String: Any]]] = [2027: [water()]]
  ) throws -> Data {
    let ruleBooks = seasons.sorted { $0.key < $1.key }
      .map { ["season": $0.key, "waters": $0.value] as [String: Any] }
    return try JSONSerialization.data(
      withJSONObject: ["format": format, "version": version, "ruleBooks": ruleBooks])
  }
}
