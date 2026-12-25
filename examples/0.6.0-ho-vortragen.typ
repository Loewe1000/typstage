// Handout example: two slides per PDF page, with room for notes.
// A talk whose order is decided in the room.
//
//   typst compile vortragen.typ vortragen.html --format html --features html
//   typst compile vortragen.typ vortragen.pdf
//
// A lesson on John Snow's map of Soho, 1854. Three slides ask the class a
// question, and whatever gets called out the teacher reveals with its digit --
// that is what `cue` is for. The spine of the hour is that the class reads the
// map itself before anybody says the word water, and a deck that dictates the
// order takes exactly that away.
//
// Everything else is built the ordinary way: `stagger(dim: true)` for a walk
// through an argument, `after: "dimmed"` for a sentence that stays quietly, and
// a speaker note on every slide. This deck is written for somebody who holds
// it.

#import "@preview/typstage:0.7.0": *

// The classroom theme, because there really is a classroom here.
#let t = themes.lesson

// Two meaning colours, fixed once and handed everywhere. Warm is always the
// dying, cool is always the water: the two things whose connection the lesson
// claims. Nothing else gets a colour of its own, or the map would carry a third
// signal that means nothing.
#let dead = rgb("#9c2f24")
#let water = t.accent
#let quiet = t.muted

#show: presentation.with(handout: 2,
  theme: t,
  title: [The Pump on Broad Street],
  subtitle: [How one map settled an argument about disease],
  author: [Science · Ms Achebe],
  date: [4 February 2026],
  // A cross-fade, not a push. On the map slide, layers appear at fixed places;
  // a slide that slides itself would make the room work out twice over what has
  // actually moved.
  transition: "fade",
)

// ═══════════════════════════════════════════════════════════════════════════
//  The map
// ═══════════════════════════════════════════════════════════════════════════
//
// Drawn in a box of fixed size, everything through `place`. `place` takes up no
// room, so a layer can appear without shifting what already stands -- and that
// is the condition for the digits being allowed to come in any order at all.
//
// Every layer carries *only its own contribution*: no street grid, no dot
// twice. Otherwise the layer set last would paint over the first, and it would
// do so no matter which order things are revealed in.

// The drawing space is 356 by 228. A factor rather than converted numbers: the
// coordinates below stay readable, and the map can be made larger or smaller in
// one single place. It is the heart of the lesson, so it takes two thirds of the
// slide, and its labels are set in points: they do not shrink with it.
#let zoom = 1.55
#let px(v) = v * zoom * 1pt
#let map-width = px(356)
#let map-height = px(228)

// A street as a pale band rather than a hairline: a map shows lanes, and the
// dead stand along their frontages.
#let street(x1, y1, x2, y2) = place(top + left, line(
  start: (px(x1), px(y1)), end: (px(x2), px(y2)),
  stroke: (paint: luma(88%), thickness: 8pt * zoom, cap: "round")))

// One piece of map at its place, and as a layer of the group "map".
//
// The `place` stands outside and `cue-layer` inside. It no longer has to: the
// package moves a `place` around a tracked element outward by itself, because
// a `place` measures nothing in either direction and is not in the flow, so the
// marker would otherwise stand at the flow's place instead of the content's --
// measured, the whole layer landed in the corner of the box instead of on its
// street. Written out here all the same, because it says what is meant: the
// piece belongs at that spot on the map. A point may carry as many layers as it
// likes, so every piece gets its own `place`.
#let on-map(nr, x, y, body, dx: 0pt, dy: 0pt) = place(
  top + left, dx: px(x) + dx, dy: px(y) + dy,
  cue-layer("map", nr, body))

// One death, given by its centre. `place` sets the top left corner, so the
// radius has to come off.
#let dot(nr, x, y, r: 4.3pt, fill: dead) = on-map(
  nr, x, y, dx: -r, dy: -r, circle(radius: r, fill: fill, stroke: none))

// A pump: a light ring with a core. Not a filled circle -- that would look like
// a very large death.
#let pump(nr, x, y, r: 10pt, fill: water) = on-map(
  nr, x, y, dx: -r, dy: -r,
  circle(radius: r, fill: white, stroke: 3.6pt + fill))

