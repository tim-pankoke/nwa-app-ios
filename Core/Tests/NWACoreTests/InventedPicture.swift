import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Pictures for the tests, drawn by code: an area in one shade of grey.
enum InventedPicture {
  static func data(
    width: Int = 40, height: Int = 30, shade: CGFloat = 0.5, type: UTType = .png
  ) -> Data {
    let context = CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    context.setFillColor(gray: shade, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let data = NSMutableData()
    let file = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(file, context.makeImage()!, nil)
    CGImageDestinationFinalize(file)
    return data as Data
  }
}
