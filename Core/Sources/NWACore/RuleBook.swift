import Foundation

/// All Waters of one Season with their Rules, as the app holds them.
public struct RuleBook: Decodable, Equatable, Sendable {
  /// The calendar year the Rule book holds for.
  public let season: Int
  public let waters: [Water]
}
