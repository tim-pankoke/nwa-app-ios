import CoreGraphics
import Foundation

/// The pictures of the News items and of their Articles.
struct NewsPictures: Sendable {
  private let network: any Network
  private let kept: KeptNews

  init(network: any Network, kept: KeptNews) {
    self.network = network
    self.kept = kept
  }

  /// The picture at that address, from the ones that are kept or else from the
  /// club's website, with no side longer than `longestSide` pixels. It is none
  /// where it does not load.
  func picture(at address: URL, longestSide: Int) async -> CGImage? {
    if let data = await kept.picture(at: address),
      let picture = await Self.picture(from: data, longestSide: longestSide)
    {
      return picture
    }
    guard let data = try? await network.data(from: address),
      let picture = await Self.picture(from: data, longestSide: longestSide)
    else { return nil }
    await kept.keep(data, from: address)
    return picture
  }

  @concurrent private static func picture(from data: Data, longestSide: Int) async -> CGImage? {
    PictureReader.picture(from: data, longestSide: longestSide)
  }
}
