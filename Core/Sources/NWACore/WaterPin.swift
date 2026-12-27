import Foundation

/// The pin of a Water on the map.
public struct WaterPin: Equatable, Identifiable, Sendable {
  /// What the colour and the symbol of a pin say.
  public enum Look: Equatable, Sendable {
    case status(Status)
    /// A Canal Water, whose Rules the app never has.
    case canal

    /// The SF Symbol that tells it from the others without its colour.
    public var symbol: String {
      switch self {
      case .status(.closed): "xmark"
      case .status(.limited): "exclamationmark"
      case .status(.open): "checkmark"
      case .status(.unknown): "questionmark"
      case .canal: "ferry.fill"
      }
    }

    /// The look of a Water with that Status, or of a Canal Water, which has none.
    init(_ status: Status?) { self = status.map(Look.status) ?? .canal }
  }

  public let number: Int
  public let name: String
  public let place: Place
  public let look: Look
  /// Whether the pin carries a small sign, since a sign at the Water decides too.
  public let hasOnSiteRule: Bool
  /// The pin's name for VoiceOver.
  public let accessibilityLabel: String

  public var id: Int { number }

  init(_ water: Water, in ruleBook: RuleBook, at moment: Date) {
    let status = ruleBook.status(of: water, at: moment)
    number = water.number
    name = water.name
    place = water.place
    look = Look(status)
    hasOnSiteRule = ruleBook.rules(of: water, at: moment)?.contains { $0.isOnSite } ?? false
    accessibilityLabel = [
      "\(water.number) \(water.name)", water.kind.name, status?.name,
      hasOnSiteRule ? "Schilder beachten" : nil,
    ].compactMap(\.self).joined(separator: ", ")
  }
}
