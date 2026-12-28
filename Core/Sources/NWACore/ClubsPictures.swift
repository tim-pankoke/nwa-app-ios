import CoreGraphics
import Foundation

/// The pictures of one purpose that the app loads from the club's website and keeps,
/// such as those of the news.
struct ClubsPictures: Sendable {
  private let network: any Network
  private let kept: any KeptPictures

  init(network: any Network, kept: any KeptPictures) {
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

/// Pictures that are kept as they came, for use without a network.
protocol KeptPictures: Sendable {
  /// The picture with that address, or none where it is not kept.
  func picture(at address: URL) async -> Data?
  /// Keeps the picture, where it still belongs to something that the app shows.
  func keep(_ picture: Data, from address: URL) async
}
