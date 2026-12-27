import NWACore
import SwiftUI

/// The sheet of a Water, over the map: first at half height.
struct WaterSheetView: View {
  let sheet: WaterSheet
  /// What loads the sheet's Depth map.
  let depthMapModel: (WaterSheet.DepthMap) -> DepthMapModel
  let returnToToday: () -> Void

  @State private var page: WebPage?
  @ScaledMetric private var iconWidth = 24
  @Environment(\.openURL) private var openURL

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        header
        answer
        if let stretches = sheet.stretches { list(of: stretches) }
        if let rules = sheet.rules { list(of: rules) }
        if let fish = sheet.fish { FishListView(fish: fish) }
        if let depthMap = sheet.depthMap {
          DepthMapView(depthMap: depthMap, model: depthMapModel(depthMap)).id(depthMap.address)
        }
        VStack(alignment: .leading, spacing: 0) {
          LineButton(
            title: "Route in Apple Karten", systemImage: "arrow.triangle.turn.up.right.diamond"
          ) {
            openURL(sheet.directions)
          }
          WebLinkButton(link: sheet.clubsPage, page: $page)
        }
        if let check = sheet.check { NoteView(note: check) }
      }
      .labelReservedIconWidth(iconWidth)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding()
      // The Picked day above it has room of its own.
      .padding(.top, sheet.pickedDay == nil ? nil : 0)
    }
    .safeAreaInset(edge: .top) {
      if let day = sheet.pickedDay { PickedDayView(day: day, returnToToday: returnToToday) }
    }
    .id(sheet.number)
    .presentationDetents([.medium, .large])
    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
    // Opaque, so that the pins behind it leave the text readable in the sun.
    .presentationBackground(Color(.systemBackground))
    .webPage($page)
  }

  private var header: some View {
    HStack(alignment: .top) {
      VStack(alignment: .leading, spacing: 4) {
        Text(sheet.name)
          .font(.title2.bold())
          .accessibilityAddTraits(.isHeader)
        Text(sheet.numberAndKind)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer()
      CloseButton()
        .labelStyle(.iconOnly)
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
    }
  }

  /// The Status with its reason, the bans in the nights beside a Picked day and the next
  /// change, and the notice on lures.
  private var answer: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        WaterPinView(look: sheet.look).accessibilityHidden(true)
        Text(sheet.answer.title)
          .font(.headline)
          .accessibilityAddTraits(.isHeader)
      }
      Text(sheet.answer.text)
      NightBansView(nightBans: sheet.answer.nightBans)
      if let nextChange = sheet.answer.nextChange { Text(nextChange) }
      if let link = sheet.answer.link { WebLinkButton(link: link, page: $page) }
      if let lureNotice = sheet.lureNotice {
        Label(lureNotice.text, systemImage: "exclamationmark.triangle").padding(.top, 4)
        if let note = lureNotice.note { NoteView(note: note) }
      }
    }
  }

  private func list(of stretches: WaterSheet.StretchList) -> some View {
    VStack(alignment: .leading, spacing: 16) {
      SheetTitleView(title: stretches.title)
      ForEach(stretches.stretches, id: \.name) { ListedStretchView(stretch: $0) }
    }
  }

  private func list(of rules: WaterSheet.RuleList) -> some View {
    VStack(alignment: .leading, spacing: 16) {
      SheetTitleView(title: rules.title)
      if let hint = rules.hint { Text(hint) }
      ListedRulesView(rules: rules.rules)
    }
  }
}
