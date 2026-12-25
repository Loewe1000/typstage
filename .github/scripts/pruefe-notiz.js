// pruefe-notiz.js — die Notiz am Pult: was sie liest, wo sie steht, wer sie sieht.
//
// Zwei Teile. „modell“ hält fest, was die Laufzeit aus dem gesetzten HTML einer
// Notiz macht (Zeilen mit Schritt, Tabelle und Bild getrennt, alte Absätze in
// Sätze geteilt) und dass die Bühne davon nichts behält. „hand“ prüft die Griffe
// daneben: der Rollstand, A− und A+, der Fokus nach einem Klick, `b` und `.` im
// Vortragsfenster, Wörter, die ganz dastehen. „spalte“ ist der Prüfstein der
// Notizspalte: acht Stichpunkte, Tabelle und Abbildung stehen in vier Formaten
// ohne Rollen und mit mindestens 20 Pixeln da; dazu ihre Griffe.
//
//   node .github/scripts/pruefe-notiz.js [--browser /pfad] [--nur modell]
//
// Die Vorlagen (`<template class="ts-note">`) setzt die Probe selbst ein: So
// steht hier das Format, auf das sich Typst und Laufzeit geeinigt haben, und eine
// Änderung auf der einen Seite fällt auf der anderen auf.
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };
const NUR = arg("--nur", "");

const deck = (sprache) => `#import "@preview/typstage:0.7.0": *
#set text(lang: "${sprache}")
#show: presentation.with(title: [Notizen])

== Eins
#speaker-note[#for i in range(60) [Satz #i steht hier und ist recht lang. ]]
#anim[a] #anim[b] #anim[c]
Mit Fußnote.#footnote[FUSSNOTE]

== Zwei
#speaker-note[Kurz.]
#anim[a]

== Drei
#speaker-note[Es dauert ca. 3 Minuten. Am 3. Mai kommt Dr. Meier. Danach: weiter! Nun die Aufgabe z. B. mit x.]

== Vier
Ohne.

== Fünf
#speaker-note[ein Absatz ohne Punkt

noch einer]
`;

// Der Prüfstein: eine Folie mit vier Schritten, eine zum Schreiben.
const STEIN = `#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
#show: presentation.with(title: [Prüfstein])

== Vom Term zum Scheitelpunkt
#anim[a] #anim[b] #anim[c]
#speaker-note[
  / 1:
    - Start: Term still ansehen lassen, 30 Sekunden, noch keine Meldungen.
    - Frage: „Welche Zahl fehlt vorn zum Binom?“
    - Erwartet: Hälfte von 6, dann quadrieren, also $(6/2)^2=9$.
  / 2: Fehler: 6 wird quadriert statt 3. Zurückfragen: „Was ist hier $2b$?“
  / 3:
    - Zeigen: $+9$ und $-9$ in derselben Farbe einkreisen, zusammen null.
    - Fehler: Aus $x^2+6x+9$ wird $(x+9)^2$. Kurz ausmultiplizieren lassen.
  / 4: Frage: „Wo ist der kleinste Wert?“ Erst mit der Tabelle begründen.
  / Heft: $S(-3|-4)$ und Skizze mit Symmetrieachse abzeichnen.
  #table(columns: 6, $x$, $-5$, $-4$, $-3$, $-2$, $-1$, $y$, $0$, $-3$, $-4$, $-3$, $0$)
  #rect(width: 60pt, height: 70pt, fill: rgb("#1fa27b"), stroke: none)[S]
]
#solution[
  / 1: LOESUNG eins
  / 3: LOESUNG drei
  - Nullstellen: $x_1=-1$
]

== Schreiben
#speaker-note[- Drei Minuten. \n - Zwei vorlesen.]
#textbox("ideen", width: 80%, height: 40%, solution: [LOESUNG feld])
#solution[LOESUNG folie]
`;
// Was nicht passt: große Tabellen, zwei Abbildungen, eine lange Lösung, Verweise.
const VIEL = `#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
#show: presentation.with(title: [Viel])
#let tab(n, m) = table(columns: n, ..range(n * m).map(i => $#(i * 7)$))
#let bild(f) = rect(width: 120pt, height: 90pt, fill: f, stroke: none)

== Tabelle und zwei Bilder
#speaker-note[- Kurz. \n #tab(6, 2) #bild(red) #bild(blue)]
== Vier mal vier
#speaker-note[- Kurz. \n #tab(4, 4) #bild(red)]
== Neun Spalten
#speaker-note[- Kurz. \n #tab(9, 3)]
== Zwei Tabellen
#speaker-note[- Kurz. \n #tab(5, 4) #tab(5, 3) #bild(red)]
== Riesig
#speaker-note[- Kurz. \n #tab(14, 24)]
== Lang
#block[Ziel] <lang>
#anim[a] #anim[b] #anim[c]
#speaker-note[#for i in range(1, 5) { terms.item(str(i), [Zeile #i: #lorem(40)]) }]
#solution[Ansatz: Zuerst dies. #for i in range(16) [- Schritt #i ist recht lang und steht hier in einer eigenen Zeile. \n ]]
== Verweise
#speaker-note[siehe #link("https://example.invalid/")[NETZ] und #link(<lang>)[INTERN]. Rot #box(fill: red, width: 9pt, height: 9pt) weiter]
#solution[siehe #link("https://example.invalid/")[NETZ] und #link(<lang>)[INTERN]]
`;
// Fenster und die Kästen der freigegebenen Skizze: Folie, Notiz (breit, hoch).
const FORMATE = { "iPad quer": [1180, 820, 694, 390, 452, 672], "iPad quer, App-Leiste": [1180, 728, 694, 390, 452, 580],
  "iPad hoch": [820, 1180, 796, 448, 517, 0], "MacBook": [1440, 900, 850, 478, 556, 752] };

// So schreibt Typst sie, neben `.ts-ov` ihrer Folie.
const BILD = `<svg width="20pt" height="20pt" viewBox="0 0 20 20"><defs><clipPath id="g1"><path d="M0 0h20v20z"/></clipPath></defs>`
  + `<g clip-path="url(#g1)"><use xlink:href="#g2"/><path id="g2" d="M1 1h9v9z"/></g></svg>`;
const NOTIZ = `<p>Vorweg für alle. Und ein zweiter Satz.</p>`
  + `<div class="ts-nz" data-at="1">Frage: „Welche Zahl fehlt?“ Dann warten.</div>`
  + `<div class="ts-nz" data-at="3"><ul><li>Zeigen: <math><mn>9</mn></math> einkreisen<ul><li>erst links</li></ul></li>`
  + `<li>Fehler: <strong>nie</strong> kürzen</li><li><span class="ts-zeichen">${BILD}</span></li></ul><table><tr><td>1</td></tr></table></div>`
  + `<div class="ts-nz" data-at="9">Zu weit</div>`
  + `<div class="ts-nz" data-wort="Schnelle"><strong class="ts-nw">Schnelle:</strong> Aufgabe 7</div>`
  + `<ol><li>erstens</li><li><p>zweitens</p></li></ol>`
  + `<p>Bild </p><div class="ts-bild">${BILD}</div><p> dazu</p>`
  + `<figure>${BILD}<figcaption>Parabel</figcaption></figure>`;
