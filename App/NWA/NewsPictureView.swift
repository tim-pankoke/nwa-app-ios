import SwiftUI

/// A picture of the news, or a grey area until it is there: a square with that
/// side, or else as wide as there is room.
struct NewsPictureView: View {
  var side: CGFloat?
  /// It tries again for a picture that is not there once this number changes.
  var round = 0
  let load: () async -> CGImage?

  @State private var picture: CGImage?

  var body: some View {
    Color(.secondarySystemFill)
      .overlay {
        if let picture {
          Image(decorative: picture, scale: 1).resizable().scaledToFill()
        }
      }
      .aspectRatio(side == nil ? shape : 1, contentMode: .fit)
      .frame(width: side, height: side)
      .clipShape(.rect(cornerRadius: 10))
      .task(id: round) {
        if picture == nil { picture = await load() }
      }
  }

  /// The width by the height, which is a guess until the picture is there.
  private var shape: CGFloat {
    guard let picture else { return 3 / 2 }
    return CGFloat(picture.width) / CGFloat(picture.height)
  }
}
