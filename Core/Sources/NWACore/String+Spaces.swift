extension String {
  var isBlank: Bool { allSatisfy(\.isWhitespace) }

  /// With one space for each run of spaces and line breaks, and none at the ends.
  var withSingleSpaces: String {
    split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }
}
