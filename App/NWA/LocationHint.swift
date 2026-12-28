import NWACore
import SwiftUI

extension View {
  /// Says where the User can allow their location, with a button that leads to the app's
  /// page in the Settings.
  func locationHint(isPresented: Binding<Bool>) -> some View {
    modifier(LocationHintModifier(isPresented: isPresented))
  }
}

private struct LocationHintModifier: ViewModifier {
  @Binding var isPresented: Bool

  @Environment(\.openURL) private var openURL

  func body(content: Content) -> some View {
    content.alert(UsersLocation.hint.title, isPresented: $isPresented) {
      Button("Einstellungen öffnen") {
        if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
      }
      Button("OK", role: .cancel) {}
    } message: {
      Text(UsersLocation.hint.text)
    }
  }
}
