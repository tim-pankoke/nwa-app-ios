import Foundation
import RegexBuilder

extension Date {
  /// A day as the club's pages write it, such as "24.12.2026". What it captures is
  /// the moment that the day begins in Berlin, or none where there is no such day.
  static var clubsDay: Regex<(Substring, Date?)> {
    Regex {
      Capture {
        /\d{1,2}\.\d{1,2}\.\d{4}/
      } transform: { day in
        let numbers = day.split(separator: ".").map { Int($0) }
        let date = DateComponents(
          calendar: .berlin, year: numbers[2], month: numbers[1], day: numbers[0])
        return date.isValidDate ? date.date : nil
      }
    }
  }

  /// The day in Berlin, such as "24. Dezember 2026".
  var germanDay: String { formatted(.german(time: .omitted)) }

  /// The day in Berlin with its weekday, such as "Samstag, 3. Juli 2027".
  var germanWeekdayAndDay: String { formatted(.german(date: .complete, time: .omitted)) }

  /// The day in Berlin with its weekday in short, such as "Sa., 3. Juli 2027".
  var germanShortWeekdayAndDay: String {
    formatted(.german(date: .omitted, time: .omitted).weekday().day().month(.wide).year())
  }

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
