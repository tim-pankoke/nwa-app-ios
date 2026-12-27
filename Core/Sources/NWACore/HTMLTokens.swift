import Foundation

/// The tags and texts of an HTML page, one after another. The page is not to be
/// trusted: reading it runs and loads nothing, never fails, and takes time in
/// proportion to its length, whatever it holds. Comments and what stands in a
/// script or a style are left out.
struct HTMLTokens: Sequence, IteratorProtocol {
  enum Token: Equatable {
    /// Text with its entities resolved, and its spaces and line breaks as they
    /// are in the page.
    case text(String)
    /// A tag such as `<a href="...">`. Its name and those of its attributes are
    /// in lower case.
    case opening(String, attributes: [String: String])
    case closing(String)

    /// Whether it is the opening or the closing tag of that name.
    func isTag(_ name: String) -> Bool {
      switch self {
      case .opening(name, _), .closing(name): true
      default: false
      }
    }
  }

  private let page: [UInt8]
  private var position = 0

  init(_ page: Data) { self.page = Array(page) }

  mutating func next() -> Token? {
    while position < page.count {
      if starts(with: "<!--") {
        skip(past: "-->")
      } else if starts(with: "<!") || starts(with: "<?") {
        skip(past: ">")
      } else if starts(with: "</"), isLetter(at: position + 2) {
        position += 2
        let name = readName()
        skip(past: ">")
        return .closing(name)
      } else if starts(with: "<"), isLetter(at: position + 1) {
        position += 1
        let name = readName()
        let attributes = readAttributes()
        if name == "script" || name == "style" { skip(to: "</\(name)") }
        return .opening(name, attributes: attributes)
      } else {
        // A `<` that begins no tag is text.
        let start = position
        position += 1
        advance { $0 != UInt8(ascii: "<") }
        return .text(HTMLEntities.resolve(text(from: start)))
      }
    }
    return nil
  }

  private mutating func readName() -> String {
    let start = position
    advance { !Self.isSpace($0) && !">/".utf8.contains($0) }
    return text(from: start).lowercased()
  }

  /// Reads the attributes up to the end of the tag. Of two with the same name,
  /// the first counts.
  private mutating func readAttributes() -> [String: String] {
    var attributes: [String: String] = [:]
    while true {
      advance { Self.isSpace($0) || $0 == UInt8(ascii: "/") }
      guard position < page.count else { return attributes }
      if page[position] == UInt8(ascii: ">") {
        position += 1
        return attributes
      }
      let start = position
      position += 1
      advance { !Self.isSpace($0) && !"=>/".utf8.contains($0) }
      let name = text(from: start).lowercased()
      let value = readValue()
      if attributes[name] == nil { attributes[name] = value }
    }
  }

  /// Reads the value after a `=`, with or without quotes, or none.
  private mutating func readValue() -> String {
    advance(while: Self.isSpace)
    guard starts(with: "=") else { return "" }
    position += 1
    advance(while: Self.isSpace)
    guard let quote = position < page.count ? page[position] : nil else { return "" }
    guard quote == UInt8(ascii: "\"") || quote == UInt8(ascii: "'") else {
      let start = position
      advance { !Self.isSpace($0) && $0 != UInt8(ascii: ">") }
      return HTMLEntities.resolve(text(from: start))
    }
    position += 1
    let start = position
    advance { $0 != quote }
    let value = text(from: start)
    position = Swift.min(position + 1, page.count)
    return HTMLEntities.resolve(value)
  }

  private mutating func advance(while condition: (UInt8) -> Bool) {
    while position < page.count, condition(page[position]) { position += 1 }
  }

  /// Goes to the next place where the page has the text, in upper or lower case,
  /// or to its end.
  private mutating func skip(to text: String) {
    while position < page.count, !starts(with: text) { position += 1 }
  }

  private mutating func skip(past text: String) {
    skip(to: text)
    position = Swift.min(position + text.utf8.count, page.count)
  }

