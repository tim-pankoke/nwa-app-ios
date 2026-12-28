import Foundation

/// A flat map around a place, in metres: a point is that far east and that far
/// north of it. Over the length of a river, the globe is flat enough.
struct Plane {
  private static let metresPerDegree = 111_195.0

  let origin: Place
  /// Degrees of longitude are shorter than those of latitude.
  private let metresPerDegreeOfLongitude: Double

  init(around origin: Place) {
    self.origin = origin
    metresPerDegreeOfLongitude = Self.metresPerDegree * cos(origin.latitude * .pi / 180)
  }

  func point(_ place: Place) -> SIMD2<Double> {
    SIMD2(
      (place.longitude - origin.longitude) * metresPerDegreeOfLongitude,
      (place.latitude - origin.latitude) * Self.metresPerDegree)
  }

  func place(_ point: SIMD2<Double>) -> Place? {
    Place(
      latitude: origin.latitude + point.y / Self.metresPerDegree,
      longitude: origin.longitude + point.x / metresPerDegreeOfLongitude)
  }

  func course(through places: [Place]) -> Course { Course(points: places.map(point)) }
}

/// The course of a Line, or of a part of it, on a plane in metres.
struct Course {
  /// Each is more than a centimetre from the one before it, since the way between
  /// two points in the same place has no direction.
  let points: [SIMD2<Double>]

  init(points: [SIMD2<Double>]) {
    self.points = points.reduce(into: []) { points, point in
      if let last = points.last, (point - last).length < 0.01 { return }
      points.append(point)
    }
  }

  /// Where a course comes closest to a point.
  struct Nearest {
    /// How far it is from the point there.
    let distance: Double
    /// How far down the course it is, from its first point on.
    let position: Double
  }

  func nearest(to point: SIMD2<Double>) -> Nearest {
    var nearest = Nearest(distance: .infinity, position: 0)
    var position = 0.0
    for (start, end) in zip(points, points.dropFirst()) {
      let way = end - start
      let length = way.length
      let share = min(max(way.dot(point - start) / (length * length), 0), 1)
      let distance = (start + share * way - point).length
      if distance < nearest.distance {
        nearest = Nearest(distance: distance, position: position + share * length)
      }
      position += length
    }
    return nearest
  }

  /// The part between two positions on it.
  func part(from start: Double, to end: Double) -> Course {
    var points: [SIMD2<Double>] = []
    var position = 0.0
    for (from, to) in zip(self.points, self.points.dropFirst()) {
      let length = (to - from).length
      for cut in [start, end] where position <= cut && cut <= position + length {
        points.append(from + (cut - position) / length * (to - from))
      }
      position += length
      if start < position, position < end { points.append(to) }
    }
    return Course(points: points)
  }

  /// The course with as few points as it takes to stay within a tolerance in
  /// metres (Douglas and Peucker).
  func thinned(to tolerance: Double) -> Course {
    guard points.count > 2 else { return self }
    let chord = Course(points: [points[0], points[points.count - 1]])
    let farthest = points.indices.dropFirst().dropLast()
      .map { (index: $0, distance: chord.nearest(to: points[$0]).distance) }
      .max { $0.distance < $1.distance }!
    if farthest.distance <= tolerance { return chord }
    let upper = Course(points: Array(points[...farthest.index])).thinned(to: tolerance)
    let lower = Course(points: Array(points[farthest.index...])).thinned(to: tolerance)
    return Course(points: upper.points + lower.points)
  }

  /// A course beside it, at a distance in metres to the right or, where that is
  /// negative, to the left.
  func beside(at distance: Double) -> Course {
    let ways = zip(points, points.dropFirst()).map { Way(from: $0, to: $1) }
    var beside = [points[0] + distance * ways[0].toTheRight]
    for (before, after) in zip(ways, ways.dropFirst()) {
      beside += Self.corner(between: before, and: after, at: distance)
    }
    beside.append(points[points.count - 1] + distance * ways[ways.count - 1].toTheRight)
    // Inside a bend narrower than the distance, it would run back and forth
    // across the course.
    let clear = beside.filter { nearest(to: $0).distance > 0.99 * abs(distance) }
    return Course(points: clear.count > 1 ? clear : [beside[0], beside[beside.count - 1]])
  }

