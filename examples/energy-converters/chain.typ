// Energy chain: arrows are forms of energy, boxes are converters
#import "@preview/typstage:0.7.0": anim
#let ink = rgb("#1c2230")
#let energies = (
  chemical: ([chemical\ energy], rgb("#3c8a52"), white),
  thermal: ([thermal\ energy], rgb("#c9382e"), white),
  kinetic: ([kinetic\ energy], rgb("#1f5fa8"), white),
  elastic: ([elastic\ energy], rgb("#6f4a9e"), white),
  electrical: ([electrical\ energy], rgb("#f2b632"), ink),
  radiant: ([radiant\ energy], rgb("#ffe98a"), ink),
)
#let words(size, f, b) = { set par(leading: 0.35em, justify: false); set align(center + horizon); text(size: size, weight: 600, fill: f, hyphenate: false, b) }
#let arrow-shape(color, width, height, body, tip: 15pt) = box(width: width, height: height, {
  place(top + left, polygon(fill: color, stroke: none, (0pt, 0pt), (width - tip, 0pt), (width, height/2), (width - tip, height), (0pt, height), (tip*0.7, height/2)))
  place(top + left, dx: tip*0.7, box(width: width - tip*1.5, height: height, body))
})
#let energy(form, width, height, size) = {
  if type(form) == array {
    // two forms of energy leave the converter: two flat arrows, one above the other
    stack(spacing: 4pt, ..form.map(a => {
      let (t, c, f) = energies.at(a)
      arrow-shape(c, width, (height - 4pt)/2, tip: 10pt, words(calc.max(size*0.94, 14pt), f, if a == "thermal" [heat] else if a == "radiant" [light] else { t }))
    }))
  } else { let (t, c, f) = energies.at(form); arrow-shape(c, width, height, words(size, f, t)) }
}
#let converter(t, width, height, size) = box(width: width, height: height, fill: white, stroke: 1.6pt + ink, radius: 4pt, words(size, ink, t))
/// links: alternately a form of energy (key) and a converter (content); steps: from which click on
/// Device above, chain below
#let device-slide(picture, below, from: 282pt) = block(width: 100%, height: from + 50pt, { place(top + left, picture); place(top + center, dy: from, below) })
#let chain(links, steps, e: 132pt, w: 150pt, height: 50pt, size: 16pt, gap: 7pt) = align(center, stack(dir: ltr, spacing: gap,
  ..links.zip(steps).map(((x, s)) => {
    let b = if type(x) == content { converter(x, w, height, size) } else { energy(x, e, height, size) }
    anim(b, at: s, enter: if type(x) == content { "scale" } else { "fade-right" })
  })))
