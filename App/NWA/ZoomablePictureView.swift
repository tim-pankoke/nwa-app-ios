import SwiftUI

/// All of a picture at first, to zoom in on it with two fingers or a double tap, and to
/// move it.
struct ZoomablePictureView: UIViewRepresentable {
  let picture: CGImage
  let accessibilityLabel: String

  func makeUIView(context: Context) -> ZoomView {
    ZoomView(picture: picture, accessibilityLabel: accessibilityLabel)
  }

  func updateUIView(_ view: ZoomView, context: Context) {}
}

/// Zooms and moves as every other picture on the phone does, which SwiftUI's own
/// `ScrollView` cannot.
final class ZoomView: UIScrollView, UIScrollViewDelegate {
  /// How much larger than the whole picture it gets, by a double tap and at most.
  private static let (doubleTapZoom, maximumZoom) = (3.0, 8.0)

  private let imageView: UIImageView
  /// The size of the area that the picture was last fitted into.
  private var fittedSize = CGSize.zero

  init(picture: CGImage, accessibilityLabel: String) {
    imageView = UIImageView(image: UIImage(cgImage: picture))
    super.init(frame: .zero)
    delegate = self
    showsHorizontalScrollIndicator = false
    showsVerticalScrollIndicator = false
    contentInsetAdjustmentBehavior = .never
    imageView.isAccessibilityElement = true
    imageView.accessibilityLabel = accessibilityLabel
    imageView.accessibilityTraits = .image
    addSubview(imageView)
    contentSize = imageView.bounds.size
    let doubleTap = UITapGestureRecognizer(target: self, action: #selector(zoomInOrOut))
    doubleTap.numberOfTapsRequired = 2
    addGestureRecognizer(doubleTap)
  }

  @available(*, unavailable) required init?(coder: NSCoder) { fatalError("not in a storyboard") }

  func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

  override func layoutSubviews() {
    super.layoutSubviews()
    if bounds.size != fittedSize { fit() }
    center()
  }

  /// Shows all of the picture.
  private func fit() {
    fittedSize = bounds.size
    guard let size = imageView.image?.size, bounds.width > 0, bounds.height > 0 else { return }
    minimumZoomScale = min(bounds.width / size.width, bounds.height / size.height)
    maximumZoomScale = minimumZoomScale * Self.maximumZoom
    zoomScale = minimumZoomScale
  }

  /// Keeps the picture in the middle where it does not fill the area.
  private func center() {
    let (x, y) = (
      max(0, (bounds.width - contentSize.width) / 2),
      max(0, (bounds.height - contentSize.height) / 2)
    )
    let inset = UIEdgeInsets(top: y, left: x, bottom: y, right: x)
    if contentInset != inset { contentInset = inset }
  }

  /// Zooms in on the point that the finger tapped, or back to all of the picture.
  @objc private func zoomInOrOut(_ tap: UITapGestureRecognizer) {
    guard zoomScale <= minimumZoomScale else {
      return setZoomScale(minimumZoomScale, animated: true)
    }
    let scale = minimumZoomScale * Self.doubleTapZoom
    let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
    let point = tap.location(in: imageView)
    let origin = CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2)
    zoom(to: CGRect(origin: origin, size: size), animated: true)
  }
}