#let map-label(nr, x, y, body, fill: quiet, size: 15pt) = on-map(
  nr, x, y, text(size: size, fill: fill, weight: 700, body))

// A block of buildings, lightly tinted rather than solid: nothing underneath it
// may be hidden, and the dots around it have to carry on reading as dots.
#let building(nr, x1, y1, x2, y2, body) = on-map(nr, x1, y1, rect(
  width: px(x2 - x1), height: px(y2 - y1),
  fill: water.lighten(88%), stroke: 1.4pt + water.lighten(30%), radius: 2pt,
  inset: 0pt, align(center + horizon,
    text(size: 15pt, fill: water.darken(25%), weight: 700, body))))

// The dead, house by house along the frontage. The density falls with the
// distance to the pump -- that is the whole claim of the map, which is why these
// are real coordinates and not a scattered cloud.
#let deaths = (
  (130, 97), (142, 97), (152, 97), (160, 97), (167, 97), (173, 97),
  (180, 97), (186, 97), (193, 97), (202, 97), (212, 97), (224, 97),
  (240, 97),
  (134, 115), (148, 115), (158, 115), (165, 115), (171, 115), (178, 115),
  (184, 115), (191, 115), (199, 115), (208, 115), (220, 115), (234, 115),
  (121, 56), (121, 72), (121, 84), (121, 94), (121, 124), (121, 138),
  (121, 154), (103, 76), (103, 90), (103, 128), (103, 146),
  (253, 64), (253, 80), (253, 92), (253, 114), (271, 86), (271, 128),
  (162, 17), (192, 17), (227, 17), (152, 205), (187, 205), (217, 205),
  (57, 156), (312, 171),
)

// Snow's line of equal walking distance: beyond it another pump is nearer.
#let boundary = ((102, 36), (220, 26), (294, 68), (302, 148), (260, 192),
                 (160, 202), (90, 168), (80, 88))

#let map = block(width: map-width, height: map-height, {
  // The street plan. It stands there from the first step: the question is what
  // lies on it, not where Soho is.
  street(2, 26, 354, 26)
  street(2, 106, 354, 106)
  street(20, 196, 354, 196)
  street(37, 16, 37, 224)
  street(112, 4, 112, 224)
  street(262, 4, 262, 224)
  street(337, 4, 337, 208)
  place(top + left, dx: px(42), dy: px(102), box(height: px(8),
        align(horizon, text(size: 14pt, weight: 600, [Broad St]))))

  // Layers 1 to 5. They stand here in written order, but which one appears when
  // is decided by the digit. The source settles one thing only -- what lies over
  // what -- and that has to be fixed.
  deaths.map(((x, y)) => dot(1, x, y)).join()

  pump(2, 177, 106)
  // A leader from the pump down to its name. It starts below the row of houses,
  // or it would run through one of the dead.
  //
  // A rect and not a `line`: a rotated line is a frame without width, and a
  // tracked element without width is given no room in the browser -- measured,
  // the leader was missing there while it stood on paper.
  on-map(2, 176.4, 122, rect(width: 1.6pt, height: px(44), fill: water,
                             stroke: none))
  // The name sits well below the street rather than beside the pump: beside it
  // lie the dead, and a word on top of them would take the map's claim away.
  map-label(2, 137, 168, fill: water.darken(10%), [The pump])

  pump(3, 37, 26, r: 8pt, fill: quiet)
  pump(3, 337, 56, r: 8pt, fill: quiet)
  pump(3, 57, 196, r: 8pt, fill: quiet)
  pump(3, 314, 196, r: 8pt, fill: quiet)

  building(4, 212, 121, 254, 160, [Lion \ Brewery])
  building(4, 126, 46, 180, 92, [Workhouse])

  on-map(5, 0, 0, curve(
    stroke: (paint: water, thickness: 2.4pt, dash: "dashed"),
    fill: none,
    curve.move((px(boundary.first().at(0)), px(boundary.first().at(1)))),
    ..boundary.slice(1).map(((x, y)) => curve.line((px(x), px(y)))),
    curve.close(),
  ))
})


