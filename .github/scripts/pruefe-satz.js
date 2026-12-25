// pruefe-satz.js — nimmt der Satz, was man ihm gibt, und verliert er nichts?
//
//   node .github/scripts/pruefe-satz.js [--browser /pfad] [--paketpfad /pfad]
//
// Lauter kleine Decks, je eins für eine Angabe, die einmal still verlorenging
// oder den Bau mit einer falschen Meldung abbrach. Was auf Papier steht, liest
// `pdftotext`; was der Browser daraus macht, wird im Browser gemessen.
//
//  1  Eine Formel in der Notiz kommt lesbar an.
//  2  `room.clock.step` nimmt eine Dauer, wie seine Meldung es rät.
//  3  Eine Breite in Prozent zählt einmal, bei `model` und bei `textbox`.
//  4  Text über einer Karte bleibt bei `equal: true` unter dem Titel.
//  5  `stagger` und `cue` werfen nichts weg, was neben der Liste steht.
//  6  GeoGebra holt mit `codebase` auch sein Modul von dort.
//  7  Ein Modell in kleinen Einheiten behält seine Punkte.
//  8  Eine Liste behält Startwert und Nummerierung.
//  9  Ein Label ist überall ein Name.
// 10  `slide()` verwirft kein drittes Stück.
// 11  Ein führender Schrägstrich in `cdn` und `codebase` bleibt.
// 12  Eine Schriftliste mit `covers` bricht `embed` und `model` nicht ab.
// 13  `margin` kennt `rest` und lehnt ab, was es nicht kennt.
// 14  `video` nimmt eine Rundung in `em`.
const fs = require("fs"), os = require("os"), path = require("path");
const { spawnSync } = require("child_process");
const { starte, schlaf } = require(path.join(__dirname, "decklauf", "cdp.js"));

const WURZEL = path.resolve(__dirname, "..", "..");
const arg = (n) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : null; };
const CHROME = arg("--browser")
  || process.env.CHROME || ["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
      "/usr/bin/google-chrome", "/usr/bin/chromium"].find((p) => fs.existsSync(p));
const VERSION = /^version\s*=\s*"([^"]+)"/m.exec(
  fs.readFileSync(path.join(WURZEL, "typst.toml"), "utf8"))[1];

const fehler = [];
let anzahl = 0;
function soll(gut, was, mehr) {
  anzahl++;
  if (!gut) fehler.push(was + (mehr === undefined ? "" : " -- " + JSON.stringify(mehr)));
  console.log((gut ? "  ok    " : "  FEHLT ") + was);
}

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-satz-"));
let paketpfad = arg("--paketpfad");
if (!paketpfad) {
  paketpfad = path.join(tmp, "pkg");
  const paket = path.join(paketpfad, "preview", "typstage");
  fs.mkdirSync(paket, { recursive: true });
  fs.symlinkSync(WURZEL, path.join(paket, VERSION), "dir");
}

