import Foundation

/// A JSON text in which single values are replaced or added, while all the rest of it
/// stays as somebody has written it, with its order and its layout.
struct JSONText {
  /// A step from a value down to one in it.
  enum Step {
    case member(String)
    case element(Int)
  }

  /// What an object or a list has in it, by where it lies in the text.
  private struct Entry {
    /// The key with its quotation marks, or none in a list.
    let key: Range<Int>?
    let value: Range<Int>
  }

  private var bytes: [UInt8]

  /// The text has to be valid JSON.
  init(_ data: Data) { bytes = Array(data) }

  var data: Data { Data(bytes) }

  /// Replaces the value at the path, which has to be there, with one that has to be
  /// valid JSON.
  mutating func replace(at path: [Step], with value: String) {
    bytes.replaceSubrange(range(at: path)!, with: value.utf8)
  }

  /// Gives the object at the path a member with these strings, in the place of the one
  /// with that key or, where there is none, behind the member that has the other key and
  /// has to be there. It is laid out like the members beside it. The key and the
  /// strings are written as they are, so none of them may hold a character that JSON
  /// escapes, such as a quotation mark.
  mutating func set(
    _ key: String, to strings: KeyValuePairs<String, String>, behind other: String,
    at path: [Step]
  ) {
    let object = range(at: path)!
    let former = entry(key, in: object)
    let neighbor = former ?? entry(other, in: object)!
    let gap = gap(before: neighbor.key!.lowerBound)
    let innerGap = gap.contains("\n") ? gap + "  " : gap
    let members = strings.map { "\(innerGap)\"\($0)\": \"\($1)\"" }.joined(separator: ",")
    let value = "{\(members)\(gap)}"
    if let former {
      bytes.replaceSubrange(former.value, with: value.utf8)
    } else {
      bytes.insert(
        contentsOf: ",\(gap)\"\(key)\": \(value)".utf8, at: neighbor.value.upperBound)
    }
  }

  // MARK: Where a value lies

  private func range(at path: [Step]) -> Range<Int>? {
    let start = end(ofBlankFrom: 0)
    return path.reduce(start..<end(ofValueFrom: start)) { range, step in
      guard let range else { return nil }
      switch step {
      case .member(let key): return entry(key, in: range)?.value
      case .element(let index): return entries(in: range)[index].value
      }
    }
  }

  private func entry(_ key: String, in object: Range<Int>) -> Entry? {
    let quoted = Array("\"\(key)\"".utf8)
    return entries(in: object).first { $0.key.map { bytes[$0].elementsEqual(quoted) } ?? false }
  }

  /// What is in the object or the list.
  private func entries(in container: Range<Int>) -> [Entry] {
    let isObject = bytes[container.lowerBound] == UInt8(ascii: "{")
    var entries: [Entry] = []
    var start = end(ofBlankFrom: container.lowerBound + 1)
    while start < container.upperBound - 1 {
      var key: Range<Int>?
      if isObject {
        key = start..<end(ofValueFrom: start)
        start = end(ofBlankFrom: key!.upperBound)
      }
      let value = start..<end(ofValueFrom: start)
      entries.append(Entry(key: key, value: value))
      start = end(ofBlankFrom: value.upperBound)
    }
    return entries
  }

  /// Where the spaces, line breaks, commas and colons from there on end.
  private func end(ofBlankFrom start: Int) -> Int {
    bytes[start...].firstIndex { !Self.blanks.contains($0) } ?? bytes.endIndex
  }

  /// The spaces and line breaks before a key.
  private func gap(before key: Int) -> String {
    let spaces = bytes[..<key].reversed().prefix { Self.spaces.contains($0) }.reversed()
    return String(decoding: spaces, as: UTF8.self)
  }

  private static let spaces = Set(" \n\r\t".utf8)
  private static let blanks = spaces.union(",:".utf8)
  private static let endsOfAPlainValue = blanks.union("]}".utf8)

  /// Where the value ends that begins there: after its closing mark, or where a
  /// number or a word does.
  private func end(ofValueFrom start: Int) -> Int {
    switch bytes[start] {
    case UInt8(ascii: "\""):
      var index = start + 1
      while bytes[index] != UInt8(ascii: "\"") {
        index += bytes[index] == UInt8(ascii: "\\") ? 2 : 1
      }
      return index + 1
    case UInt8(ascii: "{"), UInt8(ascii: "["):
      var index = end(ofBlankFrom: start + 1)
      while ![UInt8(ascii: "}"), UInt8(ascii: "]")].contains(bytes[index]) {
        index = end(ofBlankFrom: end(ofValueFrom: index))
      }
      return index + 1
    default:
      return bytes[start...].firstIndex { Self.endsOfAPlainValue.contains($0) } ?? bytes.endIndex
    }
  }
}
