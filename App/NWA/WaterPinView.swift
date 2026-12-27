import NWACore
import SwiftUI

/// The pin of a Water, in the colour and with the symbol of its look.
struct WaterPinView: View {
  let look: WaterPin.Look
  /// Whether it carries the small sign of an On-site Rule on top.
  var hasOnSiteRule = false

  @ScaledMetric(relativeTo: .caption) private var size = 26

  var body: some View {
    Image(systemName: look.symbol)
      .font(.system(size: size / 2, weight: .bold))
      .foregroundStyle(symbolColor)
      .frame(width: size, height: size)
      .background(look.color, in: .circle)
      .overlay { Circle().strokeBorder(.white, lineWidth: 1.5) }
      .overlay(alignment: .topTrailing) {
        if hasOnSiteRule { sign.offset(x: size / 4, y: -size / 4) }
      }
      .shadow(radius: 1)
  }

  private var sign: some View {
    Image(systemName: "signpost.right.fill")
      .font(.system(size: size * 0.32))
      .foregroundStyle(.black)
      .frame(width: size * 0.6, height: size * 0.6)
      .background(.white, in: .circle)
  }

  /// White is hard to read on the yellow.
  private var symbolColor: Color { look == .status(.limited) ? .black : .white }
}

extension WaterPin.Look {
  /// The colour of a pin, and of a line on the map.
  var color: Color {
    switch self {
    case .status(.closed): Color(red: 0.8, green: 0.12, blue: 0.14)
    case .status(.limited): Color(red: 1, green: 0.8, blue: 0.1)
    case .status(.open): Color(red: 0.1, green: 0.52, blue: 0.23)
    case .status(.unknown): Color(white: 0.45)
    // A muted blue, apart from the grey and from the colours of a Status.
    case .canal: Color(red: 0.27, green: 0.4, blue: 0.62)
    }
  }
}
