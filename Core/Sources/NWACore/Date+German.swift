import Foundation

extension Date {
  /// The day in Berlin, such as "24. Dezember 2026".
  var germanDay: String { formatted(.german(time: .omitted)) }

  /// The day and the time in Berlin, such as "24. Dezember 2026 um 14:10".
  var germanDayAndTime: String { formatted(.german(time: .shortened)) }
}

extension FormatStyle where Self == Date.FormatStyle {
  /// The app's text is German, whatever the phone's language is.
  fileprivate static func german(time: Date.FormatStyle.TimeStyle) -> Date.FormatStyle {
    Date.FormatStyle(
      date: .long, time: time, locale: Locale(identifier: "de_DE"), calendar: .berlin,
      timeZone: Calendar.berlin.timeZone)
  }
}
