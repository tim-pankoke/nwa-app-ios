import NWACore
import SwiftUI

/// The pin of a Water, in the colour and with the symbol of its look.
struct WaterPinView: View {
  let look: WaterPin.Look

  @ScaledMetric(relativeTo: .caption) private var size = 26

  var body: some View {
    Image(systemName: symbol)
      .font(.system(size: size / 2, weight: .bold))
      .foregroundStyle(.white)
      .frame(width: size, height: size)
      .background(color, in: .circle)
      .overlay { Circle().strokeBorder(.white, lineWidth: 1.5) }
      .shadow(radius: 1)
  }

  private var symbol: String {
    switch look {
    case .unknown: "questionmark"
    case .canal: "ferry.fill"
    }
  }

  private var color: Color {
    switch look {
    case .unknown: Color(white: 0.45)
    // A muted blue, apart from the grey and from the colours of a Status.
    case .canal: Color(red: 0.27, green: 0.4, blue: 0.62)
    }
  }
}
