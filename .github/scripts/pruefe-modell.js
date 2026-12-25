// pruefe-modell.js — läuft ein `model()`, und läuft es über die Folie hinaus?
//
//   node .github/scripts/pruefe-modell.js [--browser /pfad]
//
// Was auf einer Leinwand steht, sieht kein Attribut. Diese Probe liest deshalb
// Bildpunkte aus der Leinwand und den Stand der Mechanik aus `window.modell`,
// das im Rahmen jedes Modells liegt.
//
//  1  Das Modell steht, bis sein Schritt kommt, und läuft danach.
//  2  `m.turn` dreht gegen den Uhrzeigersinn, y zeigt nach oben.
//  3  Ein Schritt blendet die Ansicht um, fährt die Kamera, zeigt das Schild.
//  4  Dasselbe Modell auf der nächsten Folie läuft weiter statt von vorn.
//  5  Ein Klick schaltet die Ansicht um und blättert nicht.
//  6  Das Standbild ist auf der Folie ausgeblendet und in der Übersicht da.
//  7  Ein Fehler in `motion` wird gemeldet und hält die Kamera nicht auf.
//  8  Auf Papier steht, was `still` sagt.
//  9  Beim Wiederkommen beginnt `m.time` von vorn, wie die Mechanik auch.
// 10  Falsche Angaben brechen den Bau mit einem Satz ab, der hilft.
const fs = require("fs"), os = require("os"), path = require("path");
const { execFileSync } = require("child_process");
const { starte, schlaf } = require(path.join(__dirname, "decklauf", "cdp.js"));

const WURZEL = path.resolve(__dirname, "..", "..");
const i = process.argv.indexOf("--browser");
const CHROME = i > 0 ? process.argv[i + 1]
  : process.env.CHROME || ["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
      "/usr/bin/google-chrome", "/usr/bin/chromium"].find((p) => fs.existsSync(p));

const KOPF = `#import "@preview/typstage:0.7.0": *
#show: presentation.with(transition: "fade", transition-duration: 300)
#let rad = {
  shape((-2, -2), (2, -2), (2, 2), (-2, 2), paint: (
    (view: 0, fill: rgb("#0000ff")), (view: 1, fill: rgb("#00ff00"))))
  shape((1, -0.3), (1.6, -0.3), (1.6, 0.3), (1, 0.3), group: "marke", fill: rgb("#ff0000"))
}
`;
const DECK = KOPF + `
#let lauf = "return { start: s => { m.run = { w: 0 } }, step: (dt, s) => { m.run.w += dt * s.an }, draw: () => { window.ZEIT = m.time; m.turn('marke', m.data.fest == null ? m.run.w : m.data.fest, 0, 0) } }"
== Eins
#model("a", rad, camera: (-2, -2, 2, 2), edges: 0, height: 200pt, key: "rad",
  state: (an: 0), motion: lauf,
  labels: ((name: "s", text: "Schild", at: (60pt, 30pt), target: (0, 0)),),
  steps: ((2, (an: 1)), (3, (view: 1, camera: (-1, -1, 1, 1), visible: "all"))),
  still: (visible: "all"))
== Zwei
#model("b", rad, camera: (-2, -2, 2, 2), edges: 0, height: 200pt, key: "rad", state: (an: 1), motion: lauf)
== Drei
#model("c", rad, camera: (-2, -2, 2, 2), edges: 0, height: 200pt, data: (fest: calc.pi / 2), motion: lauf)
== Vier
#model("d", rad, camera: (-2, -2, 2, 2), edges: 0, height: 200pt,
  motion: "return { step: () => { throw new Error('absichtlich') } }",
  steps: ((2, (view: 1)),))
`;

// Je Zeile: was falsch ist, und das Wort, das in der Meldung stehen muss.
const FALSCH = [
  ["Kamera verkehrt", `#model("a", rad, camera: (2, 2, 0, 0))`, "camera"],
  ["Schritt ändert Unbekanntes", `#model("a", rad, steps: ((2, (tempo: 1)),))`, "tempo"],
  ["Schild gibt es nicht", `#model("a", rad, visible: ("x",))`, "x"],
  ["Strich mit Länge", `#model("a", shape((0, 0), (1, 1), stroke: 1pt + red))`, "stroke"],
  ["eigener Zustand heißt camera", `#model("a", rad, state: (camera: 1))`, "camera"],
  ["Ansicht drei", `#model("a", rad, view: 3)`, "view"],
];

