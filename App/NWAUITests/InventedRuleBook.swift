import Foundation

/// The Rule book of the UI journeys, as the JSON a document holds. Every Water,
/// name and place in it is invented.
enum InventedRuleBook {
  /// A river whose left Bank is open from July to October, and its right one from
  /// May to September, with a weir where fishing is never allowed.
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
                  "approximateEnd": true
                },
                {
                  "name": "Musterwehr",
                  "description": "Von der Steinbrücke bis 50 m unterhalb des Wehrs."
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
      ]
    }
    """
    // XCUITest splits an argument of the app at its line breaks.
    .replacing("\n", with: " ")
}
