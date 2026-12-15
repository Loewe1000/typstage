// Three machines that run on the slide: `model()` draws them on a canvas, looks
// through their housing and keeps them turning from one slide to the next.
//
//   typst compile --root . examples/energy-converters.typ energy-converters.pdf
//   typst compile --root . --format html --features html examples/energy-converters.typ energy-converters.html
//
// The drawing is in energy-converters/parts.typ, what makes it move in
// energy-converters/motion.js.

#import "@preview/typstage:0.5.1": *
#import "energy-converters/devices.typ": device, still-of
#import "energy-converters/chain.typ": chain, device-slide

#set text(lang: "en")

// The title slide of `labor` with the steam engine underneath
#let with-engine(t, s, geo) = {
  (themes.labor.title-slide)(t, s, geo)
  place(bottom + right, dx: -32pt, dy: -16pt, still-of("steam", (0.0, -0.3, 17.2, 7.7), 340pt, 152pt))
}
#show: presentation.with(
  theme: themes.labor + (title-slide: with-engine),
  accent: rgb("#1f5fa8"),
  title: [Energy converters],
  subtitle: [Crank generator, wind-up car and steam engine],
  transition: "fade",          // same device: the camera simply travels on
  transition-duration: 450,
)

// Camera positions in the units of the drawing: left, bottom, right, top
#let whole-generator = (-0.9, -1.0, 11.5, 5.0)
#let whole-car = (-1.3, -0.65, 10.9, 4.75)
#let whole-engine = (0.0, -0.3, 17.2, 7.75)
#let full = (width: 778pt, height: 345pt)
// Above the chain. `frame` lets the device use the full height while it travels.
#let above = (width: 778pt, height: 284pt, frame: 345pt, visible: "all")

== Three devices, three energy chains
#transition("push")
#let name(t) = text(17pt, weight: 600, t)
#grid(columns: (1fr, 1fr), column-gutter: 20pt, row-gutter: 5pt, align: center,
  device("generator", id: "g", width: 379pt, height: 142pt, camera: (-0.9, -1.0, 11.5, 4.7), state: (running: 1)),
  device("car", id: "c", width: 379pt, height: 142pt, camera: (-1.3, -0.65, 10.9, 4.6), state: (spring: "loop")),
  name[Crank generator], name[Wind-up car],
  grid.cell(colspan: 2, device("steam", id: "s", width: 778pt, height: 180pt, camera: (0.0, -0.1, 17.2, 7.9), state: (fire: 1, steam: 1))),
  grid.cell(colspan: 2, name[Steam engine]))
#speaker-note[All three devices are running. Ask: what do you have to put in, and what comes out? A click on a device switches between the outside and the view through its housing at any time.]

// ═════════ Crank generator ═════════
== The crank generator
#device("generator", ..full, camera: whole-generator, steps: ((2, (running: 1)),))
#speaker-note[Click 1: the crank turns. The lamp lights up only once it turns fast enough.]

== Energy converter: generator
#device-slide(device("generator", ..above, camera: (-0.9, -0.35, 8.2, 3.5), view: 1, state: (running: 1),
  labels: (
    (name: "gears", text: "gears", at: (285pt, 48pt), target: (2.6, 2.3)),
    (name: "magnet", text: "magnet", at: (385pt, 48pt), target: (3.8, 1.8)),
    (name: "coil", text: "coil", at: (480pt, 48pt), target: (4.67, 1.25)),
  )),
  chain(("kinetic", [generator], "electrical"), (2, 1, 3)))
#speaker-note[During the change of slide the camera moves in and the housing turns transparent. The large gear drives the small one, so the coil turns a good three times as fast as the crank. Clicks 1 and 2: the forms of energy.]

== Energy converter: light bulb
#device-slide(device("generator", ..above, camera: (4.6, -0.6, 13.3, 3.95), view: 1, state: (running: 1),
  labels: (
    (name: "filament", text: "filament", at: (600pt, 62pt), target: (9.3, 2.5)),
    (name: "bulb", text: "glass bulb", at: (270pt, 30pt), target: (8.2, 2.75)),
  )),
  chain(("electrical", [light bulb], ("radiant", "thermal")), (2, 1, 3)))
#speaker-note[The filament gets so hot that it glows. Most of the energy turns into heat.]

== Energy chain: crank generator
#device-slide(device("generator", ..above, camera: whole-generator, state: (running: 1), steps: ((7, (view: 1)),), paper: 1),
  chain(("kinetic", [generator], "electrical", [light bulb], ("radiant", "thermal")), (2, 3, 4, 5, 6)))
#speaker-note[Have the chain built up step by step. The last click looks through the housing.]

