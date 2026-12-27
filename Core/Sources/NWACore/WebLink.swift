import Foundation

/// A web page, with the text of the button that opens it within the app.
public struct WebLink: Equatable, Sendable {
  public let title: String
  public let address: URL
}
