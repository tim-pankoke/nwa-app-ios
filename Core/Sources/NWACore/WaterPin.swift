/// The pin of a Water on the map.
public struct WaterPin: Equatable, Identifiable, Sendable {
  /// What the colour and the symbol of a pin say.
  public enum Look: Equatable, Sendable {
    /// The app has no Rules for the Water.
    case unknown
    /// A Canal Water, whose Rules the app never has.
    case canal
  }

  public let number: Int
  public let name: String
  public let place: Place
  public let look: Look
  /// The pin's name for VoiceOver.
  public let accessibilityLabel: String

  public var id: Int { number }

  init(_ water: Water) {
    number = water.number
    name = water.name
    place = water.place
    look = water.kind.canHaveRules ? .unknown : .canal
    accessibilityLabel = "\(water.number) \(water.name), \(water.kind.name)"
  }
}
