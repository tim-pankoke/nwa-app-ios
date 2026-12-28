import Foundation

/// The Rule book of the UI journeys, as the JSON a document holds. Every Water,
/// name and place in it is invented, and so are the values of its fish.
enum InventedRuleBook {
  /// Where the Depth map of its lake lies.
  static let depthMap = "https://www.example.com/tiefenkarte.jpg"

  /// It has two Waters:
  /// - a lake with a Predator Rule, a Size window and a daily limit of its own, with
  ///   notes on what its sources disagree about, and with a Depth map;
  /// - a river whose left Bank is open from July to October, in October by day only,
  ///   and its right one from May to September, with a weir where fishing is never
  ///   allowed. It runs north for 125 m with a bend to the west: too short for lines
  ///   at the scale the map opens with, and long enough for them at twice that scale.
  ///
  /// The lake is 100 m east of the river: the farther apart they are, the smaller
  /// the scale the map opens with.
  static let document = """
    {
      "format": 1,
      "version": 1,
      "ruleBooks": [
        {
          "season": 2027,
          "fish": {
            "species": [
              { "name": "Aal", "minimumSize": 45 },
              { "name": "Barsch", "minimumSize": 15, "noMinimumSizeAsBait": true, "dailyLimit": 12 },
              { "name": "Hecht", "closedSeason": { "from": "02-01", "to": "04-30" }, "minimumSize": 55, "dailyLimit": 1 },
              { "name": "Karausche", "closedSeason": { "from": "01-01", "to": "12-31" } },
              { "name": "Karpfen", "minimumSize": 35, "dailyLimit": 3 },
              { "name": "Schleie", "minimumSize": 25 },
              { "name": "Sonnenbarsch", "keeping": "required" },
              {
                "name": "Zander", "minimumSize": 40, "dailyLimit": 2,
                "inStates": {
                  "lower-saxony": { "closedSeason": { "from": "03-01", "to": "05-10" } },
                  "north-rhine-westphalia": { "closedSeason": { "from": "03-01", "to": "05-20" } }
                }
              }
            ],
            "sources": ["https://www.example.com/fische"]
          },
          "predatorRules": [
            {
              "text": "Kein Angeln auf Raubfische, keine Kunstköder und keine toten Köderfische.",
              "kind": "rods-and-bait",
              "periods": [{ "from": "02-10", "to": "05-10" }],
              "source": "https://www.example.com/regeln"
            }
          ],
          "waters": [
            {
              "number": 590,
              "name": "Mustersee",
              "kind": "still",
              "state": "lower-saxony",
              "place": { "latitude": 52.4, "longitude": 8.0015 },
              "page": "https://www.example.com/mustersee",
              "depthMap": "\(depthMap)",
              "rules": [
                {
                  "text": "Höchstens 2 Ruten.",
                  "kind": "rods-and-bait",
                  "source": "https://www.example.com/mustersee"
                }
              ],
              "predatorRules": [
                {
                  "text": "Kein Angeln auf Raubfische, keine Kunstköder und keine toten Köderfische.",
                  "kind": "rods-and-bait",
                  "periods": [{ "from": "02-10", "to": "05-12" }],
                  "source": "https://www.example.com/mustersee",
                  "note": "Auf dem Schild am See sind Kunstköder erlaubt. Die App folgt der strengeren Regel."
                }
              ],
              "fish": {
                "species": [
                  { "name": "Hecht", "maximumSize": 80 },
                  { "name": "Karpfen", "dailyLimit": 1 },
                  { "name": "Schleie", "keeping": "forbidden" }
                ],
                "sources": ["https://www.example.com/mustersee"],
                "note": "Auf dem Schild am See stehen noch 3 Karpfen pro Tag. Die App folgt der neueren Nachricht."
              }
            },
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
                  "periods": [{ "from": "10-01", "to": "10-31" }],
                  "atNight": true,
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
