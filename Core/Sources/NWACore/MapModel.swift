import Foundation
import Observation

/// What the map shows, and the Water that is open on it.
@MainActor @Observable
public final class MapModel {
  public private(set) var pins: [WaterPin] = []
  /// The part of the map it opens on: all Waters, with room around them.
  public private(set) var start = MapRegion.club
  /// What the app has to say in the place of pins.
  public private(set) var message: String?
  /// The sheet of the Water that is open, or none.
  public private(set) var openWater: WaterSheet?

  @ObservationIgnored private var waters: [Water] = []

  public init(launch: Launch) {
    do {
      waters = try launch.document().ruleBook(on: launch.seams.now())?.waters ?? []
      pins = waters.map(WaterPin.init)
      start = MapRegion(around: waters.map(\.place)) ?? .club
    } catch {
      message = "Das Regelwerk der App lässt sich nicht lesen."
    }
  }

  /// Opens the Water with that number, as a tap on its pin does.
  public func open(_ number: Int) {
    openWater = waters.first { $0.number == number }.map(WaterSheet.init)
  }

  /// Closes the Water that is open.
  public func close() { openWater = nil }
}
