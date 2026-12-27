import Foundation

/// The page of an article in the structure of the club's website, with invented
/// news.
enum InventedArticlePage {
  static func address(ofItem id: Int) -> URL {
    URL(string: "https://www.nwaev.de/index.php?section=artikel&id=\(id)")!
  }

  /// The page, with its menus around the article. A part that is nil is not
  /// there.
  static func page(
    title: String = "Neuer Steg am Mustersee", subtitle: String? = nil, byline: String? = nil,
    picture: String? = nil, caption: String = "", text: String = "Der Steg ist fertig."
  ) -> Data {
    let subtitle = subtitle.map {
      #"<div class="txt11" style="text-align:center; margin-top:20px;"><b>\#($0)</b><br /></div>"#
    }
    let byline = byline.map {
      #"<div class="txt9" style="text-align:center; margin-top:20px;">( \#($0) )</div>"#
    }
    let picture = picture.map {
      """
      <div class="txt10" style="text-align:center; margin-top:20px;"><img src="\($0)" width=620 \
      height=442 style="border:1px solid #000000"><br /><i>\(caption)</i></div>
      """
    }
    return page(
      cell: """
        <div class="txt12" style="text-align:center; margin-top:20px;"><a name="anfang">\
        <b>\(title)</b></a><br /></div>\(subtitle ?? "")\(byline ?? "")\(picture ?? "")\
        <div class="txt11" style="text-align:justify; margin-top:20px;">\(text)</div>
        """)
  }

  /// The page with that content in the place of the article's.
  static func page(cell: String) -> Data {
    Data(
      """
      <!DOCTYPE HTML><html><head><title>Musterverein</title>
      <script type="text/javascript">document.write("<b>Skript</b>");</script></head><body>
      <ul id="navigation"><li><a href="index.php?section=nachr">Nachrichten</a></li></ul>
      <table><tr>
      <!--Anfang LinkeSpalte-->
      <td id="hintergrund0" width=821><img src="04logo/trans.gif" width=821 height=10 border=0>\
      <div><i>[ HOME / Nachrichten / Artikel ]</i></div>\
      <table id="anfang" align=center width=620><tr><td width=620 height=400 valign="top">\
      \(cell)</td></tr><tr><td width=640 valign="top"><div style="text-align:center;">\
      [&nbsp;<a class="rot10" href="#anfang">Anfang</a>&nbsp;]&nbsp;&nbsp;\
      [&nbsp;<a class="rot10" href="index.php?section=nachr&M=11&sort=nachr">Index</a>&nbsp;]\
      </div></td></tr></table></td>
      <!--Ende LinkeSpalte--></td>
      <!--Anfang RechteSpalte--><td><b>Rechts</b><!--Ende RechteSpalte--></td></tr></table>
      </body></html>
      """.utf8)
  }
}
