import Foundation

/// A web page, with the text of the button that opens it within the app.
public struct WebLink: Equatable, Identifiable, Sendable {
  public let title: String
  public let address: URL

  public var id: URL { address }
}
