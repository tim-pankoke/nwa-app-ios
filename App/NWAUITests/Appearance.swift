import XCTest

extension XCTestCase {
  /// Turns the phone dark or light, and waits until the screen has followed, which it does
  /// only a moment later, by fading over. Call it where the background fills most of the
  /// screen.
  @MainActor
  func turn(_ appearance: XCUIDevice.Appearance) {
    XCUIDevice.shared.appearance = appearance
    let end = Date.now.addingTimeInterval(30)
    var last = screenBrightness()
    while Date.now < end {
      let brightness = screenBrightness()
      let hasTurned = (brightness < 0.5) == (appearance == .dark)
      // Twice the same, so that no screenshot shows it halfway.
      if hasTurned, abs(brightness - last) < 0.01 { return }
      last = brightness
    }
    XCTFail("the screen has not turned, at a brightness of \(last)")
  }

  /// How bright the screen is on average, from 0 for black to 1 for white.
  @MainActor
  private func screenBrightness() -> Double {
    let side = 32
    var pixels = [UInt8](repeating: 0, count: side * side)
    let screen = XCUIScreen.main.screenshot().image.cgImage
    pixels.withUnsafeMutableBytes { pixels in
      let context = CGContext(
        data: pixels.baseAddress, width: side, height: side, bitsPerComponent: 8,
        bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.none.rawValue)
      if let context, let screen {
        context.draw(screen, in: CGRect(x: 0, y: 0, width: side, height: side))
      } else {
        XCTFail("the screen cannot be measured")
      }
    }
    return Double(pixels.reduce(0) { $0 + Int($1) }) / Double(pixels.count * 255)
  }
}
