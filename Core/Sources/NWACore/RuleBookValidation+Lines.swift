import Foundation

/// The check of the Lines, and of the Stretches on them.
extension RuleBookValidation {
  /// A Line comes at least this close to its Water, in metres. The place of a
  /// Water lies on it, but was not taken from the Line.
  private static let reachOfAWater = 50.0

  static func faults(in lines: [Line]) -> [String] {
    Set(lines.map(\.water)).subtracting(ClubsList.kindByNumber.keys).sorted()
      .map { "The document has a Line of \($0), which is no number of the club's list" }
  }

  /// What the Lines of a Water and the Stretches on them have wrong. Each Line is
  /// at the place of the Water or, as a side arm is, at a Line before it.
  static func linesFaults(in water: Water, lines: [Line]) -> [String] {
    let plane = Plane(around: water.place)
    let courses = lines.filter { $0.water == water.number }
      .map { plane.course(through: $0.points) }
    var faults: [String] = []
    var there: [Course] = []
    for (index, course) in courses.enumerated() {
      if course.nearest(to: plane.point(water.place)).distance <= reachOfAWater
        || there.contains(where: { $0.distance(to: course) <= reachOfAWater })
      {
        there.append(course)
      } else {
        faults.append("its Line \(index + 1) is away from it")
      }
    }
    for (index, stretch) in water.stretches.enumerated() {
      if let fault = fault(of: stretch, on: courses, plane: plane) {
        faults.append("its Stretch \(index + 1) \(fault)")
      }
    }
    return faults
  }

  private static func fault(of stretch: Stretch, on courses: [Course], plane: Plane) -> String? {
    guard let ends = stretch.ends else { return courses.isEmpty ? nil : "has no ends on a Line" }
    guard let (_, from, to) = courses.find(ends, on: plane) else {
      return "lies on none of its Lines"
    }
    return from < to ? nil : "does not run downstream"
  }
}