// ═══════════════════════════════════════════════════════════════════════════
//  The small drawings
// ═══════════════════════════════════════════════════════════════════════════
//
// Four flat pictures, one for each thing the argument hangs on: the barrel, the
// workhouse, the bottle, the pump. Drawn as SVG in the two meaning colours, so
// they need no file beside the deck.
#let drawing(w, h, body, height: 104pt) = image(
  bytes("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 " + str(w) + " " + str(h)
    + "' fill='none' stroke='" + t.ink.to-hex() + "' stroke-width='4' stroke-linejoin='round'"
    + " stroke-linecap='round'>" + body + "</svg>"),
  format: "svg", height: height)
#let blue = water.to-hex()
#let pale = water.lighten(75%).to-hex()
#let wood = rgb("#e3d3b8").to-hex()

#let barrel = drawing(120, 100, "<path d='M28 8h64q16 42 0 84h-64q-16-42 0-84z' fill='" + wood
  + "'/><path d='M22 30h76M22 70h76M47 8q-7 42 0 84M73 8q7 42 0 84'/>")
#let workhouse = drawing(150, 100, "<path d='M8 92V42l22-18 22 18V26l23-18 23 18v16l22-18 22 18v50z' fill='"
  + wood + "'/><path d='M2 92h146M64 92V68h22v24M22 54h14v14h-14zM114 54h14v14h-14zM68 36h14v14h-14z'/>")
#let bottle = drawing(70, 100, "<path d='M26 6h18v22q16 8 16 24v32q0 10-10 10H20q-10 0-10-10V52q0-16 16-24z' fill='white'/>"
  + "<path d='M10 56h50v28q0 10-10 10H20q-10 0-10-10z' fill='" + pale + "' stroke='none'/>"
  + "<path d='M26 6h18v22q16 8 16 24v32q0 10-10 10H20q-10 0-10-10V52q0-16 16-24zM22 14h26'/>")
#let street-pump = drawing(190, 260, "<path d='M60 60q0-34 32-34t32 34v170H60z' fill='" + pale
  + "'/><path d='M78 26V12h28v14M52 78h80M52 210h80M40 230h104v18H40z'/>"
  + "<path d='M60 104H34q-14 0-14 14v16'/><path d='M20 150v10M20 176v8' stroke='" + blue + "' stroke-width='6'/>"
  + "<path d='M124 96l34-10q10 0 10 12v92' stroke='" + blue + "' stroke-width='9'/><circle cx='168' cy='198' r='9' fill='"
  + blue + "' stroke='none'/><circle cx='92' cy='56' r='7' fill='white'/>", height: 250pt)


= Ten days in Soho

== Broad Street, September 1854

#speaker-note[
  Say the number and then stop talking. Someone always asks how many people
  lived there: about the same, street for street, as live in one block of flats
  today. That is what makes 500 in ten days the wrong sort of number.
]

#grid(
  columns: (auto, 1fr), column-gutter: 26pt, align: horizon,
  text(size: 5.2em, weight: 700, fill: dead, top-edge: "cap-height", bottom-edge: "baseline")[500+],
  text(size: 1.45em, weight: 600)[dead in ten days, \ all within 250 yards \ of one corner],
)

#v(0.7em)

#pause

#side-by-side(
  split: (1fr, 1fr),
  card(title: [What the parish did])[
    Cleared the drains, burned the bedding, whitewashed the walls. Three
    quarters of the street left.
  ],
  card(title: [What nobody could say])[
    Why it stopped where it stopped. Two streets on, just as poor and just as
    crowded, almost nobody died.
  ],
)

== What everybody already knew

#speaker-note[
  Read these out as if you believed them, because the people who held them
  were not fools. The class will want to laugh at bad air; do not let them
  until the last line is up.
]

// `dim: true` turns the stagger into a walk: the sentence being spoken about
// stands there, the ones before it stay legible. For an argument built up step
// by step that is exactly right -- nobody should have forgotten the beginning by
// the time the conclusion arrives.
#stagger(dim: true, spacing: 0.9em)[
  - Disease rises off filth as a smell: a *miasma*.
  - It is heaviest in low ground, along the sewers.
  - The low ground is where the poorest live.
  - And there the dying is worst. So: clean the air.
]

