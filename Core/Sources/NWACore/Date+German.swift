import Foundation

extension Date {
  /// The day in Berlin, such as "24. Dezember 2026".
  var germanDay: String { formatted(.german(time: .omitted)) }

  /// The time in Berlin, such as "14:10".
  var germanTime: String { formatted(.german(date: .omitted)) }

  /// The day and the time in Berlin, such as "24. Dezember 2026 um 14:10".
  var germanDayAndTime: String { formatted(.german()) }
}

extension FormatStyle where Self == Date.FormatStyle {
  /// The app's text is German, whatever the phone's language is.
  fileprivate static func german(
    date: Date.FormatStyle.DateStyle = .long, time: Date.FormatStyle.TimeStyle = .shortened
  ) -> Date.FormatStyle {
    Date.FormatStyle(
      date: date, time: time, locale: .german, calendar: .berlin,
      timeZone: Calendar.berlin.timeZone)
  }
}
