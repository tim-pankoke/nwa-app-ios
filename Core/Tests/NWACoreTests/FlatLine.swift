import Foundation
import NWACore

/// A line on the map as the tests measure it, in metres.
struct FlatLine {
  private let points: [SIMD2<Double>]

  init(_ line: DrawnLine) { self.init(line.points) }

  init(_ places: [Place]) { self.init(places.map { [$0.latitude, $0.longitude] }) }

  /// The points as latitude and longitude.
  init(_ points: [[Double]]) { self.points = points.map(Self.point) }

  static func point(_ degrees: [Double]) -> SIMD2<Double> {
    SIMD2((degrees[1] - 8) * 67_846, (degrees[0] - 52.4) * 111_195)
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
    ways.map { start, end in
      let way = end - start
      let share = min(max(((point - start) * way).sum() / (way * way).sum(), 0), 1)
      return (distance(start + way * share, point), (start, end))
    }
    .min { $0.distance < $1.distance }!
  }

  private func distance(_ one: SIMD2<Double>, _ other: SIMD2<Double>) -> Double {
    let way = other - one
    return (way * way).sum().squareRoot()
  }
}