const fehler = [];
let anzahl = 0;
function soll(gut, was, mehr) {
  anzahl++;
  if (!gut) fehler.push(was + (mehr === undefined ? "" : " -- " + JSON.stringify(mehr)));
  console.log((gut ? "  ok    " : "  FEHLT ") + was);
}

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-modell-"));
  const paket = path.join(tmp, "pkg", "preview", "typstage");
  fs.mkdirSync(paket, { recursive: true });
  fs.symlinkSync(WURZEL, path.join(paket, "0.7.0"), "dir");
  const setze = (name, text, ...mehr) => {
    fs.writeFileSync(path.join(tmp, name + ".typ"), text);
    return execFileSync("typst", ["compile", "--package-path", path.join(tmp, "pkg"), ...mehr],
      { cwd: tmp, stdio: ["ignore", "ignore", "pipe"], encoding: "utf8" });
  };
  setze("deck", DECK, "--format", "html", "--features", "html", "deck.typ", "deck.html");

  const c = await starte(CHROME);
  try {
    await c.navigiere("file://" + path.join(tmp, "deck.html"));
    await schlaf(2000);
    const RAHMEN = `document.querySelector(".ts-slide[data-on] iframe")`;
    const stand = () => c.ev(`JSON.stringify(${RAHMEN}.contentWindow.modell.stand())`).then(JSON.parse);
    // Farbe an einer Stelle des Modells, in seinen eigenen Einheiten bei voller
    // Kamera (-2 … 2). Gelesen wird die obere Leinwand.
    const farbe = (x, y) => c.ev(`(function(){
      var l = ${RAHMEN}.contentDocument.querySelectorAll("canvas")[1], q = l.height / 4;
      return [].slice.call(l.getContext("2d").getImageData(
        Math.round(l.width / 2 + ${x} * q), Math.round(l.height / 2 - ${y} * q), 1, 1).data).join(); })()`);
    const geh = async (h, ms) => { await c.ev(`location.hash = "#slide-${h}"`); await schlaf(ms || 1200); };
    const ERSTE = await c.ev(`[].findIndex.call(document.querySelectorAll(".ts-slide"), s => s.querySelector("iframe")) + 1`);

    await geh(ERSTE);
    const s0 = await stand();
    soll(s0.run.w === 0 && s0.sicht === 0, "vor seinem Schritt steht das Modell", s0);
    soll(s0.schilder[0] === 0, "das Schild ist noch nicht zu sehen", s0.schilder);
    await c.taste("ArrowRight"); await schlaf(900);
    const s1 = await stand();
    soll(s1.run.w > 0.4, "auf Schritt zwei läuft es", s1.run);
    await c.taste("ArrowRight"); await schlaf(3200);
    const s2 = await stand();
    soll(s2.sicht === 1, "Schritt drei blendet in die zweite Ansicht", s2.sicht);
    soll(s2.q > 1.9 * s1.q, "die Kamera ist herangefahren", [s1.q, s2.q]);
    soll(s2.schilder[0] > 0.9, "das Schild steht da", s2.schilder);

    const vor = (await stand()).run.w;
    await c.taste("ArrowRight"); await schlaf(500);
    const s3 = await stand();
    soll(s3.run.w >= vor && s3.run.w < vor + 2.5, "die nächste Folie setzt die Bewegung fort", [vor, s3.run.w]);
    await schlaf(2600);
    const s4 = await stand();
    soll(s4.sicht === 0 && Math.abs(s4.q - s1.q) < 1, "und ihre Kamera kommt am Ziel an", s4);

    const ort = await c.ev("location.hash");
    const k = JSON.parse(await c.ev(`(function(){var r=${RAHMEN}.getBoundingClientRect();return JSON.stringify([r.left+r.width/2,r.top+r.height/2])})()`));
    for (const type of ["mousePressed", "mouseReleased"])
      await c.ruf("Input.dispatchMouseEvent", { type, x: k[0], y: k[1], button: "left", buttons: 1, clickCount: 1 });
    await schlaf(2200);
    const s5 = await stand();
    soll(s5.sicht === 1, "ein Klick schaltet die Ansicht um", s5.sicht);
    soll(await c.ev("location.hash") === ort, "und blättert nicht");

    const bild = `getComputedStyle(document.querySelector(".ts-slide[data-on] [data-typst-label=ts-model-still]")).display`;
    soll(await c.ev(bild) === "none", "das Standbild ist auf der Folie ausgeblendet");
    await c.taste("o"); await schlaf(900);
    const uebersicht = await c.ev(`[].filter.call(document.querySelectorAll("[data-typst-label=ts-model-still]"),
      e => !e.closest(".ts-slide") && e.getBoundingClientRect().width > 10).length`);
    soll(uebersicht >= 4, "in der Übersicht stehen die Standbilder", uebersicht);
    await c.taste("o"); await schlaf(600);

    await geh(ERSTE + 2);
    soll(await farbe(0, 1.3) === "255,0,0,255", "eine Vierteldrehung bringt rechts nach oben", await farbe(0, 1.3));
    soll(await farbe(1.3, 0) === "0,0,255,255", "und rechts ist nichts mehr", await farbe(1.3, 0));

    const zeit = () => c.ev(`${RAHMEN}.contentWindow.ZEIT`);
    await schlaf(800);
    const z1 = await zeit();
    await geh(ERSTE + 3, 2500);
    await geh(ERSTE + 2, 300);
    const z2 = await zeit();
    soll(z1 > 1.5 && z2 < 1, "nach dem Wiederkommen zählt `m.time` von vorn", [z1, z2]);

    await geh(ERSTE + 3);
    await c.taste("ArrowRight"); await schlaf(2600);
    const s6 = await stand();
    soll(s6.sicht === 1, "nach einem Fehler in `step` blendet es trotzdem über", s6.sicht);
  } finally { await c.ende(); }

  setze("papier", DECK, "deck.typ", "deck.pdf");
  const text = execFileSync("pdftotext", [path.join(tmp, "deck.pdf"), "-"], { encoding: "utf8" });
  soll(/Schild/.test(text), "auf Papier steht das Schild, das `still` verlangt");

  for (const [was, code, wort] of FALSCH) {
    let meldung = "";
    try { setze("falsch", KOPF + "== F\n" + code + "\n", "falsch.typ", "falsch.pdf"); }
    catch (e) { meldung = String(e.stderr); }
    soll(meldung.includes("typstage: ") && meldung.includes(wort), "wird abgelehnt: " + was, meldung.slice(0, 200));
  }

  fs.rmSync(tmp, { recursive: true, force: true });
  console.log(fehler.length ? `\n${fehler.length} von ${anzahl} fehlgeschlagen:\n- ` + fehler.join("\n- ")
                            : `\nalle ${anzahl} Punkte in Ordnung`);
  process.exit(fehler.length ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
