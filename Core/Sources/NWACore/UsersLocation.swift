/// What the button of the User's location does, by what the User allows. The location
/// itself is not in here, nor anywhere else in the app's code: the system's map draws it,
/// so the app has nothing that it could store or send.
public struct UsersLocation: Equatable, Sendable {
  /// Whether the app may use the location while it is in use.
  public enum Permission: Sendable {
    /// The system has not asked the User yet, or asks at each launch.
    case notAsked
    case allowed
    /// By the User for this app or for all of them, or by a limit on the phone.
    case refused
  }

  /// What the app does next.
  public enum Step: Sendable {
    /// Lets the system ask the User for the permission.
    case ask
    /// Moves the map to the location.
    case goThere
    /// Shows the `hint`.
    case sayWhereToAllowIt
  }

  /// Where the User can allow the location once they have refused it.
  public static let hint = (
    title: "Der Standort ist nicht erlaubt",
    text: """
    In den Einstellungen unter „Datenschutz & Sicherheit“ und „Ortungsdienste“ lässt \
    er sich für NWA erlauben. Alles andere geht auch ohne ihn.
    """
  )

  private var permission: Permission
  /// Whether the User has tapped the button and not answered the system's question yet.
  private var isAsking = false

  public init(permission: Permission) { self.permission = permission }

  /// Whether the map shows it.
  public var isOnTheMap: Bool { permission == .allowed }

  /// Takes in a tap on the button. Only a tap leads to the system's question.
  public mutating func tap() -> Step {
    switch permission {
    case .notAsked:
      isAsking = true
      return .ask
    case .allowed: return .goThere
    case .refused: return .sayWhereToAllowIt
    }
  }

  /// Takes in the permission as the system reports it. The map goes to the location where
  /// the User has just allowed it after a tap on the button.
  public mutating func permissionChanged(to permission: Permission) -> Step? {
    self.permission = permission
    guard permission != .notAsked else { return nil }
    defer { isAsking = false }
    return isAsking && permission == .allowed ? .goThere : nil
  }
}