// The last point dims along with the rest as soon as the slide has a further
// step after it. That is wanted here: the box is the objection, and by then the
// walk has moved past the whole argument.
#anim(callout(title: [Every line of that is checkable])[
  It fits the map, it fits who dies, it fits the smell. A theory that fits
  everything you can see is hard to argue with.
], at: 5, enter: "fade-up")

== What do you see?

#speaker-note[
  Ask the question, then be quiet for a count of ten. Whatever gets called out,
  press its digit -- 1 to 5, in whatever order they come; the right arrow takes
  the next one nobody has named yet, so you can always move on. Do not correct
  the order: if the brewery comes first, the brewery comes first, and the map
  is the same map either way. One more thing, if anyone in the room has "reduce
  motion" switched on: opacity stays and travel goes, so the points stop rising
  and simply fade in, while the map layers were plain fades to begin with.
  Nothing on this slide is carried by the movement.
]

// The group stands on the left and therefore *before* the map. That is not a
// matter of taste: a layer looks up which step its point was given, and finds
// nothing if it is set first. Here the column order settles it.
#side-by-side(
  split: (1fr, map-width),
  gutter: 14pt,
  align: horizon,
  text(0.92em, cue("map")[
    - The deaths crowd one street
    - A *pump* in the middle
    - Few near other pumps
    - Two buildings almost spared
    - Inside the line, this pump is nearest
  ]),
  map,
)


= Four ways to explain a map

== Say one. Any one.

#speaker-note[
  This is the slide where you take suggestions and take them seriously. Press
  the digit for whatever they name; the question that goes with it comes up on
  its own, and that question is for them, not for you to answer. If nobody
  says water, do not lead them to it -- number 4 is still there when the other
  three have run out.
]

// A table with four empty rows: the class sees how many answers there is room
// for, and none of what they are. Each row takes one point of the group, `nr:`
// says which, and the question beside it hangs on the same number. It therefore
// travels with it, without having to be linked.
#let question(nr, body) = cue-layer("why", nr, body)
#let claim(nr, body) = cue("why", nr: nr, text(weight: 700, body))
#table(
  columns: (1fr, 1.5fr),
  inset: (x: 14pt, y: 18pt),
  align: horizon,
  table.header([Somebody says], [Then ask]),
  claim(1)[Bad air], question(1)[Why does it stop at the parish line?],
  claim(2)[Something they ate], question(2)[Why one street, not one shop's customers?],
  claim(3)[Poverty], question(3)[Why not the workhouse, poorest of all?],
  claim(4)[The water], question(4)[Can the pump explain who *lived*?],
)

== The three that do not fit

#speaker-note[
  Three places break the pattern. Let them pick which one to open, and open it:
  the order genuinely does not matter, because each one is a whole argument by
  itself. Hold the brewery until last if you can -- free beer is the line they
  will repeat at home, and it is also the cleanest experiment on the slide.
]

// Three tiles, each on its point. They hold their place open even while nobody
// has called them out, as a dashed outline, so nothing jumps whichever order the
// reveals come in.
#let place-name(nr, body) = cue("odd", nr: nr,
  align(center, text(weight: 700, body)))
#let tile(picture, head, note, height: auto) = block(
  width: 100%, height: height, inset: (x: 12pt, y: 14pt), radius: 6pt,
  fill: t.surface, stroke: 1pt + t.border,
  align(center, stack(
    picture, 18pt,
    text(size: 1.5em, weight: 700, fill: dead, head), 14pt,
    text(size: 0.86em, note),
  )),
)

#let cases = (
  (barrel, [0 of 70 died], [Own well, and free beer. Nobody drank from the street.]),
  (workhouse, [5 of 535 died], [Own well inside the walls. The poorest people on the map.]),
  (bottle, [1 died], [Three miles off. A cart brought her Broad Street water.]),
)