const LOESUNG = [["ideen", `<ul><li>LOESUNGFELD</li></ul>`], ["slide", `LOESUNGFOLIE. Bleibt ein Teil.`],
                 ["ideen", `<table><tr><td>2</td></tr></table>`], ["zwei", `Anderes Feld`]];

function einsetzen(html, folie, notiz, loesung) {
  let n = -1;
  return html.replace(/<div class="ts-ov"/g, (m) => ++n !== folie ? m
    : (notiz ? `<template class="ts-note">${notiz}</template>` : "")
      + (loesung || []).map(([z, h]) => `<template class="ts-solution" data-for="${z}">${h}</template>`).join("") + m);
}

const HELFER = `
window.ort = function () { var s = typstage.pruef.stand(); return (s.folie + 1) + "." + s.aufFolie; };
window.druck = function (k, mehr) {
  var o = { key: k, bubbles: true, cancelable: true };
  for (var x in mehr) o[x] = mehr[x];
  document.body.dispatchEvent(new KeyboardEvent("keydown", o));
};
window.kurz = function (m) { return m.teile.map(function (t) {
  return [t.art, t.at, t.art === "zeile" ? t.tief : "", t.nr || "", t.leit || "", t.el.textContent.replace(/\\s+/g, " ").trim()].join("|"); }).join("\\n"); };
window.q = function (s) { return document.querySelector(s); };
window.da = function (s) { var e = q(s); return !!e && e.getClientRects().length > 0; };
window.px = function (s) { var r = q(s).getBoundingClientRect(); return [r.width, r.height].map(Math.round); };
window.gross = function () { return [...document.querySelectorAll(".ts-nz-jetzt .ts-nz-zeile")].map(e => e.dataset.i).join(); };
// Was an der Notiz nicht stimmt, leer heißt: alles lesbar.
window.mangel = function () {
  var n = q(".ts-sp-notiz"), N = n.getBoundingClientRect(), aus = [], z = [...document.querySelectorAll(".ts-nz-zeile")];
  if (z.length !== 8) aus.push(z.length + " Zeilen statt 8");
  if (da(".ts-sp-material") && n.scrollHeight > n.clientHeight + 1) aus.push("rollt um " + (n.scrollHeight - n.clientHeight));
  z.forEach(function (e) {
    var g = parseFloat(getComputedStyle(e).fontSize), r = e.getBoundingClientRect(), t = e.textContent.slice(0, 12);
    if (g < 20) aus.push(t + ": " + g + " px");
    if ((da(".ts-sp-material") || e.closest(".ts-nz-jetzt")) && (r.bottom > N.bottom + 1 || r.top < N.top - 1)) aus.push(t + ": nicht im Kasten");
    if (e.closest(".ts-nz-jetzt")) {
      if (g < 24) aus.push(t + ": jetzt nur " + g + " px");
      if (e.dataset.kurz) aus.push(t + ": jetzt gekürzt");
    }
  });
  // Ist unter der Folie kein Platz, stehen Tabelle und Bild in der Notiz und rollen mit ihr.
  var wo = da(".ts-sp-material") ? ".ts-sp-material" : ".ts-sp-notiz";
  [wo + " table", wo + " .ts-sp-papier svg", ".ts-sp-vorbild"].forEach(function (s) {
    if (!da(s)) return aus.push(s + " fehlt");
    var r = q(s).getBoundingClientRect(), k = (q(s).closest(".ts-sp-material") || { getBoundingClientRect: function () { return { left: 0, top: 0, right: innerWidth, bottom: 1e5 }; } }).getBoundingClientRect();
    if (r.width < (s === ".ts-sp-vorbild" ? 80 : 90) || r.height < 40) aus.push(s + " ist zu klein: " + [r.width, r.height].map(Math.round));
    if (r.right > k.right + 1 || r.bottom > k.bottom + 1 || r.left < k.left - 1 || r.top < k.top - 1) aus.push(s + " ragt heraus");
  });
  if (parseFloat(getComputedStyle(q(wo + " table")).fontSize) < 14) aus.push("Tabelle unter 14 px");
  return aus.join("; ");
};
// Zwei Kästen übereinander? Und steht jeder im Fenster?
window.enge = function () {
  var k = ["#ts-stage", ".ts-sp-notizkasten", ".ts-sp-loesung", ".ts-sp-material", ".ts-sp-vorbild", ".ts-sp-info", ".ts-sp-zeile", ".ts-sp-leiste", ".ts-sp-kopf"]
    // Die Lösung steht in der Notiz, die kleine Vorschau in der Bildzeile.
    .filter(da).filter(s => s !== ".ts-sp-loesung" && !(/vorbild|info/.test(s) && q(s).closest("[data-klein]") || s === ".ts-sp-info" && q(".ts-sp-vorbild").hasAttribute("data-klein"))).map(s => [s, q(s).getBoundingClientRect()]), aus = [];
  k.forEach(function (a, i) {
    var r = a[1];
    if (r.left < -1 || r.top < -1 || r.right > innerWidth + 1 || r.bottom > innerHeight + 1) aus.push(a[0] + " ragt aus dem Fenster");
    k.slice(i + 1).forEach(function (b) {
      var s = b[1];
      if (Math.min(r.right, s.right) - Math.max(r.left, s.left) > 1 && Math.min(r.bottom, s.bottom) - Math.max(r.top, s.top) > 1) aus.push(a[0] + " liegt auf " + b[0]);
    });
  });
  return aus.join("; ");
};
window.dunkel = function () { return !!document.documentElement.dataset.tsSchwarz; };
`;

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-notiz-"));
  const klagen = [];
  let b;
  try {
    const pkg = path.join(tmp, "pkg", "preview", "typstage");
    fs.mkdirSync(pkg, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(pkg, "0.7.0"));
    for (const l of ["de", "fr"]) {
      fs.writeFileSync(path.join(tmp, l + ".typ"), deck(l));
      execFileSync("typst", ["compile", "--format", "html", "--features", "html", "--package-path", path.join(tmp, "pkg"),
        "--root", tmp, path.join(tmp, l + ".typ"), path.join(tmp, l + ".html")], { stdio: ["ignore", "ignore", "pipe"] });
    }
    for (const [n, d] of [["stein", STEIN], ["viel", VIEL]]) {
      fs.writeFileSync(path.join(tmp, n + ".typ"), d);
      execFileSync("typst", ["compile", "--format", "html", "--features", "html", "--package-path", path.join(tmp, "pkg"),
        "--root", tmp, path.join(tmp, n + ".typ"), path.join(tmp, n + ".html")], { stdio: ["ignore", "ignore", "pipe"] });
    }
    // Was Typst selbst an Vorlagen setzt, weicht den vereinbarten.
    const roh = fs.readFileSync(path.join(tmp, "de.html"), "utf8").replace(/<template class="ts-(note|solution)"[\s\S]*?<\/template>/g, "");
    fs.writeFileSync(path.join(tmp, "de.html"), roh);
    fs.writeFileSync(path.join(tmp, "modell.html"), einsetzen(roh, 1, NOTIZ, LOESUNG));

    b = await starte(arg("--browser", chromePfad()));
    let fall = "";
    const klage = (t) => klagen.push(fall + ": " + t);
    async function gleich(w, was, js, soll, frist) {
      let ist;
      for (let t = 0; t <= (frist == null ? 3000 : frist); t += 100) {
        ist = await w.ev(js);
        if (ist === soll) return;
        await schlaf(100);
      }
      klage(was + " ist " + JSON.stringify(ist) + ", erwartet " + JSON.stringify(soll));
    }
    const auf = async (w, datei) => {
      await w.navigiere("about:blank");
      await w.navigiere("file://" + path.join(tmp, datei));
      for (let i = 0; i < 100 && !await w.ev(`!!(window.typstage && document.readyState === "complete")`).catch(() => false); i++) await schlaf(50);
      await schlaf(250);
      await w.ev(HELFER);
    };
    const mass = (w, h) => b.ruf("Emulation.setDeviceMetricsOverride", { width: w, height: h, deviceScaleFactor: 1, mobile: false });
    const klick = async (w, such) => {
      const [x, y] = JSON.parse(await w.ev(`(function () { var r = document.querySelector('${such}').getBoundingClientRect();
        return JSON.stringify([r.left + r.width / 2, r.top + r.height / 2]); })()`));
      for (const type of ["mousePressed", "mouseReleased"])
        await w.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
      await schlaf(/data-k/.test(such) ? 450 : 120);  // Ein Doppeltipp auf einen Schalter zählt einmal.
    };
    async function probe(name, tun) {
      if (NUR && !name.includes(NUR)) return;
      fall = name;
      const bisher = klagen.length;
      try { await tun(); } catch (e) { klage(e.stack.split("\n").slice(0, 2).join(" ")); }
      console.log((klagen.length === bisher ? "  gut  " : "  ROT  ") + name);
    }
    const fehlerfrei = (w) => gleich(w, "Meldungen der Laufzeit", "JSON.stringify(typstage.pruef.fehler())", "[]", 0);

    // ── modell ───────────────────────────────────────────────────────────────

    await probe("modell: Zeilen, Schritte, Material", async () => {
      await auf(b, "modell.html#speaker");
      // art | Schritt | Tiefe | Nummer | Anfangswort | Text
      await gleich(b, "die Notiz", "kurz(typstage.pult.notiz(1))", [
        "zeile||0|||Vorweg für alle.", "zeile||0|||Und ein zweiter Satz.",
        "zeile|1|0||Frage|„Welche Zahl fehlt?“ Dann warten.",
        "zeile|3|0||Zeigen|9 einkreisen", "zeile|3|1|||erst links",
        "zeile|3|0||Fehler|nie kürzen", "zeile|3|0|||", "tabelle|3||||1",
        "zeile||0|||Zu weit", "zeile||0||Schnelle|Aufgabe 7",
        "zeile||0|1||erstens", "zeile||0|2||zweitens",
        "zeile||0|||Bild", "bild|||||", "zeile||0|||dazu", "bild|||||Parabel"].join("\n"), 0);
      await gleich(b, "Zeilen und Material", "(m => m.zeilen.length + '/' + m.material.length)(typstage.pult.notiz(1))", "13/3", 0);
      await gleich(b, "eine Folie ohne Notiz", "typstage.pult.notiz(4).teile.length", 0, 0);
      await fehlerfrei(b);
    });

    await probe("modell: Lösungen je Ziel", async () => {
      await auf(b, "modell.html#speaker");
      const L = (f) => `typstage.pult.loesungen(1${f}).map(l => l.ziel + ":" + l.teile.map(t => t.art + "=" + t.el.textContent).join("+")).join(" ")`;
      const ideen = "ideen:zeile=LOESUNGFELD+tabelle=2", folie = "slide:zeile=LOESUNGFOLIE. Bleibt ein Teil.", zwei = "zwei:zeile=Anderes Feld";
      await gleich(b, "ohne Feld", L(""), [folie, ideen, zwei].join(" "), 0);
      await gleich(b, "mit Feld ideen", L(', "ideen"'), [ideen, folie, zwei].join(" "), 0);
      await gleich(b, "andere Folie", "typstage.pult.loesungen(2).length", 0, 0);
    });

    await probe("modell: Klartext in Sätzen", async () => {
      await auf(b, "de.html#speaker");
      await gleich(b, "die Notiz", "kurz(typstage.pult.notiz(3))", ["zeile||0|||Es dauert ca. 3 Minuten.",
        "zeile||0|||Am 3. Mai kommt Dr. Meier.", "zeile||0||Danach|weiter!", "zeile||0|||Nun die Aufgabe z. B. mit x."].join("\n"), 0);
    });

    // Zweimal dasselbe Bild eingehängt: Jedes zeigt auf seine eigenen Teile.
    await probe("modell: eindeutige Namen beim Einhängen", async () => {
      await auf(b, "modell.html#speaker");
      await b.ev(`var bild = typstage.pult.notiz(1).material.find(t => t.art === "bild"), H = document.getElementById("ts-speaker");
        window.A1 = H.appendChild(typstage.pult.baue(bild)); window.A2 = H.appendChild(typstage.pult.baue(bild));`);
      await gleich(b, "doppelte Namen", `(l => l.length - new Set(l).size)([...A1.querySelectorAll("[id]"), ...A2.querySelectorAll("[id]")].map(e => e.id))`, 0, 0);
      for (const a of ["A1", "A2"]) await gleich(b, "Verweise in " + a, `(function () {
        var c = ${a}.querySelector("g").getAttribute("clip-path").slice(5, -1), u = ${a}.querySelector("use").getAttribute("xlink:href").slice(1);
        return !!${a}.querySelector("#" + c) && !!${a}.querySelector("#" + u); })()`, true, 0);
      await b.ev(`window.Z = typstage.pult.baue(typstage.pult.notiz(1).zeilen[2])`);
      await gleich(b, "das Anfangswort", "Z.querySelector('b.ts-nz-leit').textContent + '|' + Z.textContent", "Frage:|Frage: „Welche Zahl fehlt?“ Dann warten.", 0);
      await gleich(b, "das Modell danach", "typstage.pult.notiz(1).zeilen[2].el.textContent", "„Welche Zahl fehlt?“ Dann warten.", 0);
    });

    await probe("modell: die Bühne behält nichts", async () => {
      for (const [wo, h] of [["Bühne", ""], ["Druckansicht", "#druck"], ["Pult", "#speaker"]]) {
        await auf(b, "modell.html" + h);
        await gleich(b, wo + ": Vorlagen im Dokument", `document.querySelectorAll("template:not(.ts-tafel-grund)").length`, 0, 0);
        if (h !== "#speaker") {
          await gleich(b, wo + ": Notiz und Lösung", `[typstage.pult.notiz(1).teile.length, typstage.pult.loesungen(1).length,
            typstage.notiz(1), document.querySelectorAll("[data-note]").length].join()`, "0,0,,0", 0);
        }
        // `.ts-note` heißt auch das Sprite einer Fußnote, und das bleibt.
        await gleich(b, wo + ": die Fußnote", `document.querySelectorAll("#ts-stage div.ts-note").length`, 1, 0);
        await fehlerfrei(b);
      }
    });

    // ── spalte ───────────────────────────────────────────────────────────────

    // Das Pult frisch, mit diesem Speicher.
    const pult = async (speicher, n) => {
      await auf(b, "stein.html");
      await b.ev(`localStorage.clear(); localStorage.setItem("typstage:pult:v1", '${JSON.stringify(speicher || {})}')`);
      await auf(b, "stein.html#speaker");
      await b.ev(`typstage.goto(${n == null ? 1 : n}, true)`); await schlaf(150);
    };
    const speicher = `JSON.parse(localStorage.getItem("typstage:pult:v1") || "{}")`;

    // Beide Wege einer Notiz: aus der Vorlage und, in älteren Decks, aus dem Attribut.
    await probe("spalte: zwei Absätze", async () => {
      await mass(1180, 820);
      await auf(b, "de.html#speaker");
      await b.ev(`typstage.goto(typstage.steps.length - 1, true)`);
      for (const ort of ["side", "below"]) {
        await b.ev(`typstage.pult.notizOrt("${ort}")`);
        await gleich(b, ort, `[...document.querySelectorAll(".ts-nz-zeile")].map(e => e.textContent).join("|")`, "ein Absatz ohne Punkt|noch einer", 600);
      }
    });

    for (const [name, [w, h, fb, fh, nb, nh]] of Object.entries(FORMATE)) await probe("spalte: Prüfstein, " + name, async () => {
      await mass(w, h);
      await pult();
      for (let s = 1; s <= 4; s++) {
        await gleich(b, "Schritt " + s, "ort()", "2." + s, 1500);
        await gleich(b, `Schritt ${s}: Mängel`, "mangel()", "", 600);
        await gleich(b, `Schritt ${s}: Kästen`, "enge()", "", 600);
        await gleich(b, `Schritt ${s}: hervorgehoben`, "gross()", ["", "0,1,2", "3", "4,5", "6"][s], 0);
        if (s < 4) await b.taste("ArrowRight");
      }
      const [ist, soll] = [JSON.parse(await b.ev(`JSON.stringify(px("#ts-stage").concat(px(".ts-sp-notizkasten")))`)), [fb, fh, nb, nh]];
      soll.forEach((x, i) => { if (x && Math.abs(ist[i] - x) > 2) klage("die Kästen messen " + ist + ", die Skizze " + soll); });
      await gleich(b, "das Anfangswort: jetzt, vorbei", `["jetzt", "vorbei"].map(l => getComputedStyle(q('[data-lage="' + l + '"] .ts-nz-leit')).fontWeight).join()`, "600,400", 0);
      await b.ev(`druck("S", { shiftKey: true })`);
      await gleich(b, "die Karte der Lösung", `da(".ts-sp-loesung") && /LOESUNG drei/.test(q(".ts-sp-loesung").textContent)`, true, 300);
      await gleich(b, "Kästen mit Lösung", "enge()", "", 300);
      await gleich(b, "Schrift der Lösung", `parseFloat(getComputedStyle(q(".ts-sp-lsgleib")).fontSize) >= 19`, true, 0);
      await gleich(b, "sie liegt ganz in der Notiz", `(function () { var n = q(".ts-sp-notizkasten").getBoundingClientRect(), l = q(".ts-sp-loesung").getBoundingClientRect();
        return l.top >= n.top + 44 && l.bottom <= n.bottom + 1 && l.left >= n.left - 1 && l.right <= n.right + 1; })()`, true, 0);
      await b.ev(`druck("S", { shiftKey: true })`);
      await gleich(b, "der Teil zum Schritt ist danach zu sehen", `(function () { var n = q(".ts-sp-notiz").getBoundingClientRect(), j = q(".ts-nz-jetzt").getBoundingClientRect();
        return j.top >= n.top - 1 && j.top < n.bottom - 40; })()`, true, 0);
      await fehlerfrei(b);
    });

    await probe("spalte: Material mit Wort", async () => {
      await pult({}, 3);
      await mass(1180, 820);
      await gleich(b, "über dem Material steht, woher es ist", `da(".ts-sp-material") + getComputedStyle(q(".ts-sp-material"), "::before").content`, 'true"Notiz"', 500);
    });

    await probe("spalte: ↑ ↓, Tippen, ⤢, Auge, Material", async () => {
      await mass(1180, 820);
      await pult({}, 3);
      await gleich(b, "vorher", "gross()", "4,5", 600);
      await b.taste("ArrowDown"); await gleich(b, "↓", "gross()", "6", 0);
      await b.taste("ArrowUp"); await b.taste("ArrowUp"); await gleich(b, "zweimal ↑", "gross()", "4", 0);
      await klick(b, '.ts-nz-zeile[data-i="1"]'); await gleich(b, "Tipp", "gross()", "1", 0);
      await klick(b, '.ts-nz-zeile[data-i="1"]'); await gleich(b, "zweiter Tipp", "gross()", "4,5", 0);
      await b.taste("ArrowUp"); await b.taste("ArrowRight"); await gleich(b, "ein neuer Schritt holt den Teil zurück", "gross()", "6", 800);
      const vorher = await b.ev(`px(".ts-sp-notizkasten")[0]`);
      await klick(b, '[data-k=gross]');
      if (!(await b.ev(`px(".ts-sp-notizkasten")[0]`) > vorher + 200)) klage("⤢ macht die Notiz nicht breiter");
      // Groß liegt sie auf der Bühne, die dort endet, und sonst auf nichts, was man drückt.
      await gleich(b, "⤢: was sie verdeckt", `(function () { var n = q(".ts-sp-notizkasten"), N = n.getBoundingClientRect(); return [...document.querySelectorAll(".ts-sp-leiste button,.ts-sp-kopf button")].filter(k => k.offsetParent)
        .filter(k => { var r = k.getBoundingClientRect(); return n.contains(document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2)); }).length + "" + n.contains(document.elementFromPoint(N.left + 20, N.top + 200)); })()`, "0true", 0);
      await klick(b, '[data-k=gross]');
      await gleich(b, "⤢ zurück", `px(".ts-sp-notizkasten")[0]`, vorher, 0);
      await klick(b, ".ts-sp-material");
      await gleich(b, "das Material groß", `JSON.stringify(px(".ts-sp-material")) === JSON.stringify(px(".ts-sp-notizkasten"))`, true, 0);
      await gleich(b, "und behält den Fokus nicht", "document.activeElement.tagName", "BODY", 0);
      await b.taste("Escape");
      await gleich(b, "Escape schließt es, die Übersicht bleibt zu", `!q(".ts-sp-material").dataset.gross && !q("#ts-overview").dataset.on`, true, 0);
      await b.ev(`druck("S", { shiftKey: true })`);
      await b.ev(`q("[data-k=auge]").click()`);
      await gleich(b, "zugedeckt", `[".ts-sp-notiz", ".ts-sp-loesung", ".ts-sp-material", ".ts-sp-decke button"].map(da).join()`, "false,false,false,true", 0);
      await b.ev(`druck("S", { shiftKey: true })`);
      await gleich(b, "⇧S deckt nichts auf", `da(".ts-sp-loesung")`, false, 0);
      await klick(b, ".ts-sp-decke button");
      await gleich(b, "wieder da", `[".ts-sp-notiz", ".ts-sp-loesung", ".ts-sp-material"].map(da).join()`, "true,false,true", 0);
      await fehlerfrei(b);
    });

    await probe("spalte: der Teiler, und was er sich merkt", async () => {
      await mass(1180, 820);
      await pult();
      const breit = () => b.ev(`px("#ts-stage")[0]`);
      const w0 = await breit();
      const zug = async (dx) => {
        const [x, y] = JSON.parse(await b.ev(`(function () { var r = q(".ts-sp-teiler").getBoundingClientRect(); return JSON.stringify([r.left + r.width / 2, r.top + 200]); })()`));
        const m = (type, x) => b.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", buttons: 1, clickCount: 1 });
        await m("mousePressed", x); await m("mouseMoved", x + dx / 2); await m("mouseMoved", x + dx); await m("mouseReleased", x + dx);
        await schlaf(150);
      };
      await zug(-150);
      const w1 = await breit();
      if (Math.abs(w0 - 150 - w1) > 6) klage("150 px nach links machen die Folie " + (w0 - w1) + " px schmaler");
      await gleich(b, "Kästen danach", "enge()", "", 0);
      await gleich(b, "Mängel danach", "mangel()", "", 0);
      await auf(b, "stein.html#speaker");
      await gleich(b, "nach dem Neuladen", `Math.abs(px("#ts-stage")[0] - ${w1}) <= 1`, true, 0);
      for (const dx of [-2000, 2000]) {
        await zug(dx);
        await gleich(b, `Anschlag ${dx}: Kästen`, "enge()", "", 0);
        const [f, n] = JSON.parse(await b.ev(`JSON.stringify([px("#ts-stage")[0], px(".ts-sp-notizkasten")[0]])`));
        if (f < 290 || n < 290) klage(`Anschlag ${dx}: Folie ${f}, Notiz ${n}`);
      }
      await b.ev(`q(".ts-sp-teiler").dispatchEvent(new MouseEvent("dblclick", { bubbles: true }))`);
      await gleich(b, "Doppelklick", `px("#ts-stage")[0]`, w0, 0);
      await b.ev(`q(".ts-sp-teiler").focus()`); await b.taste("ArrowLeft");
      await gleich(b, "Pfeil links", `px("#ts-stage")[0] < ${w0}`, true, 300);
      await gleich(b, "gemerkt", `(s => s.side < .6 && !s.high)((${speicher}).split || {})`, true, 0);
    });

    await probe("spalte: rechts oder darunter, und der Hinweis dazu", async () => {
      await mass(1180, 820);
      // Wo die Notiz wirklich steht, nicht was gespeichert ist.
      const ort = `(function () { var n = q(".ts-sp-notizkasten").getBoundingClientRect(), f = q("#ts-stage").getBoundingClientRect(); return n.left >= f.right - 1 ? "side" : n.top >= f.bottom - 1 ? "below" : "auf der Folie"; })()`;
      await pult(); await gleich(b, "frisch", ort, "side", 0);
      // Ein Speicher von früher, auch mit eigenem Teiler: kein Umzug, kein Fremdes verloren.
      await pult({ split: { slide: 0.5, notes: 0.65 }, help: true, noteDelta: 4, fremd: 7 });
      await gleich(b, "alter Speicher", ort, "side", 0);
      await b.ev(`typstage.pult.blatt(true); q('.ts-sp-blatt [data-ort="below"]').click()`);
      await gleich(b, "im Blatt nach unten", ort, "below", 300);
      await gleich(b, "der Speicher", `(s => [s.notesAt, s.fremd].join())(${speicher})`, "below,7", 0);
      await auf(b, "stein.html#speaker");
      await gleich(b, "unten bleibt unten", ort, "below", 0);
      // Unten steht dieselbe Notiz, samt Tabelle und Bild, und ↑ ↓ rollen.
      await b.ev(`typstage.goto(3, true)`); await schlaf(200);
      await gleich(b, "unten: Zeilen, Tabelle, Bild", `[8, 1, 1].join() === [".ts-nz-zeile", "table", ".ts-sp-papier"].map(s => q(".ts-sp-notiz").querySelectorAll(s).length).join()`, true, 0);
      const roll = await b.ev(`q(".ts-sp-notiz").scrollTop`);
      if (!(roll > 0)) klage("unten kommt der Teil zum Schritt nicht heran");
      await b.taste("ArrowUp"); await gleich(b, "↑ rollt", `q(".ts-sp-notiz").scrollTop < ${roll}`, true, 600);
      await b.ev(`druck("S", { shiftKey: true })`);
      await gleich(b, "unten: die Lösung", `da(".ts-sp-loesung") && /LOESUNG drei/.test(q(".ts-sp-loesung").textContent)`, true, 0);
      await b.ev(`typstage.pult.blatt(true); q('.ts-sp-blatt [data-ort="side"]').click()`);
      await gleich(b, "im Blatt nach rechts", `${ort} + "," + (${speicher}).notesAt`, "side,side", 0);
      await gleich(b, "danach: Kästen", "enge()", "", 0);
      // Zu wenig Platz: Hochkant steht sie darunter, ohne es sich zu merken.
      await mass(640, 900); await gleich(b, "schmal", `${ort} + "," + (${speicher}).notesAt`, "below,side", 600);
      await mass(1180, 820); await gleich(b, "wieder breit", ort, "side", 600);
      await fehlerfrei(b);
    });

    await probe("spalte: flaches Fenster", async () => {
      for (const [w, h] of [[844, 390], [760, 430], [1000, 460]]) {
        await mass(w, h); await pult({}, 1);
        await gleich(b, w + ": Kästen", "enge()", "", 500);
        await gleich(b, w + ": Folie und Notiz", `px("#ts-stage")[1] >= 90 && q(".ts-sp-notiz").clientHeight >= 28`, true, 0);
        await gleich(b, w + ": Ort und Zeit im Kopf", `[da(".ts-sp-ort"), da(".ts-sp-kopfzeit")].join()`, "true,true", 0);
      }
    });

    // Die Bildschirmtastatur gibt es hier nicht, nur das, was sie der Seite meldet. Sie
    // verschiebt nichts: Das Feld in Sicht zu holen ist Sache des Browsers.
    for (const [w, h, t] of [[1180, 820, 404], [1180, 728, 350], [820, 1180, 342]]) await probe(`spalte: Schreiben neben der Lösung, ${w}x${h}`, async () => {
      await mass(w, h);
      await pult({}, 5);
      await gleich(b, "die Folie", "ort()", "3.1", 1500);
      await b.ev(`druck("S", { shiftKey: true })`);
      await gleich(b, "erst die Folie", `q(".ts-sp-lsgteil").textContent`, "LOESUNG folie", 300);
      await klick(b, "#ts-stage .ts-textbox"); await schlaf(200);
      await gleich(b, "das Feld ist offen", `document.activeElement.tagName`, "TEXTAREA", 500);
      const lage = `["#ts-stage", ".ts-sp-loesung", ".ts-sp-leiste"].map(s => { var r = q(s).getBoundingClientRect(); return [r.left, r.top, r.width, r.height].map(Math.round); }).join()`, vor = await b.ev(lage);
      await b.ev(`Object.defineProperty(visualViewport, "height", { configurable: true, get: () => ${h - t} }); visualViewport.dispatchEvent(new Event("resize"))`);
      await schlaf(300); await gleich(b, "die Tastatur verschiebt nichts", lage, vor, 0);
      await gleich(b, "das Feld und die ersten Zeilen der Lösung sind frei", `[document.activeElement.getBoundingClientRect().bottom, q(".ts-sp-loesung").getBoundingClientRect().top + 120].map(y => y <= ${h - t}).join()`, "true,true", 0);
      await gleich(b, "zuerst das Feld", `q(".ts-sp-lsgteil").textContent`, "LOESUNG feld", 300);
      if (await b.ev(`px("#ts-stage")[0]`) < 430) klage("die Folie ist nur " + await b.ev(`px("#ts-stage")[0]`) + " px breit");
      await klick(b, "[data-k=loesung]");
      await gleich(b, "Zudecken: Karte, Notiz, Feld", `[da(".ts-sp-loesung"), da(".ts-sp-notiz"), document.activeElement.tagName].join()`, "false,true,TEXTAREA", 300);
      await b.taste("Escape");
      await b.ev(`Object.defineProperty(visualViewport, "height", { configurable: true, get: () => innerHeight }); visualViewport.dispatchEvent(new Event("resize"))`);
      await gleich(b, "danach wie vorher", `["#ts-stage", ".ts-sp-vorbild"].map(da).join()`, "true,true", 500);
      await fehlerfrei(b);
    });

    // ── viel ─────────────────────────────────────────────────────────────────

    // Steht jede Tabelle und jedes Bild ganz in der Kachel? Was gerollt werden
    // muss, muss es sagen. Und zwei Teile liegen nie aufeinander.
    const material = (rollt) => `(function () { var m = q(".ts-sp-material"), M = (m.dataset.neben ? m : m.querySelector(".ts-sp-stapel") || m).getBoundingClientRect(), aus = [];
      var t = [...m.querySelectorAll("table,.ts-sp-papier")].map(e => e.getBoundingClientRect());
      t.forEach(function (r, i) {
        if (!${rollt} && (r.left < M.left - 1 || r.right > M.right + 1 || r.top < M.top - 1 || r.bottom > M.bottom + 1)) aus.push("Teil " + i + " ragt heraus");
        if (r.height < 30) aus.push("Teil " + i + " ist nur " + Math.round(r.height) + " hoch");
        t.slice(i + 1).forEach(function (s) { if (Math.min(r.right, s.right) - Math.max(r.left, s.left) > 1 && Math.min(r.bottom, s.bottom) - Math.max(r.top, s.top) > 1) aus.push("Teile aufeinander"); }); });
      if (${rollt} && !m.dataset.mehr) aus.push("rollt, ohne es zu sagen");
      if (${rollt} && getComputedStyle(m, "::after").content === "none") aus.push("kein Pfeil");
      return t.length + " " + aus.join("; "); })()`;
    for (const [name, [w, h]] of Object.entries(FORMATE)) await probe("viel: Material steht ganz da, " + name, async () => {
      await mass(w, h);
      await auf(b, "viel.html#speaker");
      for (const [folie, n] of [[1, 3], [2, 2], [3, 1], [4, 3]]) for (const gross of [false, true]) {
        await b.ev(`typstage.goto(${folie}, true)`); await schlaf(200);
        if (!await b.ev(`da(".ts-sp-material")`)) {
          // Kein Platz unter der Folie: Alles steht in der Notiz.
          if (!gross) await gleich(b, `Folie ${folie + 1}, in der Notiz`, `[...q(".ts-sp-notiz").querySelectorAll("table,.ts-sp-papier")].filter(e => e.getBoundingClientRect().height >= 30 && e.getBoundingClientRect().right <= q(".ts-sp-notiz").getBoundingClientRect().right + 1).length`, n, 500);
          continue;
        }
        if (gross) { await b.ev(`q(".ts-sp-material").focus()`); await b.taste("Enter"); }
        await gleich(b, `Folie ${folie + 1}${gross ? ", groß" : ""}`, `!!q(".ts-sp-material").dataset.gross + " " + ${material(false)}`, gross + " " + n + " ", 500);
        if (gross) await gleich(b, `Folie ${folie + 1}, groß: Schrift`, `[...document.querySelectorAll(".ts-sp-material td")].every(e => parseFloat(getComputedStyle(e).fontSize) >= 14)`, true, 0);
        if (gross) { await b.taste(" "); await gleich(b, "Leertaste schließt und blättert nicht", `!!q(".ts-sp-material").dataset.gross + ort()`, "false" + (folie + 1) + ".1", 300); }
      }
      await b.ev(`typstage.goto(5, true)`); await schlaf(200);
      if (await b.ev(`da(".ts-sp-material")`)) {
        await b.ev(`q(".ts-sp-material").focus()`); await b.taste("Enter");
        await gleich(b, "zu groß auch für groß", material(true), "1 ", 500);
      } else if (name !== "iPad quer, App-Leiste") klage("kein Material");
      await fehlerfrei(b);
    });

    await probe("viel: lange Lösung und angeschnittene Zeile", async () => {
      for (const ort of ["side", "below"]) {
        await mass(1180, 820); await auf(b, "viel.html#speaker");
        await b.ev(`typstage.pult.notizOrt("${ort}"); typstage.goto(8, true); druck("S", { shiftKey: true })`); await schlaf(300);
        await gleich(b, ort + ": Ort und Karte", `ort() + da(".ts-sp-loesung")`, "7.3true", 500);
        const pfeil = `[q(".ts-sp-loesung").dataset.mehr || "", getComputedStyle(q(".ts-sp-loesung"), "::after").content !== "none"].join()`;
        await gleich(b, ort + ": die Lösung sagt, dass noch etwas kommt", pfeil, "↓,true", 300);
        await b.ev(`q(".ts-sp-lsgleib").scrollTop = 99999`); await gleich(b, ort + ": am Ende nicht mehr", pfeil, ",false", 500);
        await gleich(b, ort + ": Leitwort der Lösung", `getComputedStyle(q(".ts-sp-loesung .ts-nz-leit")).fontWeight`, "400", 0);
        await b.ev(`druck("S", { shiftKey: true })`); await mass(1180, 728); for (let i = 0; i < 8 && ort === "side"; i++) await b.taste("+"); await schlaf(300);
        await gleich(b, ort + ": oben keine halbe Zeile", `(function () { var N = q(".ts-sp-notiz").getBoundingClientRect(), t = q(".ts-sp-notiz").scrollTop > 0;
          return t + "" + [...document.querySelectorAll(".ts-nz-zeile")].map(e => e.getBoundingClientRect()).filter(r => r.top < N.top - 1 && r.bottom > N.top + 4).length; })()`, "true0", 0);
        await gleich(b, ort + ": der Pfeil liegt auf keinem Wort", `(function () { var k = q(".ts-sp-notizkasten").getBoundingClientRect(), g = document.createRange(), aus = 0;
          document.querySelectorAll(".ts-nz-zeile p,.ts-nz-zeile div").forEach(function (z) { g.selectNodeContents(z);
            [...g.getClientRects()].forEach(function (r) { if (r.right > k.right - 30 && r.bottom > k.bottom - 28 && r.top < k.bottom - 4) aus++; }); });
          return !!q(".ts-sp-notizkasten").dataset.mehr + "" + aus; })()`, "true0", 0);
      }
    });

    // Wird es enger, bleiben von den übrigen Teilen erst zwei Zeilen, dann eine.
    await probe("viel: zwei Zeilen vor einer", async () => {
      await mass(1180, 900); await b.ev(`localStorage.clear()`); await auf(b, "viel.html#speaker"); await b.ev(`typstage.goto(8, true)`); await schlaf(400);
      const gesehen = [];
      for (let h = 900; h >= 520; h -= 20) {
        await mass(1180, h); await schlaf(250);
        gesehen.push(await b.ev(`[...new Set([...document.querySelectorAll(".ts-nz-zeile[data-kurz]")].map(e => e.dataset.kurz))].join("") || "0"`));
        const hoch = await b.ev(`[...document.querySelectorAll('.ts-nz-zeile[data-kurz="2"]')].filter(e => e.getBoundingClientRect().height > 2.6 * (parseFloat(getComputedStyle(e).lineHeight) || 1e9)).length`);
        if (hoch) klage("bei " + h + " ist ein Teil höher als zwei Zeilen");
      }
      if (!/^0*2+1*$/.test(gesehen.join(""))) klage("von hoch nach flach: " + gesehen.join(" "));
    });

    await probe("viel: Verweise führen nirgendwohin, ein Kästchen steht in der Zeile", async () => {
      await mass(1180, 820);
      await auf(b, "viel.html#speaker");
      await b.ev(`typstage.goto(typstage.steps.length - 1, true); druck("S", { shiftKey: true })`); await schlaf(300);
      for (const k of [".ts-sp-notiz", ".ts-sp-lsgleib"]) for (const t of ["NETZ", "INTERN"]) {
        const [x, y] = JSON.parse(await b.ev(`(function () { var w = document.createTreeWalker(q("${k}"), 4), n, g = document.createRange();
          while ((n = w.nextNode())) if (n.data.indexOf("${t}") >= 0) { g.setStart(n, n.data.indexOf("${t}")); g.setEnd(n, n.data.indexOf("${t}") + 4);
            var r = g.getBoundingClientRect(); return JSON.stringify([r.left + r.width / 2, r.top + r.height / 2]); } })()`));
        for (const type of ["mousePressed", "mouseReleased"]) await b.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
        await schlaf(300);
        await gleich(b, k + ", " + t, `(location.protocol + location.hash) + typeof typstage`, "file:#speakerobject", 500);
        if (await b.ev("typeof typstage") !== "object") return;
      }
      await gleich(b, "das Kästchen in der Zeile", `(function () { var s = q(".ts-zeichen svg"); return getComputedStyle(s).display + (s.getBoundingClientRect().height < 40); })()`, "inline-blocktrue", 0);
    });

    // ── hand ─────────────────────────────────────────────────────────────────

    await probe("hand: der Rollstand bleibt auf der Folie", async () => {
      await mass(1180, 820);
      await auf(b, "de.html#speaker");
      const roll = `Math.round(document.querySelector(".ts-sp-notiz").scrollTop)`;
      await b.ev(`typstage.goto(1, true); document.querySelector(".ts-sp-notiz").scrollTop = 120`);
      await gleich(b, "gerollt", roll, 120, 0);
      await b.taste("ArrowRight"); await schlaf(200);
      await gleich(b, "der Ort", "ort()", "2.2", 0);
      await gleich(b, "der Rollstand nach →", roll, 120, 0);
      await b.ev(`typstage.goto(5, true); typstage.goto(1, true)`);
      await gleich(b, "der Rollstand nach einem Folienwechsel", roll, 0, 0);
    });

    // Seit 0.6.0 sitzen im Kopf mehr Knöpfe (Lösung, Auge, ⤢); A− und A+ tragen
    // `data-um`. Rechts steht die Größe an der Zeile, unten an der ganzen Notiz.
    for (const ort of ["side", "below"]) await probe("hand: A− und A+, danach blättert →, " + ort, async () => {
      await mass(1180, 820);
      await auf(b, "de.html#speaker");
      await b.ev(`typstage.pult.notizOrt("${ort}"); typstage.goto(1, true)`); await schlaf(100);
      const px = await b.ev("typstage.sprecher.notizPx()");
      const K = (n) => `[data-k="${["", "kleiner", "groesser"][n]}"]`;
      await gleich(b, "Trefferflächen", `[...document.querySelectorAll(".ts-sp-notizkasten > button")].filter(k => k.offsetParent).map(function (k) {
        var r = k.getBoundingClientRect();
        // Und die Fläche gehört ihm auch: nichts liegt darüber, nichts schneidet sie ab.
        return r.width >= 44 && r.height >= 44 && [[3, 3], [r.width - 3, 3], [3, r.height - 3], [r.width - 3, r.height - 3]]
          .every(p => document.elementFromPoint(r.left + p[0], r.top + p[1]).closest("button") === k); }).join()`, "true,true,true,true", 0);
      await klick(b, K(2)); await klick(b, K(2)); await klick(b, K(1));
      await gleich(b, "die Größe", "typstage.sprecher.notizPx()", px + 2, 0);
      await gleich(b, "die Schrift", `parseFloat(document.querySelector(".ts-nz-jetzt .ts-nz-zeile").style.fontSize)`, px + 2, 0);
      await b.taste(" ");
      await gleich(b, "Größe nach der Leertaste", "typstage.sprecher.notizPx()", px + 2, 0);
      await gleich(b, "der Ort nach der Leertaste", "ort()", "2.2", 600);
    });

    await probe("hand: d an und aus, der Titel der Notiz, der Kopf ohne Vortragsfenster", async () => {
      await mass(1180, 820);
      await auf(b, "fr.html#speaker");
      await b.ev(`typstage.pult.notizOrt("side"); typstage.pult.modul("elapsed", false); typstage.pult.modul("target", false)`);
      await gleich(b, "der Titel", `q(".ts-sp-notizkasten .ts-sp-marke").textContent`, "Note", 0);
      const zeiten = `da("#ts-sp-blatt .ts-sp-ziel")`;
      await b.taste("d"); await gleich(b, "d zeigt die Vortragszeiten", zeiten, true, 500);
      await b.taste("d"); await gleich(b, "das zweite nimmt sie weg", zeiten, false, 500);
      await b.taste("d"); await gleich(b, "das dritte bringt sie wieder", zeiten, true, 500);
      await b.taste("Escape");
      // Ohne App dazwischen lässt sich das Vortragsfenster öffnen, und der Knopf sagt es.
      await gleich(b, "der Knopf", `q(".ts-sp-saal").textContent + q(".ts-sp-saal").disabled`, "Projecteur : non connectéfalse", 8000);
      await b.ev(`window.AUF = 0; window.open = function () { AUF++; return null; }`); await schlaf(450); await klick(b, ".ts-sp-saal");
      await gleich(b, "ein Tipp öffnet das Fenster", "AUF", 1, 500);
    });

    // Jeder sichtbare Knopf einmal echt geklickt: Danach hält keiner den Fokus.
    await probe("hand: kein Knopf behält den Fokus", async () => {
      await mass(1180, 820);
      await auf(b, "de.html#speaker");
      // Der große Knopf im Kopf öffnet ein Vortragsfenster; das stünde den nächsten Proben im Weg.
      await b.ev("window.open = () => null");
      const alle = `[...document.querySelectorAll("#ts-speaker button")].filter(k => k.offsetParent && !k.disabled)`;
      const n = await b.ev(alle + ".length");
      if (n < 10) klage("nur " + n + " Knöpfe, die Probe misst nichts");
      for (let i = 0; i < n; i++) {
        const name = await b.ev(`(function () { document.querySelectorAll("[data-hier]").forEach(k => k.removeAttribute("data-hier"));
          var k = ${alle}[${i}]; if (!k) return ""; k.dataset.hier = "1"; return k.getAttribute("aria-label") || k.title || k.textContent; })()`);
        if (!name) continue;
        await klick(b, "[data-hier]");
        await gleich(b, `der Fokus nach „${name}“`, `(function () { var a = document.activeElement;
          return a.tagName === "BUTTON" && !a.closest(".ts-sp-blatt") ? a.title || a.textContent : ""; })()`, "", 0);
        await b.ev(`document.activeElement.blur(); typstage.pult.blatt(false); document.activeElement.blur()`);
      }
    });

    await probe("hand: Schwarz im Vortragsfenster, ohne Pult", async () => {
      await auf(b, "de.html");
      for (const k of ["b", "."]) {
        await b.taste(k);
        await gleich(b, k + " macht schwarz", "dunkel()", true, 300);
        await b.ev(`druck("${k}", { repeat: true })`);
        // Die Wache schlägt jede Sekunde und löst, was kein Pult mehr hält.
        await schlaf(2300);
        await gleich(b, k + " bleibt schwarz", "dunkel()", true, 0);
        await auf2(b);
        await gleich(b, k + " nach dem Neuladen", "dunkel()", true, 0);
        await schlaf(1300);
        await gleich(b, k + " eine Sekunde danach", "dunkel()", true, 0);
        await b.taste(k);
        await gleich(b, k + " macht hell", "dunkel()", false, 300);
      }
      await b.ev(`druck("b", { metaKey: true })`);
      await gleich(b, "Cmd+B", "dunkel()", false, 0);
      async function auf2(w) {
        await w.ev("typstage = null; location.reload()").catch(() => {});
        for (let i = 0; i < 100 && !await w.ev(`!!(window.typstage && document.readyState === "complete")`).catch(() => false); i++) await schlaf(50);
        await schlaf(200); await w.ev(HELFER);
      }
    });

    await probe("hand: Wörter stehen ganz da, Hinweise in der Sprache des Decks", async () => {
      // Eine kleine Zeile der Lupe ist mit Absicht gekürzt, ein Tipp zeigt sie ganz.
      for (const l of ["de", "fr"]) for (const [w, h] of [[1180, 820], [820, 1180], [1440, 900]]) {
        await mass(w, h);
        await auf(b, l + ".html#speaker");
        await gleich(b, `${l} ${w}: gekürzt`, `[...document.querySelectorAll("#ts-speaker *")].filter(e => e.offsetParent && !e.dataset.kurz
          && getComputedStyle(e).textOverflow === "ellipsis" && e.scrollWidth > e.clientWidth + 1).map(e => e.textContent).join()`, "", 0);
        await gleich(b, `${l}: englischer Hinweis`, `[...document.querySelectorAll("#ts-speaker [title],#ts-speaker [aria-label]")]
          .map(e => e.title + " " + e.getAttribute("aria-label")).filter(t => /shortcut|keyboard|smaller|larger/i.test(t)).join()`, "", 0);
      }
      await b.ruf("Emulation.clearDeviceMetricsOverride", {});
    });

    // Zuletzt, weil ein zweites Fenster aufgeht.
    await probe("hand: Schwarz im Vortragsfenster, mit Pult", async () => {
      await auf(b, "de.html");
      await b.taste("n");
      const p = await b.zweites();
      for (let i = 0; i < 100 && !await p.ev(`!!(window.typstage && document.readyState === "complete" && typstage.kanal.verbunden())`).catch(() => false); i++) await schlaf(100);
      await p.ev(HELFER); await schlaf(1500);
      await b.ev(`druck(".")`);
      await gleich(p, "das Pult weiß es", "typstage.sprecher.schwarz()", true, 500);
      await p.ev(`druck(".")`);
      await gleich(b, "das Pult macht hell", "dunkel()", false, 500);
      await p.ev(`druck("b")`);
      await gleich(b, "das Pult macht schwarz", "dunkel()", true, 500);
      await b.ev(`druck("b")`);
      await gleich(b, "das Vortragsfenster macht hell", "dunkel()", false, 0);
      await schlaf(1800);
      await gleich(b, "und dabei bleibt es", "dunkel()", false, 0);
      await gleich(p, "auch am Pult", "typstage.sprecher.schwarz()", false, 0);
      // Ein Schwarz vom Pult löst die Wache weiter, wenn das Pult geht.
      await p.ev(`druck("b")`);
      await gleich(b, "noch einmal schwarz", "dunkel()", true, 500);
      await p.ev("setTimeout(() => window.close(), 50)").catch(() => {});
      await gleich(b, "ohne Pult wird es hell", "dunkel()", false, 4000);
    });
  } catch (e) {
    klagen.push("abgebrochen: " + (e.stderr ? String(e.stderr) : e.stack));
  } finally {
    if (b) await b.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  if (klagen.length) {
    console.log("Notiz: " + klagen.length + " Beanstandung(en)");
    for (const k of klagen) console.log("  - " + k);
    process.exit(1);
  }
  console.log("Notiz: gelesen in Zeilen und Material, die Bühne behält nichts, die Griffe am Pult sitzen");
})();
