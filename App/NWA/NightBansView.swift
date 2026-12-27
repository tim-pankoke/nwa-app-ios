import SwiftUI

/// The bans in the nights before and after a Picked day, beside its Status.
struct NightBansView: View {
  let nightBans: [String]

  var body: some View {
    ForEach(nightBans, id: \.self) { Label($0, systemImage: "moon") }
  }
}