// Measure all three at their actual column width, including inset and wrapping.
// Reserving the tallest card keeps both edges aligned in every reveal order,
// and exposes the real height to the slide's overflow check.
#layout(size => {
  let column = (size.width - 28pt) / 3
  let height = calc.max(..cases.map(c => measure(tile(..c), width: column).height))
  grid(
    columns: (1fr, 1fr, 1fr), column-gutter: 14pt, row-gutter: 12pt,
    place-name(1)[The Lion Brewery],
    place-name(2)[The workhouse],
    place-name(3)[A widow in Hampstead],
    ..cases.enumerate().map(((i, c)) => block(
      width: 100%, height: height, radius: 6pt,
      stroke: (paint: t.border, thickness: 1pt, dash: "dashed"),
      cue-layer("odd", i + 1, tile(..c, height: height)))),
  )
})

== What is left standing

#speaker-note[
  Three sentences step back here rather than disappear. That is deliberate:
  the class has to see all four claims at once at the end, with three of them
  quiet, or the last line looks like an assertion instead of a remainder.
]

// `after: "dimmed"` wants a range that ends: `at: "1-3"` is one, `at: 1` would
// run to the end of the slide and have no after to rest in. The sentence steps
// back instead of leaving -- muted, in the same place, in the same colour.
#let verdict(name, body, fill: t.surface, colour: t.ink) = block(
  width: 100%, fill: fill, radius: 6pt, inset: (x: 16pt, y: 17pt),
  grid(columns: (112pt, 1fr), column-gutter: 14pt, align: horizon,
    text(size: 1.25em, weight: 700, fill: colour, name), text(fill: colour, body)))
#stack(
  spacing: 11pt,
  anim(at: "1-3", after: "dimmed", verdict([Bad air])[
    Then all three exceptions are pure coincidence.
  ]),
  anim(at: "2-3", after: "dimmed", verdict([Food])[
    Then it would follow one shop's customers, not a street.
  ]),
  anim(at: "3", after: "dimmed", verdict([Poverty])[
    Then the workhouse would have been the worst place of all.
  ]),
  anim(at: "4-", enter: "fade-up", verdict([Water], fill: water, colour: white)[
    The only one of the four that explains all three.
  ]),
)


= The handle

== 7 September: Snow at the parish board

#speaker-note[
  He had no germ, no microscope picture, nothing to hold up. What he had was
  this map and the three places that broke it. They gave him the handle
  anyway, and that is worth a sentence: they were not convinced, they were
  out of better ideas.
]

#side-by-side(
  split: (1fr, 170pt),
  gutter: 30pt,
  align: horizon,
  stack(
    spacing: 16pt,
    card(title: [What he brought])[
      A map with a dot for every death. And the brewery, the workhouse and the
      widow, written out.
    ],
    card(title: [What he did not bring])[
      Any idea what was in the water. The germ was identified thirty years later.
    ],
  ),
  align(center, street-pump),
)

#pause

#align(center, statement(color: water, size: 1.4em, above: 0.2em, below: 0pt, strong[
  On 8 September the pump handle came off.
]))

== What the handle did not do

#speaker-note[
  Expect someone to feel cheated by this slide. Good. The story they have
  heard before is that the handle stopped the outbreak, and the chart says it
  cannot have. Snow said so himself, in print, about his own case.
]

// Attacks per day, from Snow's own table. The numbers stand here and not in a
// sentence, because otherwise the slide would merely assert what it is meant to
// show: the curve falls long before 8 September.
#let days = (
  ("31", 56), ("1", 143), ("2", 116), ("3", 54), ("4", 46), ("5", 36),
  ("6", 20), ("7", 28), ("8", 12), ("9", 11), ("10", 5),
)
#let bar-width = 58pt
#let gap = 12pt
#let tall = 176pt

