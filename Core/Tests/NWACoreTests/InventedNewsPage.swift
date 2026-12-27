import Foundation

/// The club's list of News items in the structure of its website, with invented
/// news.
enum InventedNewsPage {
  static let address = URL(string: "https://www.nwaev.de/index.php?section=nachr")!

  /// One item, as a row of the page's table. A part that is nil is not there.
  static func row(
    id: Int? = 7, title: String? = "Neuer Steg am Mustersee", date: String? = "24.12.2026",
    excerpt: String = "Der Steg ist fertig. Ab sofort...", picture: String? = nil
  ) -> String {
    let link =
      id.map { #"<a href="index.php?section=artikel&srt=naR487&id=\#($0)&M=11">"# } ?? "<a>"
    let image = picture.map {
      #"<img src="\#($0)" style="border:1px solid #909090;" width=180   alt="zum Artikel">"#
    }
    return """
      <tr><td colspan=1 style="padding:0px 0px 20px 0px;" width=182  align=left valign=top>\
      \(link)\(image ?? "")</a></td><td colspan=2 width=620 align=left valign=top>\
      <div class="txt11" style="padding:0px 30px 20px 10px;"">\
      \(title.map { "<b>\($0)</b><br />" } ?? "")\
      \(date.map { #"<span class="txt8">[ \#($0) ]</span>&nbsp;&nbsp;"# } ?? "")\
      \(excerpt)[ \(link)<span class="rot8">mehr</span></a> ]</div></td></tr>
      """
  }

  /// The address of a picture, as an item's `src` has it.
  static func picture(_ name: String) -> String {
    "00/script_bild.php?schub=10&verz=nwaev&bild=\(name).jpg"
  }

  /// The address at which the app loads that picture.
  static func address(ofPicture name: String) -> URL {
    URL(string: "https://www.nwaev.de/" + picture(name))!
  }

  /// The whole page, with its menus around the items.
  static func page(_ rows: String...) -> Data {
    Data(
      """
      <!DOCTYPE HTML><html><head><title>Musterverein</title>
      <style>b { color: red }</style>
      <script type="text/javascript">document.write("<tr><b>Skript</b></tr>");</script></head><body>
      <table><tr><td><a href="index.php?section=nachr&M=11"><b>Nachrichten</b></a></td></tr></table>
      <table><tr>
      <!--Anfang LinkeSpalte-->
      <td colspan=1><i>[ HOME / Nachrichten ]</i><table id="anfang"><tr><td colspan=2>
      <a href="index.php?section=nachr&sort=zeitung">Zeitungen</a><form action="" method="post">
      <select name="auswahl"><option value="" selected>Gruppe ausw&auml;hlen</select></form></td></tr>
      \(rows.joined())
      <tr><td colspan=2><a href="#anfang"><b>Anfang</b></a></td></tr></table></td>
      <!--Ende LinkeSpalte--></tr></table></body></html>
      """.utf8)
  }
}