// ═════════ Wind-up car ═════════
== The wind-up car
#transition("push")
#device("car", ..full, camera: whole-car, steps: ((2, (spring: "winding")), (3, (spring: "driving"))))
#speaker-note[Click 1: wind it up (about 7 seconds). Click 2: let go. The car slows down as the spring relaxes, and stops.]

== Energy converter: spiral spring
#device-slide(device("car", ..above, camera: (-0.6, -0.35, 8.2, 3.2), view: 1, steps: ((2, (spring: "winding")),),
  labels: (
    (name: "key", text: "key", at: (215pt, 26pt), target: (0.75, 2.3)),
    (name: "spring", text: "spiral spring", at: (640pt, 60pt), target: (5.45, 2.0)),
  )),
  chain(("kinetic", [spiral spring], "elastic"), (2, 1, 3)))
#speaker-note[Click 1: the key turns, the spring gets more windings and tighter ones.]

== Energy converter: spring drive
#device-slide(device("car", ..above, camera: (-0.6, -0.35, 8.2, 3.2), view: 1, state: (spring: "wound"), steps: ((2, (spring: "driving")),),
  labels: (
    (name: "spring", text: "spiral spring", at: (640pt, 60pt), target: (5.45, 2.0)),
    (name: "pinion", text: "gears", at: (500pt, 262pt), target: (4.05, 0.75)),
    (name: "axle", text: "rear axle", at: (90pt, 250pt), target: (2.93, 0.8)),
  )),
  chain(("elastic", [spring drive], "kinetic"), (1, 1, 2)))
#speaker-note[Click 1: the spring relaxes, and its gear drives the rear axle through the pinion.]

== Energy chain: wind-up car
#device-slide(device("car", ..above, camera: whole-car, state: (spring: "loop"), steps: ((7, (view: 1)),), paper: 1),
  chain(("kinetic", [spiral spring], "elastic", [spring drive], "kinetic"), (2, 3, 4, 5, 6)))
#speaker-note[The car is wound up and drives off, again and again.]

// ═════════ Steam engine ═════════
== The steam engine
#transition("push")
#device("steam", ..full, camera: whole-engine, steps: ((2, (fire: 1)), (3, (steam: 1))))
#speaker-note[Click 1: light the fire. Click 2: the steam pushes the piston. The heavy wheel gathers speed slowly, and only then does the lamp light up.]

== Energy converter: burner and boiler
#device-slide(device("steam", ..above, camera: (-1.6, -0.25, 9.2, 5.35), view: 1, state: (fire: 1, steam: 1),
  labels: (
    (name: "steam", text: "steam", at: (386pt, 83pt)),
    (name: "water", text: "water", at: (386pt, 140pt)),
    (name: "burner", text: "burner", at: (386pt, 173pt)),
  )),
  chain(("chemical", [burner\ and boiler], "thermal"), (2, 1, 3)))
#speaker-note[The fuel burns, the water boils, and the steam flows through the pipe to the cylinder.]

== Energy converter: cylinder and flywheel
#device-slide(device("steam", ..above, camera: (4.3, -0.2, 13.9, 3.75), view: 1, state: (fire: 1, steam: 1),
  labels: (
    (name: "piston", text: "piston", at: (265pt, 45pt), target: (7.4, 2.15)),
    (name: "rod", text: "connecting rod", at: (380pt, 215pt), target: (9.4, 2.12)),
    (name: "wheel", text: "flywheel", at: (650pt, 40pt), target: (11.35, 2.95)),
  )),
  chain(("thermal", [cylinder and flywheel], "kinetic"), (2, 1, 3)))
#speaker-note[The steam pushes the piston to the right. The momentum of the wheel brings it back.]

== Energy converter: the engine's generator
#device-slide(device("steam", ..above, camera: (9.0, -0.2, 17.4, 3.1), view: 1, state: (fire: 1, steam: 1),
  labels: (
    (name: "belt", text: "belt", at: (245pt, 30pt), target: (11.6, 2.02)),
    (name: "magnet", text: "magnet", at: (455pt, 30pt), target: (13.25, 1.55)),
    (name: "coils", text: "coils", at: (345pt, 30pt), target: (12.72, 1.725)),
  )),
  chain(("kinetic", [generator], "electrical"), (2, 1, 3)))
#speaker-note[The belt passes the rotation on. The small pulley turns faster than the flywheel.]

== Energy chain: steam engine
#device-slide(device("steam", ..above, camera: whole-engine, state: (fire: 1, steam: 1), steps: ((11, (view: 1)),), paper: 1),
  chain(("chemical", [burner], "thermal", [cylinder\ and wheel], "kinetic", [generator], "electrical", [light\ bulb], ("radiant", "thermal")),
  range(2, 11), e: 91pt, w: 75pt, size: 13.2pt, gap: 2.5pt))
#speaker-note[All four converters in a row. Compare with the crank generator: from the kinetic energy on, the chains are the same.]
