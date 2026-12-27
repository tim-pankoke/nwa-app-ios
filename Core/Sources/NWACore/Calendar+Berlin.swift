import Foundation

extension Calendar {
  /// The calendar in which every date and hour of a Rule counts, whatever the
  /// phone's own time zone is.
  static let berlin = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return calendar
  }()
}
