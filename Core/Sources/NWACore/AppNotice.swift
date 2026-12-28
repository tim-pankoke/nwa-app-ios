import Foundation
import Observation

/// The Notice on the app as it stands before everything else, until the User confirms it.
@MainActor @Observable
public final class AppNoticeModel {
  /// None once the User has confirmed it, at this launch or at one before.
  public private(set) var notice: Info.Section?

  @ObservationIgnored private let kept: KeptConfirmation

  public init(launch: Launch) {
    kept = KeptConfirmation(in: launch.seams.storage)
    if !launch.isAppNoticeConfirmed, !kept.isThere { notice = .appNotice }
  }

  public func confirm() {
    kept.keep()
    notice = nil
  }
}

/// That the User has confirmed the Notice on the app, kept for the next launches.
private struct KeptConfirmation {
  /// The file is empty: that it is there says it all.
  private static let name = "confirmed"

  private let files: KeptFiles

  init(in storage: URL) { files = KeptFiles(folder: "app-notice", in: storage) }

  var isThere: Bool { files.read(Self.name) != nil }

  /// Where the phone has no room for it, the notice shows again at the next launch.
  func keep() { try? files.write(Data(), as: Self.name) }
}
