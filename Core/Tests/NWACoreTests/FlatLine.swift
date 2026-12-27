import Foundation
import NWACore

/// A line on the map as the tests measure it, in metres.
struct FlatLine {
  private let points: [SIMD2<Double>]

  init(_ line: DrawnLine) { self.init(line.points) }

  init(_ places: [Place]) { self.init(places.map { [$0.latitude, $0.longitude] }) }

  /// The points as latitude and longitude.
  init(_ points: [[Double]]) { self.points = points.map(Self.point) }

  /// The latitude and the longitude of the point 0, 0.
  private static let origin = [52.4, 8.0]
  /// How many metres a degree of longitude and one of latitude have there.
  private static let metresPerDegree = SIMD2(67_846.0, 111_195.0)

  /// How far east and how far north of 52.4, 8.0 a latitude and a longitude are.
  static func point(_ degrees: [Double]) -> SIMD2<Double> {
    SIMD2(degrees[1] - origin[1], degrees[0] - origin[0]) * metresPerDegree
  }

  static func point(_ place: Place) -> SIMD2<Double> { point([place.latitude, place.longitude]) }

  /// The latitude and the longitude of a point.
  static func degrees(_ point: SIMD2<Double>) -> [Double] {
    let way = point / metresPerDegree
    return [origin[0] + way.y, origin[1] + way.x]
  }

  var length: Double { ways.map { distance($0.0, $0.1) }.reduce(0, +) }

  /// Points along it, a hundredth of its length apart.
  var samples: [SIMD2<Double>] {
    let length = length
    return ways.flatMap { start, end in
      let count = max((distance(start, end) / length * 100).rounded(.up), 1)
      return stride(from: 0, through: count, by: 1).map { start + (end - start) * ($0 / count) }
    }
  }

  func distance(to other: FlatLine) -> Double {
    samples.map { other.distance(to: $0) }.min() ?? .infinity
  }

  func distance(to point: SIMD2<Double>) -> Double { nearest(to: point).distance }

  /// How far down the line it comes closest to a point.
  func position(of point: SIMD2<Double>) -> Double {
    let closest = nearest(to: point).way
    let before = ways.prefix { $0 != closest }.map { distance($0.0, $0.1) }.reduce(0, +)
    return before + distance(closest.0, Self.closestPoint(to: point, on: closest))
  }

  /// The left or the right Bank, whichever a point lies on, as seen along it.
  func bank(at point: SIMD2<Double>) -> Bank {
    let (start, end) = nearest(to: point).way
    let (way, there) = (end - start, point - start)
    return way.x * there.y - way.y * there.x > 0 ? .left : .right
  }

  private var ways: [(SIMD2<Double>, SIMD2<Double>)] {
    Array(zip(points, points.dropFirst()))
  }

  private func nearest(
    to point: SIMD2<Double>
  ) -> (distance: Double, way: (SIMD2<Double>, SIMD2<Double>)) {
    ways.map { (distance(Self.closestPoint(to: point, on: $0), point), $0) }
      .min { $0.distance < $1.distance }!
  }

  private static func closestPoint(
    to point: SIMD2<Double>, on way: (start: SIMD2<Double>, end: SIMD2<Double>)
  ) -> SIMD2<Double> {
    let ahead = way.end - way.start
    let share = min(max(((point - way.start) * ahead).sum() / (ahead * ahead).sum(), 0), 1)
    return way.start + ahead * share
  }

  private func distance(_ one: SIMD2<Double>, _ other: SIMD2<Double>) -> Double {
    let way = other - one
    return (way * way).sum().squareRoot()
  }
}