  private func starts(with text: String) -> Bool {
    page.count - position >= text.utf8.count
      && zip(page[position...], text.utf8).allSatisfy { Self.lowercased($0) == $1 }
  }

  private func isLetter(at index: Int) -> Bool {
    index < page.count
      && (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(Self.lowercased(page[index]))
  }

  private func text(from start: Int) -> String {
    String(decoding: page[start..<position], as: UTF8.self)
  }

  private static func isSpace(_ byte: UInt8) -> Bool {
    byte == UInt8(ascii: " ") || (0x09...0x0D).contains(byte)
  }

  private static func lowercased(_ byte: UInt8) -> UInt8 {
    (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains(byte) ? byte + 0x20 : byte
  }
}

/// The characters that HTML writes as a name or a number, such as `&uuml;`.
enum HTMLEntities {
  /// The longest one it knows is `&#x10FFFF;`, with 8 characters in between.
  private static let longest = 8

  /// The text with its entities resolved. One it does not know stays as it is,
  /// and so does a `&` that begins none, as in an address.
  static func resolve(_ text: String) -> String {
    var resolved = ""
    var rest = Substring(text)
    while let start = rest.firstIndex(of: "&") {
      resolved += rest[..<start]
      rest = rest[start...]
      if let end = rest.dropFirst().prefix(longest + 1).firstIndex(of: ";"),
        let character = character(rest[rest.index(after: start)..<end])
      {
        resolved.append(character)
        rest = rest[rest.index(after: end)...]
      } else {
        resolved.append("&")
        rest = rest.dropFirst()
      }
    }
    return resolved + rest
  }

  private static func character(_ entity: Substring) -> Character? {
    guard entity.first == "#" else { return named[String(entity)] }
    let number = entity.dropFirst()
    let isHexadecimal = number.first == "x" || number.first == "X"
    let value = isHexadecimal ? UInt32(number.dropFirst(), radix: 16) : UInt32(number)
    return value.flatMap(Unicode.Scalar.init).map(Character.init)
  }

  private static let named = {
    var named: [String: Character] = [
      "quot": "\"", "amp": "&", "apos": "'", "lt": "<", "gt": ">",
      "OElig": "Œ", "oelig": "œ", "Scaron": "Š", "scaron": "š",
      "ndash": "–", "mdash": "—", "bull": "•", "hellip": "…", "minus": "−",
      "lsquo": "‘", "rsquo": "’", "sbquo": "‚", "ldquo": "“", "rdquo": "”", "bdquo": "„",
      "lsaquo": "‹", "rsaquo": "›", "euro": "€", "permil": "‰", "trade": "™",
      "larr": "←", "rarr": "→", "le": "≤", "ge": "≥",
    ]
    for (offset, name) in latin1.split(whereSeparator: \.isWhitespace).enumerated() {
      named[String(name)] = Character(Unicode.Scalar(UInt8(160 + offset)))
    }
    return named
  }()

  /// The names of the characters 160 to 255, in their order.
  private static let latin1 = """
    nbsp iexcl cent pound curren yen brvbar sect uml copy ordf laquo not shy reg macr
    deg plusmn sup2 sup3 acute micro para middot cedil sup1 ordm raquo frac14 frac12 frac34 iquest
    Agrave Aacute Acirc Atilde Auml Aring AElig Ccedil Egrave Eacute Ecirc Euml
    Igrave Iacute Icirc Iuml
    ETH Ntilde Ograve Oacute Ocirc Otilde Ouml times Oslash Ugrave Uacute Ucirc Uuml
    Yacute THORN szlig
    agrave aacute acirc atilde auml aring aelig ccedil egrave eacute ecirc euml
    igrave iacute icirc iuml
    eth ntilde ograve oacute ocirc otilde ouml divide oslash ugrave uacute ucirc uuml
    yacute thorn yuml
    """
}
