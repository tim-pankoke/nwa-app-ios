import NWACore
import SwiftUI

/// The Depth map of a lake in its sheet. A tap opens it large.
struct DepthMapView: View {
  let depthMap: WaterSheet.DepthMap

  @State private var model: DepthMapModel
  @State private var isLarge = false

  init(depthMap: WaterSheet.DepthMap, model: DepthMapModel) {
    self.depthMap = depthMap
    _model = State(initialValue: model)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      SheetTitleView(title: depthMap.title)
      content
    }
    .task { await model.open() }
  }

  @ViewBuilder private var content: some View {
    switch model.content {
    case .loading:
      ProgressView("Tiefenkarte wird geladen")
        .frame(maxWidth: .infinity, minHeight: 200)
    case .picture(let picture):
      Button {
        isLarge = true
      } label: {
        small(picture)
      }
      .buttonStyle(.plain)
      .accessibilityLabel(depthMap.accessibilityLabel)
      .fullScreenCover(isPresented: $isLarge) {
        LargeDepthMapView(depthMap: depthMap, picture: picture)
      }
      DepthMapSourceView(depthMap: depthMap)
    case .nothing(let title, let text):
      NothingLoadedView(title: title, text: text, systemImage: "water.waves") {
        await model.open()
      }
    }
  }

  /// All of the picture, as wide as the sheet and no higher than wide, on the white of
  /// the club's pictures.
  private func small(_ picture: CGImage) -> some View {
    Color.white
      .overlay { Image(decorative: picture, scale: 1).resizable().scaledToFit() }
      .aspectRatio(max(1, CGFloat(picture.width) / CGFloat(picture.height)), contentMode: .fit)
      .overlay(alignment: .topTrailing) {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
          .padding(8)
          .background(.regularMaterial, in: .circle)
          .padding(8)
      }
      .clipShape(.rect(cornerRadius: 10))
      .contentShape(.rect)
  }
}

/// The Depth map over the whole screen, to zoom in on it and to move it.
private struct LargeDepthMapView: View {
  let depthMap: WaterSheet.DepthMap
  let picture: CGImage

  var body: some View {
    NavigationStack {
      ZoomablePictureView(picture: picture, accessibilityLabel: depthMap.accessibilityLabel)
        .safeAreaInset(edge: .bottom) { DepthMapSourceView(depthMap: depthMap).padding(8) }
        .navigationTitle(depthMap.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { CloseButton() }
        }
    }
  }
}

/// Names the club, whose picture the Depth map is.
private struct DepthMapSourceView: View {
  let depthMap: WaterSheet.DepthMap

  var body: some View {
    Text(depthMap.source)
      .font(.footnote)
      .foregroundStyle(.secondary)
  }
}
