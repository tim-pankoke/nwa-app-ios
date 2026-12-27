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

  /// What the Lines of a Water, which are the ones given, and the Stretches on them
  /// have wrong. Each Line is at the place of the Water or, as a side arm is, at a
  /// Line before it.
  static func linesFaults(in water: Water, lines: [Line]) -> [String] {
    let waterCourses = WaterCourses(of: water, along: lines)
    let place = waterCourses.plane.point(water.place)
    var faults: [String] = []
    var coursesAtTheWater: [Course] = []
    for (index, course) in waterCourses.courses.enumerated() {
      if course.nearest(to: place).distance <= reachOfAWater
        || coursesAtTheWater.contains(where: { $0.distance(to: course) <= reachOfAWater })
      {
        coursesAtTheWater.append(course)
      } else {
        faults.append("its Line \(index + 1) is away from it")
      }
    }
    for (index, stretch) in water.stretches.enumerated() {
      if let fault = fault(of: stretch, on: waterCourses) {
        faults.append("its Stretch \(index + 1) \(fault)")
      }
    }
    return faults
  }

  private static func fault(of stretch: Stretch, on waterCourses: WaterCourses) -> String? {
    guard let ends = stretch.ends else {
      return waterCourses.courses.isEmpty ? nil : "has no ends on a Line"
    }
    guard let (_, from, to) = waterCourses.find(ends) else {
      return "lies on none of its Lines"
    }
    return from < to ? nil : "does not run downstream"
  }
}
