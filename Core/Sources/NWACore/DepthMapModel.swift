import CoreGraphics
import Foundation
import Observation

/// What the sheet of a lake shows of its Depth map while the lake is open.
@MainActor @Observable
public final class DepthMapModel {
  public enum Content: Equatable {
    /// The picture is on its way.
    case loading
    case picture(CGImage)
    /// None is kept, and the club's website brought none.
    case nothing(title: String, text: String)
  }

  /// The most pixels on a side of the picture: enough to zoom in on the club's, which
  /// have up to 1812, and few enough for the phone's memory.
  private static let longestSide = 2400

  public private(set) var content = Content.loading

  @ObservationIgnored private let address: URL
  @ObservationIgnored private let pictures: ClubsPictures
  @ObservationIgnored private let load = SingleLoad()

  init(at address: URL, pictures: ClubsPictures) {
    self.address = address
    self.pictures = pictures
  }

  /// Shows the picture: the kept one, or else the one on the club's website, which is
  /// kept from then on. Once it shows, nothing loads any more, so a further try is one
  /// more call.
  public func open() async {
    if case .picture = content { return }
    await load.run { await self.loadPicture() }
  }

  private func loadPicture() async {
    content = .loading
    let picture = await pictures.picture(at: address, longestSide: Self.longestSide)
    content = picture.map(Content.picture) ?? Self.nothing
  }

  private static let nothing = Content.nothing(
    title: "Tiefenkarte nicht geladen",
    text: """
      Um eine Tiefenkarte zum ersten Mal zu zeigen, braucht die App das Internet. Prüfe die \
      Verbindung, und versuche es noch einmal.
      """)
}
