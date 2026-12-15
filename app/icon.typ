// App-Icon für Typstage: das Zeichen aus dem Logo (der Magic Move), ohne Schrift,
// auf dem macOS-Raster (1024er Leinwand, 824er Fläche, 100 Rand).
//
//   typst compile icon.typ build/icon.png --ppi 72
//   typst compile icon.typ build/icon-ios.png --ppi 72 --input ios=1
//   (danach einmal über JPEG wandeln: Apple lehnt iOS-Icons mit Alphakanal ab)
//
// Für iOS randlos und eckig: die Rundung setzt das System selbst.
#let ios = sys.inputs.at("ios", default: "0") == "1"
#set page(width: 1024pt, height: 1024pt, margin: 0pt, fill: none)
#let flaeche = if ios { 1024pt } else { 824pt }

#let dunkel = rgb("#23303f")
#let akzent = rgb("#eb5e28")

#place(dx: (1024pt - flaeche) / 2, dy: (1024pt - flaeche) / 2,
  rect(width: flaeche, height: flaeche, radius: if ios { 0pt } else { 185pt },
       fill: gradient.linear(rgb("#2e3d50"), dunkel, rgb("#1a2430"), angle: 90deg)))

// Proportionen wie in logo.typ, dort bei Versalhöhe 76,44 pt.
#let s0 = 470pt * (flaeche / 824pt) * (if ios { 0.9 } else { 1 })
#let k = s0 / (104 * 0.735) / 1pt
// Die Marke reicht links um den kleinsten Geist über das Quadrat hinaus;
// ihre ganze Breite wird mittig gestellt.
#let links = 2 * 27pt * k - (s0 - s0 * 0.44) / 2
#let x0 = 512pt - (s0 + links) / 2 + links
#let y0 = 512pt - s0 / 2
#for i in (0, 1) {
  let s = s0 * (0.44 + i * 0.2)
  place(dx: x0 - (2 - i) * 27pt * k - (s - s0) / 2,
        dy: y0 + (2 - i) * 16pt * k,
        rect(width: s, height: s, radius: s * 0.235,
             fill: akzent.transparentize(100% - (34% + i * 26%))))
}
#place(dx: x0, dy: y0, rect(width: s0, height: s0, radius: s0 * 0.235, fill: akzent))
