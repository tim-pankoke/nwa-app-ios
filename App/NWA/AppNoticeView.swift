import NWACore
import SwiftUI

/// The Notice on the app over the whole screen, with the button that confirms it.
struct AppNoticeView: View {
  let notice: Info.Section
  let confirm: () -> Void

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Image(systemName: "info.circle")
          .font(.largeTitle)
          .foregroundStyle(.tint)
          .accessibilityHidden(true)
        Text(notice.title)
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        ForEach(notice.texts, id: \.self) { Text($0) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding()
    }
    .scrollBounceBehavior(.basedOnSize)
    .scrollIndicatorsFlash(onAppear: true)
    // Below the text, and in reach however large that is.
    .safeAreaInset(edge: .bottom) {
      Button(action: confirm) { Text("Verstanden").frame(maxWidth: .infinity) }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .padding()
        .background(Color(.systemBackground))
    }
  }
}
