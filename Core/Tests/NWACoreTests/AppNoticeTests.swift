import Foundation
import NWACore
import Testing

@MainActor @Suite("The Notice on the app")
struct AppNoticeTests {
  private let storage = InventedStorage.folder()

  @Test func itSaysWhatTheAppIsNotAndWhatCounts() throws {
    let notice = try #require(start().notice)

    #expect(notice.title == "Hinweis zur App")
    #expect(
      notice.texts == [
        "Diese App ist inoffiziell: Sie ist keine App der NWA.",
        "Was sie zeigt, kann falsch oder veraltet sein.",
        "Es zählen der Erlaubnisschein und die Schilder am Gewässer.",
      ])
    #expect(notice.links.isEmpty)
  }

  @Test func itShowsUntilTheUserConfirmsItAndNotAgain() {
    let firstLaunch = start()
    #expect(firstLaunch.notice != nil)
    #expect(start().notice != nil, "a launch without a confirmation counts as one")

    firstLaunch.confirm()

    #expect(firstLaunch.notice == nil)
    #expect(start().notice == nil)
  }

  /// A file lies where the app would store, as if the phone had no room left.
  @Test func whereNothingCanBeKeptItGivesWayAndShowsAgainTheNextTime() throws {
    try Data().write(to: storage)
    let firstLaunch = start()

    firstLaunch.confirm()

    #expect(firstLaunch.notice == nil)
    #expect(start().notice != nil)
  }

  /// The app starts anew, with what it has stored before.
  private func start() -> AppNoticeModel {
    let seams = Seams(now: { .now }, network: NoNetwork(), storage: storage)
    return AppNoticeModel(launch: Launch(seams: seams))
  }
}
