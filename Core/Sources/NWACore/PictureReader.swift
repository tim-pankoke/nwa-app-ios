import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Reads the pictures that the app loads, which are not to be trusted.
enum PictureReader {
  private static let types = [UTType.jpeg, .png, .gif].map(\.identifier)

  /// The most pixels it reads: a small file can hold a picture that fills the
  /// phone's memory.
  private static let pixelLimit = 50_000_000

  /// The picture, made smaller where one of its sides has more pixels than
  /// `longestSide`. It is none where the data is no JPEG, PNG or GIF.
  static func picture(from data: Data, longestSide: Int) -> CGImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let type = CGImageSourceGetType(source) as String?, types.contains(type),
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int,
      width > 0, height > 0, height <= pixelLimit / width
    else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: min(longestSide, max(width, height)),
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
  }
}
