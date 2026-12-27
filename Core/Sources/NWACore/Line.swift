import Foundation

/// The course of a river on the map: a row of points that runs downstream, so
/// that left and right follow from it. It belongs to one Water, which may have
/// several, such as one for a side arm, or one through a pond beside the river,
/// which has no left or right.
public struct Line: Decodable, Equatable, Sendable {
  /// The number of its Water.
  public let water: Int
  /// Two or more. The document has each as a latitude and a longitude.
  public let points: [Place]

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    let water = try content.decode(Int.self, forKey: .water)
    let points = try content.decode([[Double]].self, forKey: .points).map { point in
      guard point.count == 2, let place = Place(latitude: point[0], longitude: point[1]) else {
        throw DecodingError.dataCorruptedError(
          forKey: .points, in: content,
          debugDescription: "the line of \(water) has \(point), which is no point on the globe")
      }
      return place
    }
    guard points.count > 1 else {
      throw DecodingError.dataCorruptedError(
        forKey: .points, in: content, debugDescription: "the line of \(water) has no two points")
    }
    self.water = water
    self.points = points
  }

  private enum CodingKeys: CodingKey {
    case water, points
  }
}
