import Foundation
import NWACore
import Testing

@MainActor @Suite("The kind of map")
struct KindOfMapTests {
  private let storage = InventedStorage.folder()

  @Test func itSwitchesBetweenMapAndSatellite() throws {
    let map = try launchedMap()
    #expect(map.kindOfMap == .map)

    map.switchKindOfMap()
    #expect(map.kindOfMap == .satellite)

    map.switchKindOfMap()
    #expect(map.kindOfMap == .map)
  }

  @Test func itIsKeptAcrossLaunches() throws {
    try launchedMap().switchKindOfMap()
    let next = try launchedMap()
    #expect(next.kindOfMap == .satellite)

    next.switchKindOfMap()
    #expect(try launchedMap().kindOfMap == .map)
  }

  @Test func whereTheKeptOneCannotBeReadItIsTheMap() throws {
    try launchedMap().switchKindOfMap()
    try InventedStorage.replaceFiles(in: storage) { _ in Data("globe".utf8) }

    #expect(try launchedMap().kindOfMap == .map)
  }

  /// Where the phone has no room, it still switches until the next launch. A file is in
  /// the place of the folder here.
  @Test func itSwitchesAlsoWhereItCannotBeKept() throws {
    try Data().write(to: storage)
    let map = try launchedMap()

    map.switchKindOfMap()

    #expect(map.kindOfMap == .satellite)
    #expect(try launchedMap().kindOfMap == .map)
  }

  @Test func itsButtonSaysWhatATapLeadsTo() throws {
    let map = try launchedMap()
    #expect(map.kindOfMap.nameOfSwitch == "Zum Satellitenbild wechseln")
    #expect(map.kindOfMap.symbolOfSwitch == "globe.europe.africa.fill")

    map.switchKindOfMap()
    #expect(map.kindOfMap.nameOfSwitch == "Zur Karte wechseln")
    #expect(map.kindOfMap.symbolOfSwitch == "map.fill")
  }

  /// The map as the app starts with it, each time on the same storage.
  private func launchedMap() throws -> MapModel {
    MapModel(
      launch: .invented(with: try InventedRuleBook.document(), now: { .now }, storage: storage))
  }
}
