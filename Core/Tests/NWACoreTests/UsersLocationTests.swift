import NWACore
import Testing

@Suite("The User's location")
struct UsersLocationTests {
  @Test func theFirstTapAsksForItAndTheMapGoesThereOnceItIsAllowed() {
    var location = UsersLocation(permission: .notAsked)
    #expect(!location.isOnTheMap)

    #expect(location.tap() == .ask)
    #expect(!location.isOnTheMap)

    #expect(location.permissionChanged(to: .allowed) == .goThere)
    #expect(location.isOnTheMap)
  }

  /// The User has just answered, and needs no hint on how to answer otherwise.
  @Test func whereTheUserRefusesNothingHappensUntilTheNextTap() {
    var location = UsersLocation(permission: .notAsked)
    _ = location.tap()

    #expect(location.permissionChanged(to: .refused) == nil)
    #expect(!location.isOnTheMap)
    #expect(location.tap() == .sayWhereToAllowIt)
  }

  @Test func withoutPermissionEachTapSaysWhereToAllowIt() {
    var location = UsersLocation(permission: .refused)

    #expect(location.tap() == .sayWhereToAllowIt)
    #expect(location.tap() == .sayWhereToAllowIt)
    #expect(!location.isOnTheMap)
    #expect(UsersLocation.hint.title == "Der Standort ist nicht erlaubt")
    #expect(
      UsersLocation.hint.text == """
        In den Einstellungen unter „Datenschutz & Sicherheit“ und „Ortungsdienste“ lässt \
        er sich für NWA erlauben. Alles andere geht auch ohne ihn.
        """)
  }

  @Test func onceAllowedTheMapShowsItFromTheStartAndEachTapGoesThere() {
    var location = UsersLocation(permission: .allowed)
    #expect(location.isOnTheMap)

    #expect(location.tap() == .goThere)
    #expect(location.tap() == .goThere)
  }

  /// In the Settings, while the app is in the background.
  @Test func whereTheUserAllowsItLaterTheMapShowsItAndStaysWhereItIs() {
    var location = UsersLocation(permission: .refused)
    _ = location.tap()

    #expect(location.permissionChanged(to: .allowed) == nil)
    #expect(location.isOnTheMap)
  }

  @Test func whereTheUserTakesThePermissionBackItIsGone() {
    var location = UsersLocation(permission: .allowed)

    #expect(location.permissionChanged(to: .refused) == nil)
    #expect(!location.isOnTheMap)
    #expect(location.tap() == .sayWhereToAllowIt)
  }

  /// The system also reports the permission where it has not changed, such as at the
  /// launch.
  @Test func aReportBeforeTheAnswerChangesNothing() {
    var location = UsersLocation(permission: .notAsked)
    #expect(location.permissionChanged(to: .notAsked) == nil)
    _ = location.tap()

    #expect(location.permissionChanged(to: .notAsked) == nil)
    #expect(location.permissionChanged(to: .allowed) == .goThere)
    #expect(location.permissionChanged(to: .allowed) == nil)
  }

  /// Where the User has allowed it once, the system asks again after the next launch.
  @Test func whereItIsNotAnsweredTheNextTapAsksAgain() {
    var location = UsersLocation(permission: .notAsked)
    _ = location.tap()

    #expect(location.tap() == .ask)
  }
}
