import Foundation

// Addresses that Apple Maps opens, or its website where there is no such app.

extension Place {
  /// The way to it by car.
  var directions: URL {
    Self.appleMaps("directions", [("destination", coordinates), ("mode", "driving")])
  }

  /// The point on the map, at a pin with the name.
  func onTheMap(pinNamed name: String) -> URL {
    Self.appleMaps("", [("ll", coordinates), ("q", name)])
  }

  private var coordinates: String { "\(latitude),\(longitude)" }

  private static func appleMaps(_ path: String, _ values: [(name: String, value: String)]) -> URL {
    URL(string: "https://maps.apple.com/\(path)")!
      .appending(queryItems: values.map { URLQueryItem(name: $0.name, value: $0.value) })
  }
}