  /// A straight way between two points of a course that follow one another.
  private struct Way {
    let end: SIMD2<Double>
    let length: Double
    /// One metre along it.
    let ahead: SIMD2<Double>
    /// One metre to the right of it.
    var toTheRight: SIMD2<Double> { SIMD2(ahead.y, -ahead.x) }

    init(from start: SIMD2<Double>, to end: SIMD2<Double>) {
      self.end = end
      length = (end - start).length
      ahead = (end - start) / length
    }
  }

  /// The points of the course beside it at the corner between two ways.
  private static func corner(
    between before: Way, and after: Way, at distance: Double
  ) -> [SIMD2<Double>] {
    let turnsRight = before.toTheRight.dot(after.ahead) > 0
    let isInside = turnsRight == (distance > 0)
    // Its length is twice the cosine of half the angle of the turn, by which
    // it says how far from the corner the lines beside the two ways meet.
    let middle = before.toTheRight + after.toTheRight
    let square = middle.dot(middle)
    let isSharp = square < 2
    if isInside || !isSharp {
      let reach = abs(distance) * (max(4 - square, 0) / square).squareRoot()
      // Inside, they don't meet where one of the ways ends before.
      if isInside, reach > min(before.length, after.length) { return [] }
      return [before.end + distance * 2 / square * middle]
    }
    // Outside a sharp corner they meet too far out, so it goes around.
    let outwards = before.ahead - after.ahead
    return [
      before.end + distance * before.toTheRight,
      before.end + abs(distance) / outwards.length * outwards,
      before.end + distance * after.toTheRight,
    ]
  }

  /// How close it comes to another course.
  func distance(to other: Course) -> Double {
    let distances =
      points.map { other.nearest(to: $0).distance } + other.points.map { nearest(to: $0).distance }
    return distances.min() ?? .infinity
  }
}

extension SIMD2<Double> {
  var length: Double { dot(self).squareRoot() }

  func dot(_ other: Self) -> Double { (self * other).sum() }
}

/// The Lines of a Water as courses on one plane, which lies around its place.
struct WaterCourses {
  /// An end of a Stretch is at most this far off its Line, in metres.
  private static let toleranceOfAnEndInMetres = 10.0

  let plane: Plane
  /// One for each Line, in the document's order.
  let courses: [Course]

  init(of water: Water, along lines: [Line]) {
    let plane = Plane(around: water.place)
    self.plane = plane
    courses = lines.map { plane.course(through: $0.points) }
  }

  /// The square around all of them: its middle, and its width in metres, which is how
  /// far they reach from north to south or from east to west, whichever is farther.
  /// Without courses it is the Water's place.
  var square: (middle: SIMD2<Double>, width: Double) {
    let points = courses.flatMap(\.points)
    let (x, y) = (points.map(\.x), points.map(\.y))
    let start = SIMD2(x.min() ?? 0, y.min() ?? 0)
    let end = SIMD2(x.max() ?? 0, y.max() ?? 0)
    return ((start + end) / 2, (end - start).max())
  }

  /// The first course that both ends of a Stretch lie on, and the position of each
  /// end on it.
  func find(_ ends: Stretch.Ends) -> (course: Course, from: Double, to: Double)? {
    for course in courses {
      let (from, to) = (
        course.nearest(to: plane.point(ends.from)), course.nearest(to: plane.point(ends.to))
      )
      if max(from.distance, to.distance) <= Self.toleranceOfAnEndInMetres {
        return (course, from.position, to.position)
      }
    }
    return nil
  }
}
