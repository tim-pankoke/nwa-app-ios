import Foundation

/// When the sun rises and sets on a day, as calendars print it: for a place on
/// flat ground, and to the whole minute.
///
/// The formulas are those for low precision in the Astronomical Almanac, which
/// place the sun to 0.01 degrees until 2050. They need a place where the sun
/// rises and sets on that day, as it does all year in the club's region.
struct Sun {
  let sunrise: Date
  let sunset: Date

  init(on day: Day, at place: Place) {
    // The date in UTC is the same then, unlike at midnight in Berlin.
    let middayInBerlin = day.start.addingTimeInterval(12 * 3600)
    let daysInUTC = (middayInBerlin.timeIntervalSince1970 / 86400).rounded(.down)
    let noonInUTC = Date(timeIntervalSince1970: daysInUTC * 86400 + 12 * 3600)
    sunrise = Self.crossing(of: place, from: noonInUTC, direction: -1)
    sunset = Self.crossing(of: place, from: noonInUTC, direction: 1)
  }

  /// When the upper edge of the sun crosses the horizon of the place, before
  /// (-1) or after (1) its noon on the date on which it is noon in UTC.
  private static func crossing(of place: Place, from noon: Date, direction: Double) -> Date {
    var crossing = noon
    // The sun moves on between noon and the horizon, so the second round takes
    // where it stands at the time that the first one found. A third would change
    // no second.
    for _ in 1...2 {
      let sun = position(at: crossing)
      let latitude = radians(place.latitude)
      // The centre of the sun is then 50 minutes of arc below the horizon: 16
      // for its radius, and 34 since the air bends its light.
      let cosine =
        (sin(radians(-50.0 / 60)) - sin(latitude) * sin(sun.declination))
        / (cos(latitude) * cos(sun.declination))
      // The earth turns by a degree in 240 seconds.
      let degreesFromNoon =
        direction * degrees(acos(cosine)) - place.longitude - sun.equationOfTime
      crossing = noon.addingTimeInterval(degreesFromNoon * 240)
    }
    let minutes = (crossing.timeIntervalSince1970 / 60).rounded()
    return Date(timeIntervalSince1970: minutes * 60)
  }

  /// How far the sun is north of the equator, in radians, and how far it is
  /// ahead of the clock, in degrees of the earth's turn.
  private static func position(at moment: Date) -> (declination: Double, equationOfTime: Double) {
    // Days since noon on 1 January 2000, in UTC.
    let days = moment.timeIntervalSince1970 / 86400 - 10957.5
    let meanLongitude = 280.460 + 0.9856474 * days
    let anomaly = radians(357.528 + 0.9856003 * days)
    let longitude = radians(meanLongitude + 1.915 * sin(anomaly) + 0.020 * sin(2 * anomaly))
    let tilt = radians(23.439 - 0.0000004 * days)
    let rightAscension = degrees(atan2(cos(tilt) * sin(longitude), cos(longitude)))
    return (
      declination: asin(sin(tilt) * sin(longitude)),
      equationOfTime: (meanLongitude - rightAscension).remainder(dividingBy: 360)
    )
  }

  private static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }
  private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }
}