#align(center, block(
  width: (bar-width + gap) * days.len() - gap,
  height: tall + 24pt,
  {
    place(top + left, grid(
      columns: (bar-width,) * days.len(),
      rows: (tall, auto),
      column-gutter: gap,
      row-gutter: 6pt,
      align: center + bottom,
      ..days.map(((tag, n)) => stack(
        spacing: 5pt,
        text(size: 15pt, weight: 700, top-edge: "cap-height", bottom-edge: "baseline", str(n)),
        rect(
          width: 100%, height: n / 143 * (tall - 18pt), stroke: none,
          // Pale from 8 September on: from there the number runs on without the
          // handle, and the colour must not claim it runs on because of it.
          fill: if int(tag) >= 8 and tag != "31" { dead.lighten(60%) } else { dead },
        ),
      )),
      ..days.map(((tag, n)) => text(size: 15pt, fill: quiet, tag)),
    ))
    // The line at 8 September, on the gap before the ninth bar. The box around
    // it is needed: a rotated line is a frame without width, and a tracked
    // element without width is given no room in the browser -- measured, the
    // line was missing there.
    place(top + left, dx: (bar-width + gap) * 8 - gap / 2 - 1pt,
          anim(at: 2, enter: "fade", box(
            width: 190pt, height: tall, {
              place(top + left, dx: 1pt, line(
                length: tall, angle: 90deg,
                stroke: (paint: water, thickness: 2.4pt, dash: "dashed")))
              place(top + left, dx: 12pt, dy: 30pt,
                align(left, text(fill: water, weight: 700)[8 September: \ handle off]))
            })))
  },
))

#align(center, text(size: 16pt, fill: quiet)[
  new attacks per day, 31 August to 10 September 1854
])

#v(0.3em)

#anim(at: 2, enter: "fade-up")[
  By then most of the street had fled, and attacks had fallen for a week.
]

#anim(at: 3, enter: "fade-up")[
  #text(fill: dead, weight: 700)[So the handle proves nothing.] Snow wrote that
  himself.
]

== The proof was in the pipes

#speaker-note[
  This is the payoff, and it is not the famous bit, which is exactly why it is
  worth the time. Same streets, same houses, often the same landlord. The only
  difference between a family that died and a family that did not was which
  company had laid the pipe, and nobody chose that.
]

// One bar per company on one scale, so the numbers can be compared by eye
// before anybody reads them. Rows of a `grid` and not of a `table`, each one an
// `anim`.
#let row(name, note, n, colour: t.ink) = grid(
  columns: (262pt, 1fr), column-gutter: 16pt, align: horizon,
  [#text(weight: 700, fill: colour, name) \ #text(size: 0.8em, note)],
  grid(
    columns: (auto, auto), column-gutter: 12pt, align: horizon,
    rect(width: n / 315 * 400pt, height: 40pt, fill: colour, stroke: none),
    text(size: 1.5em, weight: 700, fill: colour, str(n)),
  ),
)

#anim(at: 1)[Same streets, two companies: *deaths per 10,000 houses*]

#v(0.3em)

#anim(at: 2, enter: "fade-right",
  row(colour: dead, [Southwark & Vauxhall], [water taken inside London], 315))
#anim(at: 3, enter: "fade-right",
  row(colour: water, [Lambeth], [water taken upstream since 1852], 37))
#anim(at: 4, enter: "fade-right",
  row(colour: quiet, [The rest of London], [all other suppliers], 59))

#v(0.2em)

#anim(at: 5, callout(title: [Nobody chose their pipe])[
  Everything is shared except the water, so only the water is left.
], enter: "fade-up")

== What a map cannot do on its own

#speaker-note[
  Land this and stop. The map is the famous object, but on its own it is a
  picture of where, and where is not why. What made it an argument was three
  places that ought to have died and did not.
]

#text(size: 1.12em, stagger(start: 1, spacing: 0.95em)[
  - A pattern tells you *where* to look, not *why* it is there.
  - It becomes evidence when the cases that should break it do not.
  - Snow had three such cases, and then two water companies.
])

#pause

#v(0.8em)

#callout(title: [Thirty years later])[
  In 1884 Robert Koch identified the germ. Snow had been dead for 26 years.
]

== Before Thursday

#speaker-note[
  The second one is the real task. Anyone can find a cluster; the question is
  what would have to be true for it to be a coincidence, and how you would
  find out.
]

// `Task` as the first word gives the box the colour of a task.
#stagger(start: 1, spacing: 14pt,
  callout(title: [Task A: the brewery])[
    What is held constant, and what is varied? Explain it in your own words.
  ],
  callout(title: [Task B: the news])[
    Find a cluster: illness, accidents, exam results. Name one check that would
    break it.
  ],
  callout(kind: "goal", title: [Hand in])[
    One paragraph on A or B, on paper.
  ],
)