// Baut ein Deck und gibt den Text der Seiten oder das HTML zurück. Baut es
// nicht, steht in `klage` die erste Fehlerzeile.
let nr = 0;
function setze(rumpf, { art = "pdf", kopf = "", ohne = false } = {}) {
  const name = path.join(tmp, "d" + ++nr), html = art === "html";
  fs.writeFileSync(name + ".typ", `#import "@preview/typstage:${VERSION}": *
${ohne ? `#presentation(${kopf})` : `#show: presentation.with(${kopf})`}
${rumpf}`);
  const r = spawnSync("typst", ["compile", "--package-path", paketpfad,
    ...(html ? ["--format", "html", "--features", "html"] : []),
    name + ".typ", name + "." + art], { encoding: "utf8" });
  if (r.status !== 0) {
    return { text: "", klage: (/^error: .*$/m.exec(r.stderr) || [r.stderr])[0].slice(0, 400) };
  }
  if (html) return { text: fs.readFileSync(name + ".html", "utf8"), datei: name + ".html", klage: null };
  const t = spawnSync("pdftotext", ["-layout", name + ".pdf", "-"], { encoding: "utf8" });
  if (t.error) throw new Error("pdftotext fehlt (poppler-utils)");
  return { text: t.stdout.replace(/[ \t]+/g, " "), datei: name + ".pdf", klage: null };
}
// Eine Kante eines Wortes auf der ersten Seite, in Punkten.
function lage(pdf, wort, kante) {
  const t = spawnSync("pdftotext", ["-bbox", pdf, "-"], { encoding: "utf8" }).stdout;
  const m = new RegExp(`${kante}="([-\\d.]+)"[^>]*>${wort}<`).exec(t);
  return m ? Number(m[1]) : null;
}
const hoehe = (pdf, wort) => lage(pdf, wort, "yMin");
const eins = (rumpf, mehr) => setze("== Folie\n" + rumpf, mehr);

const ECK = "{ shape((0, 0), (2, 0), (2, 2), fill: red) }";
const BREIT = `
== Modell
#model("m", ${ECK}, width: 50%, height: 100pt)
== Feld
#textbox("f", width: 50%, height: 1fr)
== Winzig
#model("w", { shape((0, 0), (0.00002, 0), (0.00002, 0.00001), stroke: (paint: red, thickness: 0.000001)) },
  width: 50%, height: 100pt)
== GeoGebra
#geogebra("g", codebase: "ggb/", height: 100pt)
`;
// Was von `deployggb.js` zählt: Ohne `setHTML5Codebase` lädt das echte sein
// Modul von geogebra.org, mit ihm von dort, was man ihm nennt.
const GGB = `window.GGBApplet = function (p) {
  var ort = "https://www.geogebra.org/apps/latest/web3d/";
  this.setHTML5Codebase = function (c) { ort = c; };
  this.inject = function () { window.MODUL = ort; };
};`;

(async () => {
  let c = null;
  try {
    const notiz = eins(`#speaker-note[Hier $x^2 + 1$ zeigen, dann $(a + b)/(2 c)$ und $sqrt(x_1 + 1)$.]`,
      { art: "html" });
    const steht = (/data-note="([^"]*)"/.exec(notiz.text) || [])[1];
    soll(steht === "Hier x² + 1 zeigen, dann (a + b)/(2 c) und √(x₁ + 1)."
      || steht === "Hier x²+1 zeigen, dann (a+b)/(2 c) und √(x₁+1).",
      "eine Formel in der Notiz ist zu lesen", steht || notiz.klage);
    const nur = eins(`#speaker-note[$a^2 + b^2 = c^2$]`, { art: "html" });
    soll(/data-note="a².*b².*c²"/.test(nur.text), "eine Notiz darf nur eine Formel sein", nur.klage);

    const uhr = eins("A", { kopf: "room: (clock: (step: duration(seconds: 5)))", art: "html" });
    soll(uhr.klage === null, "`room.clock.step` nimmt `duration(seconds: 5)`", uhr.klage);
    const krumm = eins("A", { kopf: "room: (clock: (step: duration(milliseconds: 5500)))" });
    soll(krumm.klage !== null, "und weiterhin keine krumme");

    // Ohne die Luft unter dem Titel, die mit der Höhe des Rumpfs geht, und ohne
    // die größere Schrift für einen einzelnen Satz.
    const fest = { kopf: "theme: themes.default + (body-position: 0%, lead: none)" };
    const ohne = hoehe(eins("OBEN steht Text.", fest).datei, "OBEN");
    const mit = hoehe(eins(`#side-by-side(equal: true)[OBEN steht Text.

#card[Kurz]][#card[#lorem(40)]]`, fest).datei, "OBEN");
    soll(Math.abs(ohne - mit) < 1, "Text über einer Karte beginnt mit `equal: true` am Rumpf", [ohne, mit]);

    for (const [art, auf] of [["stagger", "#stagger["], ["cue", `#cue("c")[`]]) {
      const l = eins(auf + "\nDAVOR\n- eins\n- zwei\n]");
      soll(l.text.includes("DAVOR") || /beside|next to|list/i.test(l.klage || ""),
        `\`${art}\` verschweigt nicht, was neben der Liste steht`, l.klage || l.text);
      const g = eins(auf + "\n  // Kommentar\n- eins\n\n- zwei\n]");
      const f = eins(auf + "\n- eins\n#for i in (2, 3) [- Nr#i]\n- vier\n]");
      soll(f.klage === null && /eins[^]*Nr2[^]*Nr3[^]*vier/.test(f.text),
        `\`${art}\` nimmt Punkte aus einem \`#for\` mit`, f.klage || f.text);
      soll(g.klage === null && g.text.includes("zwei"), `und \`${art}\` mit einer Liste allein baut`, g.klage);
    }

    // Der Punkt hinter der Zahl ist Sache des Themes.
    const start = eins("#stagger[\n5. fünf\n+ sechs\n]").text;
    soll(/5\.? fünf/.test(start) && /6\.? sechs/.test(start), "`stagger` behält den Startwert", start);
    const muster = eins(`#set enum(numbering: "a)")\n#stagger[\n+ eins\n+ zwei\n]`).text;
    soll(/a\) eins/.test(muster) && /b\) zwei/.test(muster), "und die Nummerierung", muster);
    const cue = eins(`#cue("c")[\n3. drei\n+ vier\n]`).text;
    soll(/3\.? drei/.test(cue) && /4\.? vier/.test(cue), "`cue` behält die Nummern", cue);

    const ab = eins(`#set enum(reversed: true)\n#stagger[\n+ eins\n+ zwei\n]`).text;
    soll(/2\.? eins/.test(ab) && /1\.? zwei/.test(ab), "`reversed` zählt abwärts", ab);
    const klammer = eins(`#speaker-note[$underbrace(a + b, "Summe") = c$]`, { art: "html" }).text;
    soll(/data-note="[^"]*Summe/.test(klammer), "die Beschriftung einer Klammer steht in der Notiz",
      (/data-note="([^"]*)"/.exec(klammer) || [])[1]);

    const label = eins(`#cue(<c>)[
- eins
- zwei
]
#cue-layer(<c>, 2)[SCHICHT]
#scene(<s>, x => [#x], stops: (1, 2), height: 20pt)
#scene-layer(<s>, 2)[BILD]`);
    soll(label.klage === null && /SCHICHT/.test(label.text) && /BILD/.test(label.text),
      "ein Label ist in `cue`, `cue-layer` und `scene-layer` ein Name", label.klage);

    const drei = setze("", { kopf: "slide([Titel], [EINS], [ZWEI])" , ohne: true });
    soll(drei.klage !== null || drei.text.includes("ZWEI"), "`slide()` verwirft kein drittes Stück", drei.text);

    const cdn = eins("A", { art: "html", kopf: `assets: (cdn: "/static/")` });
    soll(/["']\/static\/typstage-/.test(cdn.text), "`cdn` behält den führenden Schrägstrich", cdn.klage);
    const basis = eins(`#geogebra("g", codebase: "/ggb/", height: 90pt)`, { art: "html" });
    soll(basis.text.includes("/ggb/deployggb.js") && !/[^/]ggb\/deployggb/.test(basis.text.replace(/\/ggb/g, "/X")),
      "`codebase` auch", basis.klage);

    const schrift = eins(`#set text(font: ((name: "Libertinus Serif", covers: "latin-in-cjk"), "DejaVu Sans Mono"))
#embed(html: "<b>x</b>", height: 50pt)
#model("m", ${ECK}, height: 50pt)`, { art: "html" });
    soll(schrift.klage === null && /Libertinus Serif/i.test(schrift.text),
      "eine Schriftliste mit `covers` baut", schrift.klage);

    const rand = eins("#align(right)[RUMPF]", { kopf: "margin: (left: 60pt, rest: 30pt)" });
    const rechts = lage(rand.datei, "RUMPF", "xMax");
    soll(Math.abs(rechts - (841.89 - 30)) < 1.5, "`margin` kennt `rest`", rand.klage || rechts);
    const unbekannt = eins("A", { kopf: "margin: (links: 60pt)" });
    soll(/links/.test(unbekannt.klage || ""), "und nennt einen Schlüssel, den es nicht kennt", unbekannt.klage);

    for (const art of ["pdf", "html"]) {
      const v = eins(`#video("x.mp4", radius: 1em, height: 60pt)`, { art });
      soll(v.klage === null, `\`video\` nimmt eine Rundung in \`em\` (${art})`, v.klage);
    }

    const halb = eins(`#video("x.mp4", radius: 50%, height: 60pt)`);
    soll(/video\(radius/.test(halb.klage || ""), "und nennt, was sie nicht kann", halb.klage);

    // ── Im Browser ──
    const deck = setze(BREIT, { art: "html" });
    soll(deck.klage === null, "das Deck für den Browser baut", deck.klage);
    if (deck.klage) return;
    fs.mkdirSync(path.join(tmp, "ggb"));
    fs.writeFileSync(path.join(tmp, "ggb", "deployggb.js"), GGB);
    c = await starte(CHROME);
    await c.navigiere("file://" + deck.datei);
    await schlaf(1500);
    // Anteil an der Breite des Rumpfes: 50% von ihm, nicht von der Bühne.
    const anteil = (wahl) => c.ev(`(() => {
      const s = document.querySelector(".ts-slide[data-on]"), e = s.querySelector(${JSON.stringify(wahl)});
      return e ? e.getBoundingClientRect().width / s.getBoundingClientRect().width : null; })()`);
    const geh = async () => { await c.taste("ArrowRight"); await schlaf(1500); };
    const m = await anteil("iframe");
    soll(m > 0.4 && m < 0.5, "`model(width: 50%)` ist halb so breit wie der Rumpf", m);
    await geh();
    const f = await anteil(".ts-textbox");
    soll(f > 0.4 && f < 0.5, "`textbox(width: 50%, height: 1fr)` auch", f);
    await geh();
    const punkte = await c.ev(`(() => {
      const t = document.querySelector(".ts-slide[data-on] iframe").srcdoc;
      return (/"p":(\\[[^\\]]*\\])/.exec(t) || [])[1]; })()`);
    soll(punkte && Math.max(...JSON.parse(punkte)) > 0, "ein Modell in kleinen Einheiten behält seine Punkte", punkte);
    await geh();
    let modul = null;
    for (let i = 0; i < 20 && !modul; i++) {
      modul = await c.ev(`(document.querySelector(".ts-slide[data-on] iframe") || {}).contentWindow?.MODUL || null`);
      if (!modul) await schlaf(250);
    }
    soll(modul === "ggb/HTML5/5.0/web3d/", "GeoGebra holt sein Modul aus `codebase`", modul);
  } finally {
    if (c) await c.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  console.log(fehler.length ? "\nSatz: " + fehler.length + " von " + anzahl + " falsch\n  - " + fehler.join("\n  - ")
    : "\nSatz: " + anzahl + " von " + anzahl + " in Ordnung");
  process.exit(fehler.length ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
