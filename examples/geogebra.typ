// GeoGebra — the bridge at work, in one file.
//
//   typst compile geogebra.typ geogebra.html --format html --features html
//   typst compile geogebra.typ geogebra.pdf
//
// The construction is built by GeoGebra, the dramaturgy comes from the slides.
// The `ggb-*` calls sit in the body of the slide they belong to — that is
// where they are collected. They are not visible themselves.
//
// Not shipped with the package (see `exclude` in typst.toml).

#import "@preview/typstage:0.7.0": *
#import "@preview/cetz:0.5.2"

// One height for all three frames, and the drawings on paper as tall as the
// frame lets them be. The text beside a figure names it; the figure is the slide.
#let tall = 300pt

// The colours of the theme, so that the drawing on paper and the curve in the
// applet match the slide around them.
#let accent = themes.default.accent
#let dark = themes.default.strong

#let live = "https://www.geogebra.org/calculator"

#presentation(
  title: [GeoGebra in typstage],
  subtitle: [Remote-controlled applets — and what stands in the PDF],
  author: [typstage],
  transition: "fade",

  slide([Remote controlled], {
    grid(
      columns: (450pt, 1fr),
      gutter: 28pt,
      align: horizon,
      geogebra(app: "classic", perspective: "G",
               width: 100%, height: tall,
               // On paper there is no applet: a drawing of our own goes here,
               // and a link to the live one.
               fallback: cetz.canvas(length: 76pt, {
                 import cetz.draw: *
                 line((-2.7, 0), (2.7, 0), stroke: 1.2pt + luma(55%),
                      mark: (end: ">", fill: luma(55%)))
                 line((0, -0.5), (0, 2.75), stroke: 1.2pt + luma(55%),
                      mark: (end: ">", fill: luma(55%)))
                 line(..range(0, 49).map(i => {
                   let x = -2.2 + i * 4.4 / 48
                   (x, 0.5 * x * x)
                 }), stroke: accent + 4pt)
                 content((0.15, 2.1), anchor: "west",
                         text(size: 22pt, fill: accent)[$f(x) = a x^2$])
               }),
               link: live),
      stagger[
        - A step sends its jobs: $a = 3$
        - The next one: $a = -2$
        - Last, $a = 1$ and the colour of the slide
      ],
    )

    ggb-run("a=1", "f(x)=a*x^2", at: "1-")
    // Fix the colour right away: on rebuild GeoGebra would otherwise hand out
    // the next palette colour, and paging back would look different.
    ggb-style("f", at: "1-", color: dark, thickness: 3)
    ggb-set((a: 3), at: 2)
    ggb-set((a: -2), at: 3)
    ggb-style("f", at: 4, color: accent, thickness: 4)
    ggb-set((a: 1), at: 4)
  }),

  slide([Viewport and animation], {
    grid(
      columns: (450pt, 1fr),
      gutter: 28pt,
      align: horizon,
      geogebra(app: "classic", perspective: "G",
               grid: false, axes: false, width: 100%, height: tall,
               // The last step of the run, drawn by hand: the circle the point
               // has traced, and the radius where the trace was stopped. An
               // empty grey box would say nothing to a reader on paper.
               fallback: cetz.canvas(length: 51pt, {
                 import cetz.draw: *
                 line((-2.5, 0), (2.5, 0), stroke: 1.2pt + luma(65%))
                 line((0, -2.5), (0, 2.5), stroke: 1.2pt + luma(65%))
                 line(..range(0, 65).map(i => {
                   let a = i * 2 * calc.pi / 64
                   (2 * calc.cos(a), 2 * calc.sin(a))
                 }), stroke: luma(45%) + 2.4pt)
                 let a = 1.047
                 let px = 2 * calc.cos(a)
                 let py = 2 * calc.sin(a)
                 line((0, 0), (px, py), stroke: dark + 4pt)
                 content((px / 2 - 0.12, py / 2 + 0.12), anchor: "south-east",
                         text(size: 22pt, fill: dark)[$s$])
                 content((px + 0.18, py + 0.08), anchor: "south-west",
                         text(size: 22pt, fill: accent)[$P$])
                 circle((px, py), radius: 0.18, fill: accent, stroke: none)
               }),
               link: live),
      stagger[
        - The construction
        - Viewport and colours
        - An animation with a trace
      ],
    )

    // Step 1 is the empty applet; the bullets come on steps 2, 3 and 4, and
    // each stage carries the number of the bullet that names it.
    ggb-run(at: "2-",
            "k: x^2+y^2=4", "t=Slider(0,6.283,0.01)",
            "P=(2cos(t),2sin(t))", "s=Segment((0,0),P)")
    ggb-hide("P", "s", "t", at: "2-")
    // The frame is 450 by 300 and the viewport has the same ratio: one that did
    // not match would stretch an axis and make an ellipse of the circle.
    ggb-view(at: 3, x: (-3.9, 3.9), y: (-2.6, 2.6), grid: false)
    ggb-show("P", "s", at: 3)
    ggb-style("P", at: 3, color: accent, point-size: 6)
    ggb-style("s", at: 3, color: dark, thickness: 3)
    ggb-animate("t", at: 4, speed: 1.2, trace: ("P",))
  }),

  slide([Drawing instead of jumping], {
    grid(
      columns: (450pt, 1fr),
      gutter: 28pt,
      align: horizon,
      geogebra(app: "classic", perspective: "G",
               grid: false, axes: false, width: 100%, height: tall,
               // What the three steps have drawn once they are done: the
               // segment, the arc it swung, and the triangle that closes on
               // them. The arc as a polyline, because which of the two halves
               // `arc` makes of a pair of angles has to be looked up.
               fallback: cetz.canvas(length: 92pt, {
                 import cetz.draw: *
                 line(..range(0, 25).map(i => {
                   let a = i * 1.047 / 24
                   (2.6 * calc.cos(a), 2.6 * calc.sin(a))
                 }), stroke: (paint: luma(55%), thickness: 2.4pt,
                              dash: "dashed"))
                 line((0, 0), (4, 0), (1.5, 2.6), close: true,
                      fill: accent.transparentize(82%), stroke: accent + 4pt)
                 line((0, 0), (4, 0), stroke: dark + 5pt)
                 content((-0.08, -0.08), anchor: "north", text(size: 22pt)[$A$])
                 content((4.08, -0.08), anchor: "north", text(size: 22pt)[$B$])
                 content((1.5, 2.7), anchor: "south", text(size: 22pt)[$C$])
               }),
               link: live),
      stagger[
        - The segment grows
        - The arc swings across
        - The triangle closes
      ],
    )

    // GeoGebra's own animation runs back and forth for ever. Drawing needs the
    // opposite — once from 0 to 1 and then stop — so `ggb-tween` counts the
    // value up frame by frame and the construction grows with it.
    ggb-run(at: "1-",
            "t_1=0", "t_2=0",
            "A=(0,0)", "B=(4,0)", "C=(1.5,2.6)",
            "s=Segment(A,(4*t_1,0))",
            "b=CircularArc(A,A+(2.6,0),Rotate(A+(2.6,0),0.0001+1.047*t_2,A))",
            "d=Polygon(A,B,C)")
    ggb-hide("b", "d", "C", at: "1-")
    ggb-view(at: "1-", x: (-1, 5.3), y: (-0.8, 3.4))
    ggb-style("s", at: "1-", color: dark, thickness: 5)
    ggb-style("b", at: "1-", color: luma(55%), thickness: 3, line-style: 2)
    ggb-style("d", at: "1-", color: accent, filling: 0.18, thickness: 4)

    // The first stroke waits for step 2, and not only because its bullet does:
    // on step 1 a tween is never seen, entering the slide puts it at its end.
    ggb-tween("t_1", at: 2, to: 1, duration: 700)
    ggb-tween("t_2", at: 3, to: 1, duration: 800)
    ggb-show("b", at: 3)
    ggb-show("d", "C", at: 4)
  }),
)
