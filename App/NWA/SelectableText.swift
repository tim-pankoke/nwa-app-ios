import SwiftUI

/// Text with bold and italic words and links, of which the User can select a part.
/// SwiftUI's own `Text` can only be copied as a whole on the iPhone.
struct SelectableText: UIViewRepresentable {
  let text: AttributedString
  var style = UIFont.TextStyle.body
  var color = UIColor.label
  let openLink: (URL) -> Void

  func makeCoordinator() -> LinkOpener { LinkOpener() }

  func makeUIView(context: Context) -> UITextView {
    let view = UITextView()
    view.isEditable = false
    view.isScrollEnabled = false
    view.showsVerticalScrollIndicator = false
    view.showsHorizontalScrollIndicator = false
    view.backgroundColor = nil
    view.textContainerInset = .zero
    view.textContainer.lineFragmentPadding = 0
    view.adjustsFontForContentSizeCategory = true
    view.delegate = context.coordinator
    return view
  }

  func updateUIView(_ view: UITextView, context: Context) {
    context.coordinator.openLink = openLink
    view.attributedText = styledText
  }

  func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
    guard let width = proposal.width, width.isFinite else { return nil }
    let size = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
    // SwiftUI rounds the view's edges to pixels, which can cost it up to one of
    // them. A text view that much too short leaves out the last line.
    let pixel = 1 / context.environment.displayScale
    return CGSize(width: width, height: size.height + pixel)
  }

  private var styledText: NSAttributedString {
    let styled = NSMutableAttributedString()
    for run in text.runs {
      var traits: UIFontDescriptor.SymbolicTraits = []
      if run.inlinePresentationIntent?.contains(.stronglyEmphasized) == true {
        traits.insert(.traitBold)
      }
      if run.inlinePresentationIntent?.contains(.emphasized) == true {
        traits.insert(.traitItalic)
      }
      var attributes: [NSAttributedString.Key: Any] = [
        .font: font(with: traits), .foregroundColor: color,
      ]
      attributes[.link] = run.link
      styled.append(
        NSAttributedString(string: String(text[run.range].characters), attributes: attributes))
    }
    return styled
  }

  /// A font that follows Dynamic Type: the style's own, or one with these traits
  /// from `UIFontMetrics`. No other font does.
  private func font(with traits: UIFontDescriptor.SymbolicTraits) -> UIFont {
    let large = UITraitCollection(preferredContentSizeCategory: .large)
    let font = UIFont.preferredFont(forTextStyle: style, compatibleWith: large)
    guard !traits.isEmpty, let descriptor = font.fontDescriptor.withSymbolicTraits(traits)
    else { return .preferredFont(forTextStyle: style) }
    return UIFontMetrics(forTextStyle: style)
      .scaledFont(for: UIFont(descriptor: descriptor, size: font.pointSize))
  }

  /// Opens a link that is tapped. A long press opens none, whose menu would lead
  /// out of the app.
  final class LinkOpener: NSObject, UITextViewDelegate {
    var openLink: ((URL) -> Void)?

    func textView(
      _ textView: UITextView, primaryActionFor item: UITextItem, defaultAction: UIAction
    ) -> UIAction? {
      guard case .link(let address) = item.content else { return nil }
      return UIAction { [weak self] _ in self?.openLink?(address) }
    }

    func textView(
      _ textView: UITextView, menuConfigurationFor item: UITextItem, defaultMenu: UIMenu
    ) -> UITextItem.MenuConfiguration? { nil }
  }
}
