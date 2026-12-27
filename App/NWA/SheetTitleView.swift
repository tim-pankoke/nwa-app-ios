import SwiftUI

/// The title of a part of a Water's sheet, such as its Rules.
struct SheetTitleView: View {
  let title: String

  var body: some View {
    Text(title)
      .font(.headline)
      .accessibilityAddTraits(.isHeader)
  }
}
