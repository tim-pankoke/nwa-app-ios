import Foundation

/// A line on the map for a Part of a river, in the look of its Status: along the
/// river's course for a Stretch, and beside it for one of its Banks.
public struct DrawnLine: Equatable, Identifiable, Sendable {
  public let id: String
  /// The number of the Water, which a tap on the line opens.
  public let water: Int
  public let look: WaterPin.Look
  public let points: [Place]

  /// Whether its stroke is broken, which tells a closed one from the others
  /// without its colour.
  public var isDashed: Bool { look == .status(.closed) }
}

/// How many metres of the map a point of the screen shows, rounded up to the next
/// of the steps of which two double it. The lines depend on it, and are worked out
/// anew at each step only, not at each frame of a zoom.
struct MapScale: Equatable {
  let metresPerPoint: Double

  init(metresPerPoint: Double) {
    self.metresPerPoint = exp2((2 * log2(metresPerPoint)).rounded(.up) / 2)
  }
}

extension WaterAtMoment {
  /// A river has lines once it is this long or wide on the screen, in points:
  /// about half the width of an iPhone.
  private static let shortestRiver = 200.0

  /// What the map draws for the Water along these Lines of it, which is nothing
  /// where the river is too small on the screen.
  func drawnLines(along lines: [Line], at scale: MapScale) -> [DrawnLine] {
    let plane = Plane(around: water.place)
    let courses = lines.map { plane.course(through: $0.points) }
    guard courses.extent >= Self.shortestRiver * scale.metresPerPoint else { return [] }
    let drawn = partStatuses.flatMap { part, status in
      courses.courses(of: part.stretch, on: plane)
        // Points closer than a centimetre are one, which has no direction.
        .filter { $0.points.count > 1 }
        .map { (course: $0.drawn(for: part.bank, at: scale), look: WaterPin.Look(status)) }
    }
    return drawn.enumerated().map { index, line in
      DrawnLine(
        id: "\(water.number)-\(index)", water: water.number, look: line.look,
        points: line.course.points.compactMap(plane.place))
    }
  }
}

extension [Course] {
  /// How far they reach from north to south or from east to west, whichever is
  /// farther, in metres.
  fileprivate var extent: Double {
    let points = flatMap(\.points)
    let ranges = [points.map(\.x), points.map(\.y)].map { ($0.max() ?? 0) - ($0.min() ?? 0) }
    return ranges.max() ?? 0
  }

  /// Where a Stretch lies on them, or all of them where the Water has none.
  fileprivate func courses(of stretch: Stretch?, on plane: Plane) -> [Course] {
    guard let stretch else { return self }
    guard let (course, from, to) = stretch.ends.flatMap({ find($0, on: plane) }), from < to
    else { return [] }
    return [course.part(from: from, to: to)]
  }
}

extension Course {
  /// How far a line may cut the bends of the river, in points: too little to see.
  private static let tolerance = 0.5
  /// How far the line of a Bank lies from the middle of the river, in points.
  private static let distanceOfABank = 4.0
  /// The same in metres at the least, which is about where a bank is.
  private static let distanceOfABankInMetres = 5.0

  /// The course as the map shows it, or a line beside it for a Bank.
  fileprivate func drawn(for bank: Bank?, at scale: MapScale) -> Course {
    let course = thinned(to: Self.tolerance * scale.metresPerPoint)
    guard let bank else { return course }
    let distance = max(Self.distanceOfABank * scale.metresPerPoint, Self.distanceOfABankInMetres)
    let way = points[points.count - 1] - points[0]
    return course.beside(at: bank.isOnTheRight(along: way) ? distance : -distance)
  }
}

extension Bank {
  /// Whether it is the right one of a river that runs that way, given as metres to
  /// the east and to the north. A Bank named by the compass is the one that lies
  /// more in its direction than the other one.
  fileprivate func isOnTheRight(along way: SIMD2<Double>) -> Bool {
    switch self {
    case .left: false
    case .right: true
    case .north: way.x < 0
    case .south: !Bank.north.isOnTheRight(along: way)
    case .east: way.y > 0
    case .west: !Bank.east.isOnTheRight(along: way)
    }
  }
}
