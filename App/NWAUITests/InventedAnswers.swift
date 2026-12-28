import UIKit

/// What the web answers in the UI journeys: the content of each address that the app
/// then reaches.
enum InventedAnswers {
  /// The arguments by which the app gets these answers in the place of the web's.
  static func launchArguments(_ answers: [String: Data]) throws -> [String] {
    ["--answers", String(decoding: try JSONEncoder().encode(answers), as: UTF8.self)]
  }

  /// A JPEG that the closure draws.
  static func picture(_ size: CGSize, draw: (CGContext) -> Void) -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    return UIGraphicsImageRenderer(size: size, format: format)
      .jpegData(withCompressionQuality: 0.8) { draw($0.cgContext) }
  }
}
