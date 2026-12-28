import SwiftUI

/// The title of a part of a sheet, such as the Rules of a Water.
struct SheetTitleView: View {
  let title: String

  var body: some View {
    Text(title)
      .font(.headline)
      .accessibilityAddTraits(.isHeader)
  }
}
