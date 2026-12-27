/// A part of the map, between two latitudes and two longitudes in degrees.
public struct MapRegion: Equatable, Sendable {
  public let latitudes: ClosedRange<Double>
  public let longitudes: ClosedRange<Double>

  /// The part of Lower Saxony and North Rhine-Westphalia in which all of the
  /// club's Waters lie, with some room around them.
  public static let club = MapRegion(latitudes: 52.0...52.8, longitudes: 7.3...8.7)

  func contains(_ place: Place) -> Bool {
    latitudes.contains(place.latitude) && longitudes.contains(place.longitude)
  }
}

extension MapRegion {
  /// Holds all of the places, with room around them for their pins and names,
  /// or is none where there is no place.
  init?(around places: [Place]) {
    guard let latitudes = Self.range(places.map(\.latitude)),
      let longitudes = Self.range(places.map(\.longitude))
    else { return nil }
    self.init(latitudes: latitudes, longitudes: longitudes)
  }

  /// From the lowest to the highest value, with a fifth of the way between them
  /// on both ends. That way is never shorter than a hundredth of a degree, which
  /// is about a kilometre, so that one place alone has room as well.
  private static func range(_ values: [Double]) -> ClosedRange<Double>? {
    guard let lowest = values.min(), let highest = values.max() else { return nil }
    let room = max(highest - lowest, 0.01) / 5
    return (lowest - room)...(highest + room)
  }
}
