import Foundation

/// All Waters of one Season with their Rules, as the app holds them.
public struct RuleBook: Decodable, Equatable, Sendable {
  /// The calendar year the Rule book holds for.
  public let season: Int
  /// The General Rules on the species, which hold at each Water that has nothing of
  /// its own in their place.
  public let fish: FishRules?
  /// The general Predator Rule, as a list like that of a Water's own.
  public let predatorRules: [Rule]?
  public let waters: [Water]
}
