import Foundation

/// The Rule book of the UI journeys, as the JSON a document holds. Every Water,
/// name and place in it is invented.
enum InventedRuleBook {
  /// A river whose left Bank is open from July to October, and its right one from
  /// May to September, with a weir where fishing is never allowed. It runs north for
  /// 125 m with a bend to the west: too short for lines at the scale the map opens
  /// with, and long enough for them at twice that scale.
  static let document = """
    {
      "format": 1,
      "version": 1,
      "ruleBooks": [
        {
          "season": 2027,
          "waters": [
            {
              "number": 190,
              "name": "Musterbach",
              "kind": "river",
              "state": "lower-saxony",
              "place": { "latitude": 52.4, "longitude": 8.0 },
              "page": "https://www.example.com/musterbach",
              "stretches": [
                {
                  "name": "Musterdorf bis Steinbrücke",
                  "description": "Von der Mühle in Musterdorf bis zur Steinbrücke.",
                  "banks": ["left", "right"],
                  "approximateEnd": true,
                  "from": { "latitude": 52.39945, "longitude": 8.0 },
                  "to": { "latitude": 52.4002, "longitude": 7.99985 }
                },
                {
                  "name": "Musterwehr",
                  "description": "Von der Steinbrücke bis 50 m unterhalb des Wehrs.",
                  "from": { "latitude": 52.4002, "longitude": 7.99985 },
                  "to": { "latitude": 52.40055, "longitude": 7.99955 }
                }
              ],
              "rules": [
                {
                  "text": "Angeln verboten.",
                  "kind": "ban",
                  "periods": [{ "from": "11-01", "to": "06-30" }],
                  "stretches": ["Musterdorf bis Steinbrücke"],
                  "banks": ["left"],
                  "source": "https://www.example.com/musterbach"
                },
                {
                  "text": "Angeln verboten.",
                  "kind": "ban",
                  "periods": [{ "from": "10-01", "to": "04-30" }],
                  "stretches": ["Musterdorf bis Steinbrücke"],
                  "banks": ["right"],
                  "source": "https://www.example.com/musterbach"
                },
                {
                  "text": "Angeln verboten.",
                  "kind": "ban",
                  "stretches": ["Musterwehr"],
                  "source": "https://www.example.com/musterbach"
                },
                {
                  "text": "Höchstens 2 Ruten.",
                  "kind": "rods-and-bait",
                  "source": "https://www.example.com/musterbach"
                }
              ]
            }
          ]
        }
      ],
      "openStreetMap": {
        "credit": "© OpenStreetMap contributors",
        "lines": [
          {
            "water": 190,
            "points": [
              [52.39945, 8.0], [52.4, 8.0], [52.4002, 7.99985], [52.40035, 7.9996],
              [52.40055, 7.99955]
            ]
          }
        ]
      }
    }
    """
    // XCUITest splits an argument of the app at its line breaks.
    .replacing("\n", with: " ")
}
