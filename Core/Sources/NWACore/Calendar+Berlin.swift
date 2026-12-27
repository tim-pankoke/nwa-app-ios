import Foundation

extension Calendar {
  /// The calendar in which every date and hour of a Rule counts, whatever the
  /// phone's own time zone is. Its months and weekdays have their German names.
  public static let berlin = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
    calendar.locale = .german
    return calendar
  }()
}

extension Locale {
  /// The language of the app's texts, whatever the phone's own is.
  public static let german = Locale(identifier: "de_DE")
}
