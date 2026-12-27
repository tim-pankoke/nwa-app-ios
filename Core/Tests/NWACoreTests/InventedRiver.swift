import Foundation

/// The course of an invented river, as latitudes and longitudes.
enum InventedRiver {
  /// It runs north, turns east in a wide bend, makes a narrow loop to the south
  /// like a hairpin, and runs north again: 5.9 km in all.
  static let bending: [[Double]] = {
    var walk = Walk()
    walk.ahead(600)
    walk.turn(right: 90, radius: 200)
    walk.ahead(300)
    walk.turn(right: 90, radius: 30)
    walk.ahead(120)
    walk.turn(right: -180, radius: 30)
    walk.ahead(120)
    walk.turn(right: 90, radius: 30)
    walk.ahead(200)
    walk.turn(right: -90, radius: 100)
    walk.ahead(5000)
    return walk.points.map { [52.4 + $0.y / 111_195, 8 + $0.x / 67_846] }
  }()

  /// A way over a plane in metres, which starts to the north.
  private struct Walk {
    var points = [SIMD2(0.0, 0.0)]
    /// In degrees, clockwise from the north.
    private var heading = 0.0

    mutating func ahead(_ metres: Double) {
      let angle = heading * .pi / 180
      points.append(points.last! + metres * SIMD2(sin(angle), cos(angle)))
    }

    /// Turns by an angle in degrees, to the left where it is negative, in steps of
    /// 15 degrees.
    mutating func turn(right degrees: Double, radius: Double) {
      let step = degrees < 0 ? -15.0 : 15
      for _ in 0..<Int(degrees / step) {
        heading += step / 2
        ahead(2 * radius * sin(7.5 * .pi / 180))
        heading += step / 2
      }
    }
  }
}
