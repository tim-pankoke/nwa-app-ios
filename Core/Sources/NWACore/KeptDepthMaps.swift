import Foundation

/// The Depth maps that were loaded before, for use without a network.
struct KeptDepthMaps: KeptPictures {
  private let files: KeptFiles

  init(in storage: URL) { files = KeptFiles(folder: "depth-maps", in: storage) }

  func picture(at address: URL) async -> Data? {
    files.read(KeptFiles.name(for: address))
  }

  func keep(_ picture: Data, from address: URL) async {
    try? files.write(picture, as: KeptFiles.name(for: address))
  }
}
