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

extension MapRegion {
  /// How much wider it is than the river it is for, so that the river still is long
  /// enough on the narrowest iPhone for the map to draw its lines.
  private static let widthPerRiver = 1.25
  /// How wide it is in metres for a Water without lines: enough for the larger lakes,
  /// and for the ways to them.
  private static let widthWithoutLines = 2000.0

  /// The part of the map to go to for a Water along these Lines of it: around its place
  /// or the middle of the river, and as wide as the screen. It is half as high, so that it
  /// fits above the sheet of the Water, and the map shows as much more to the north and
  /// south as there is room for. It is none at the edge of the globe.
  init?(for water: Water, along lines: [Line]) {
    let courses = WaterCourses(of: water, along: lines)
    let square = courses.square
    let width = square.width > 0 ? Self.widthPerRiver * square.width : Self.widthWithoutLines
    let toTheCorner = SIMD2(width / 2, width / 4)
    guard let southWest = courses.plane.place(square.middle - toTheCorner),
      let northEast = courses.plane.place(square.middle + toTheCorner)
    else { return nil }
    self.init(
      latitudes: southWest.latitude...northEast.latitude,
      longitudes: southWest.longitude...northEast.longitude)
  }
}
