// GeoGebra from the speaker's side.
//
//   typst compile geogebra-sprecher.typ geogebra-sprecher.html --format html --features html
//   typst compile geogebra-sprecher.typ geogebra-sprecher.pdf
//
// The other example deck shows the slides driving the applet. This one shows
// the hand driving it: press `n` for the speaker window, `m` there for the
// pointer, and the construction in front of you is the live one. What comes of
// it goes to the canvas by itself.
//
// Not shipped with the package (see `exclude` in typst.toml).

#import "@preview/typstage:0.7.0": *

#let live = "https://www.geogebra.org/calculator"

// The theme in a variable, because the applet needs one colour out of it. The
// package's `paper` is the global default and not the theme's, so an applet
// left to `background: auto` would sit as a faintly grey box on this deck's
// white.
#let t = themes.lesson
#let accent = t.accent
#let dark = t.strong

// The applet gets a fixed width here rather than `100%`, and the viewport it
// is given has the same ratio. `ggb-view` sets the x and the y range
// separately, so a range that does not match the box stretches one axis: a
// circle becomes an ellipse and a right angle stops looking like one. 485 by
// 300 is 1.617 to one, and so is 8.4 by 5.2.
#let kasten = (breite: 485pt, hoehe: 300pt)

#presentation(
  theme: t,
  title: [Dragging in front of the class],
  subtitle: [A GeoGebra construction, operated from the speaker window],
  author: [typstage],
  transition: "fade",

  slide([Where the hand is], {
    v(1fr)
    side-by-side(
      split: (1fr, 1fr),
      callout(title: [Two keys])[
        `n` opens the speaker window. That one goes in front of you, the first
        one on the projector.

        `m` there swaps the pen for the pointer. From then on you are working in
        the applet on your screen.
      ],
      stagger[
        - The speaker window runs a second live copy of every applet.
        - Drag a point, push a slider, pan the view: the canvas follows.
        - Only what a hand touched travels. An animation runs on both sides by
          itself.
      ],
    )
    v(1fr)
  }, note: [
    Open the second window before you start talking, not while they watch.
    The applet needs a moment to load in both, and the room does not need to
    see that.
  ]),

  slide([The angle that will not move], {
    v(1fr)
    grid(
      columns: (kasten.breite, 1fr),
      gutter: 20pt,
      align: horizon,
      geogebra("thales", width: kasten.breite, height: kasten.hoehe,
               grid: false, background: t.paper, link: live,
               // On paper there is no dragging, so the fallback is the picture
               // at one position of C, drawn by Typst itself.
               fallback: {
                 let r = 182pt
                 let bogen = range(0, 61).map(i => {
                   let w = i / 60.0 * calc.pi
                   (r * calc.cos(w), -r * calc.sin(w))
                 })
                 let c = (r * calc.cos(1.05), -r * calc.sin(1.05))
                 box(width: 2 * r, height: r + 36pt, {
                   place(dx: r, dy: r, curve(
                     stroke: 2.4pt + luma(45%),
                     curve.move(bogen.first()),
                     ..bogen.slice(1).map(curve.line),
                   ))
                   place(dx: r, dy: r, curve(
                     stroke: 4pt + accent,
                     curve.move((-r, 0pt)), curve.line(c), curve.line((r, 0pt)),
                   ))
                   place(dx: r, dy: r, line(start: (-r, 0pt), end: (r, 0pt),
                                            stroke: 2.4pt + luma(45%)))
                   for (p, name, dx, dy) in (((-r, 0pt), $A$, -8pt, 12pt),
                                             ((r, 0pt), $B$, -8pt, 12pt),
                                             (c, $C$, 8pt, -28pt)) {
                     place(dx: r + p.at(0) - 6pt, dy: r + p.at(1) - 6pt,
                           circle(radius: 6pt, fill: if name == $C$ { accent }
                                                     else { luma(35%) }))
                     place(dx: r + p.at(0) + dx, dy: r + p.at(1) + dy, name)
                   }
                   // The right angle, as a square whose sides lie on the two
                   // sides of the triangle.
                   let hin(q, l) = {
                     let (x, y) = (q.at(0) - c.at(0), q.at(1) - c.at(1))
                     let n = calc.sqrt(calc.pow(x / 1pt, 2) + calc.pow(y / 1pt, 2))
                     (x / n * l, y / n * l)
                   }
                   let (u, v) = (hin((-r, 0pt), 22), hin((r, 0pt), 22))
                   place(dx: r, dy: r, curve(
                     fill: dark.transparentize(75%), stroke: 2pt + dark,
                     curve.move(c),
                     curve.line((c.at(0) + u.at(0), c.at(1) + u.at(1))),
                     curve.line((c.at(0) + u.at(0) + v.at(0), c.at(1) + u.at(1) + v.at(1))),
                     curve.line((c.at(0) + v.at(0), c.at(1) + v.at(1))),
                     curve.close()))
                   place(dx: r + c.at(0) + u.at(0) * 1.6 + v.at(0) * 1.6 - 18pt,
                         dy: r + c.at(1) + u.at(1) * 1.6 + v.at(1) * 1.6 - 2pt,
                         $90degree$)
                 })
               }),
      stagger(start: 2)[
        - The half circle over #math.italic[AB]
        - #math.italic[C] on it, and the two sides
        - the angle at #math.italic[C], with its value
        - a trace behind #math.italic[C]
      ],
    )

    // Step 1 is the empty applet. Each construction stage starts together
    // with its caption at steps 2–5 (the stagger start is explicit above).
    // The construction. `Point(k)` is a point on a path: it can be dragged,
    // but only along the half circle, which is exactly the freedom the
    // statement is about.
    ggb-run(at: "2-", "A=(-3,0)", "B=(3,0)", "k=Semicircle(A,B)")
    // The grid is switched off twice on purpose: once for the applet as it is
    // built, and once here, because the perspective brings its own settings
    // along and would put it back.
    ggb-view(at: "1-", x: (-4.2, 4.2), y: (-1.0, 4.2), grid: false)
    ggb-style("k", at: "2-", color: luma(45%), thickness: 3)
    // Festgehalten, und das ist keine Kosmetik. A und B spannen den Durchmesser
    // auf; wer sie mitzieht, verschiebt den ganzen Halbkreis, und das ist genau
    // das, was hier nicht gezeigt werden soll. Frei bleibt allein C, und damit
    // greift eine Hand auf dieser Folie immer das Richtige.
    ggb-style("A", "B", at: "2-", color: luma(35%), point-size: 4, fixed: true)

    // `Point(k)` and not `Point(k, 0.3)`. The second form pins the point to
    // that parameter and makes it dependent: it draws in the same place and
    // `isMoveable` then answers false, so no hand can take it. Where it
    // starts is said afterwards with `position:`, which for a point on a path
    // means the nearest place on the path.
    ggb-run(at: 3, "C=Point(k)", "u=Segment(A,C)", "v=Segment(C,B)")
    ggb-style("C", at: 3, color: accent, point-size: 7,
              position: (1.72, 2.46))
    ggb-style("u", "v", at: 3, color: accent, thickness: 4)

    ggb-run(at: 4, "w=Angle(A,C,B)")
    // Label mode 2 is the value alone: the room is meant to read 90°, not "w".
    ggb-style("w", at: 4, color: dark, filling: 0.25, label: true,
              label-mode: 2)

    ggb-style("C", at: 5, trace: true)
    v(1fr)
  }, note: [
    Step 5 is the one to hold. Press `m`, take C and walk it slowly from one
    end to the other. The number stays at 90 the whole way, and the trace
    draws the half circle back as you go. Say the sentence while you are
    moving, not after.

    If someone asks what happens below the line: let go, page back one step
    and build the other half with them.
  ]),

  slide([A family you can push], {
    v(1fr)
    grid(
      columns: (kasten.breite, 1fr),
      gutter: 20pt,
      align: horizon,
      geogebra("family", width: kasten.breite, height: kasten.hoehe,
               grid: false, background: t.paper, link: live,
               fallback: {
                 // The viewport of the applet, 8.4 by 5.2, at 52 pt to the unit
                 // and a little cropped, with a = 1 and b = −1.
                 let e = 52pt
                 let ort(x, y) = ((x + 4) * e, (2.6 - y) * e)
                 let punkte = range(0, 61).map(i => {
                   let x = -1.86 + i * 3.72 / 60
                   ort(x, x * x - 1)
                 })
                 box(width: 8 * e, height: 4.6 * e, {
                   place(line(start: ort(-4, 0), end: ort(4, 0),
                              stroke: 1.6pt + luma(50%)))
                   place(line(start: ort(0, -1.9), end: ort(0, 2.6),
                              stroke: 1.6pt + luma(50%)))
                   place(curve(stroke: 4pt + accent,
                               curve.move(punkte.first()),
                               ..punkte.slice(1).map(curve.line)))
                   for x in (-1, 1) {
                     let (px, py) = ort(x, 0)
                     place(dx: px - 6pt, dy: py - 6pt, circle(radius: 6pt, fill: dark))
                   }
                   place(dx: 6.05 * e, dy: 0.1 * e, $f(x) = a x^2 + b$)
                 })
               }),
      stagger(start: 2)[
        - Two sliders, one parabola
        - $a$ turns it over and stretches it
        - $b$ lifts the whole thing
        - the roots follow
      ],
    )

    // The first caption and the sliders appear together on step 2;
    // the roots belong to the fourth caption, on step 5.
    // The fifth argument of `Slider` is its width in pixels. Left out, the
    // bar reaches across a third of the plane and lies over the curve.
    ggb-run(at: "2-", "a=Slider(-2,2,0.1,1,130)", "b=Slider(-3,3,0.1,1,130)",
            "f(x)=a*x^2+b")
    ggb-view(at: "1-", x: (-4.2, 4.2), y: (-2.6, 2.6), grid: false)
    ggb-set((a: 1, b: -1), at: "2-")
    // A slider made by the `Slider` command sits at an absolute position on
    // the screen, so `position:` counts in pixels of the applet and not in
    // coordinates of the plane. Measured: written as (-3.9, 2.2) both landed
    // in the same corner on top of one another.
    ggb-style("a", at: "2-", position: (16, 232), label: true, label-mode: 1,
              color: dark)
    ggb-style("b", at: "2-", position: (16, 274), label: true, label-mode: 1,
              color: dark)
    ggb-style("f", at: "2-", color: accent, thickness: 4)

    // `Root` gives every root there is, and an empty list where there is
    // none. That is the whole lesson of the fourth bullet: push `b` up and
    // the two points meet, touch and are gone.
    ggb-run(at: 5, "N=Root(f)")
    ggb-style("N", at: 5, color: dark, point-size: 6)
    v(1fr)
  }, note: [
    Push `a` down through zero first and let them watch it turn over. Then `b`,
    and stop at the moment the curve lifts off the axis: that is where the
    roots go away, and it is easier to see than to say.

    The sliders are numbers, so what crosses to the canvas is one value each.
  ]),

  slide([What travels, and what does not], {
    v(1fr)
    side-by-side(
      split: (1fr, 1fr),
      card(title: [It travels])[
        - A dragged point, as its coordinates
        - A slider, as its value
        - A new, deleted or renamed object: the whole construction
        - Panning and zooming
      ],
      callout(title: [It does not last], kind: "warning")[
        A step change resets both copies and replays the jobs of the slide.

        Page on, and the construction is back where the deck put it.
      ],
    )
    v(1fr)
  }, note: [
    If you want a position to survive, put it in the deck with `ggb-set` and
    drag from there. The hand is for showing, the file is for keeping.
  ]),
)
