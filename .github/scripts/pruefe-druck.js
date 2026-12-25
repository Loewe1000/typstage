// pruefe-druck.js — das Deck auf Papier, wie es der Browser druckt.
//
// Gedruckt wird wirklich (`Page.printToPDF`, das `beforeprint` und `afterprint`
// auslöst wie ⌘P), und nachgesehen wird im PDF: Seiten, Maß, Text und, weil die
// Folien aus Umrissen bestehen, die Farben auf jeder Seite.
//
//   node .github/scripts/pruefe-druck.js [--browser /pfad] [--behalten ordner]
//
// Gebraucht: node 22, typst, Chrome, poppler (pdfinfo, pdftotext, pdftoppm).
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path"), http = require("http");
const arg = (n) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : null; };
const WURZEL = path.resolve(__dirname, "..", "..");

// Jede Farbe kommt genau einmal vor. Vor den fünf Folien steht die Titelfolie.
const DECK = `#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Steigung])
#let feld(f, w: 120pt) = rect(width: w, height: 60pt, fill: rgb(f), stroke: none)

== Eins
#textbox("feld", width: 60%, height: 60pt)

== Zwei
#alternatives(feld("#ff0000", w: 240pt), feld("#00ff00", w: 180pt), feld("#0000ff"))
#anim(feld("#ff00ff"))

== Drei
#scene("kasten", t => rect(width: 120pt, height: 60pt, stroke: none,
  fill: if t < 0.5 { rgb("#00ffff") } else if t < 1.5 { rgb("#ffff00") } else { rgb("#008000") }),
  stops: (0, 1, 2), width: 120pt, height: 60pt)

== Vier
Text

== Fünf
#flipbook(t => rect(width: 120pt, height: 60pt, stroke: none, fill: if t < 0.1 { rgb("#800000") } else { rgb("#808000") }),
  frames: 6, width: 120pt, height: 60pt, loop: false)
#textbox("hinten", width: 40%, height: 30pt)
`;
// Die Leinwand eines Modells ist auf das Fenster gerechnet und rosa; auf dem
// Blatt soll das Standbild darunter stehen, und das ist grün.
const MODELL = `#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Modell])
== Eins
#model("m", shape((-2, -2), (2, -2), (2, 2), (-2, 2), paint: (
  (view: 0, fill: rgb("#ff00ff")), (view: 1, fill: rgb("#00ff00")))), camera: (-2, -2, 2, 2),
  edges: 0, width: 200pt, height: 200pt, still: (view: 1))
`;

const FARBEN = { rot: "ff0000", gruen: "00ff00", blau: "0000ff", rosa: "ff00ff",
                 halt1: "00ffff", halt2: "ffff00", halt3: "008000", kino1: "800000", kino2: "808000", tinte: "ff8000", tinte2: "8000ff" };

const klagen = [];
let fall = "";
const klage = (t) => klagen.push(fall + ": " + t);
const gleich = (was, ist, soll) => {
  if (JSON.stringify(ist) !== JSON.stringify(soll)) klage(`${was} ist ${JSON.stringify(ist)}, erwartet ${JSON.stringify(soll)}`);
};

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-druck-"));
  let b, server;
  try {
    const pkg = path.join(tmp, "pkg", "preview", "typstage");
    fs.mkdirSync(pkg, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(pkg, "0.7.0"));
    for (const [n, q] of [["deck", DECK], ["modell", MODELL]]) {
      fs.writeFileSync(path.join(tmp, n + ".typ"), q);
      execFileSync("typst", ["compile", "--format", "html", "--features", "html", "--package-path", path.join(tmp, "pkg"),
        "--root", tmp, path.join(tmp, n + ".typ"), path.join(tmp, n + ".html")], { stdio: ["ignore", "ignore", "pipe"] });
    }
    // Ein Kasten hinter der Bühne, wie ihn eine Erweiterung oder ein `extra` anhängt:
    // er ergab eine Leerseite.
    const deck = fs.readFileSync(path.join(tmp, "deck.html"), "utf8")
      .replace("</body>", '<div style="height:40px">Fremdes</div></body>');
    server = http.createServer((q, r) => { r.setHeader("Content-Type", "text/html; charset=utf-8"); r.end(/modell/.test(q.url) ? fs.readFileSync(path.join(tmp, "modell.html")) : deck); });
    await new Promise((r) => server.listen(0, "127.0.0.1", r));
    const url = "http://127.0.0.1:" + server.address().port + "/deck.html";
    b = await starte(arg("--browser") || chromePfad());
    const { ev } = b;

    const laden = async (mehr) => {
      await b.navigiere("about:blank");
      await b.navigiere(url + "?" + Math.random() + (mehr || ""));
      for (let i = 0; i < 100 && !(await ev(`!!window.typstage && document.readyState === "complete"`)); i++) await schlaf(100);
      await schlaf(600);
    };
    let nr = 0;
    // Druckt und gibt zurück, was auf dem Papier steht.
    const drucke = async () => {
      const f = path.join(tmp, `${++nr}.pdf`);
      const a = await b.ruf("Page.printToPDF", { preferCSSPageSize: true, printBackground: true });
      fs.writeFileSync(f, Buffer.from(a.result.data, "base64"));
      if (arg("--behalten")) fs.copyFileSync(f, path.join(arg("--behalten"), `druck-${nr}.pdf`));
      const info = execFileSync("pdfinfo", [f], { encoding: "utf8" });
      const seiten = +/Pages:\s+(\d+)/.exec(info)[1];
      const mass = /Page size:\s+([\d.]+) x ([\d.]+)/.exec(info).slice(1).map(Number);
      const text = execFileSync("pdftotext", ["-layout", f, "-"], { encoding: "utf8" }).split("\f").slice(0, seiten);
      execFileSync("pdftoppm", ["-r", "72", f, path.join(tmp, "s" + nr)]);
      const bilder = fs.readdirSync(tmp).filter((x) => x.startsWith("s" + nr + "-")).sort().map((x) => {
        const d = fs.readFileSync(path.join(tmp, x)), k = /^P6\s+(\d+)\s+(\d+)\s+255\s/.exec(d.subarray(0, 40).toString("latin1"));
        const w = +k[1], h = +k[2], p = d.subarray(k[0].length), farben = {}, lage = {};
        for (const n in FARBEN) {
          const s = [0, 2, 4].map((i) => parseInt(FARBEN[n].slice(i, i + 2), 16));
          let z = 0, x0 = 1e9, y0 = 1e9, x1 = -1, y1 = -1;
          for (let i = 0; i < w * h; i++) {
            if (Math.abs(p[3 * i] - s[0]) < 24 && Math.abs(p[3 * i + 1] - s[1]) < 24 && Math.abs(p[3 * i + 2] - s[2]) < 24) {
              z++; const X = i % w, Y = i / w | 0;
              x0 = Math.min(x0, X); x1 = Math.max(x1, X); y0 = Math.min(y0, Y); y1 = Math.max(y1, Y);
            }
          }
          if (z > 30) { farben[n] = z; lage[n] = [x0, y0, x1, y1]; }
        }
        return { farben, lage };
      });
      return { seiten, mass, text, farben: bilder.map((x) => Object.keys(x.farben).sort().join()), lage: bilder.map((x) => x.lage), pdf: f };
    };
    // Alles, was am Deck zu sehen oder zu lesen ist, als Prüfstoff für „keine Spur“.
    const stand = () => ev(`document.title + document.head.innerHTML.length + document.body.outerHTML`);
    const spurlos = async (vorher) => {
      const n = await stand();
      let i = 0;
      while (i < n.length && n[i] === vorher[i]) i++;
      if (n !== vorher) klage(`danach ist das Deck nicht wie vorher: „${vorher.slice(i - 60, i + 60)}“ wurde „${n.slice(i - 60, i + 60)}“`);
    };
    const dok = (mehr) => ev(`JSON.stringify(Object.assign({ v: 1, art: "typstage-klasse", ep: "cccccc", rev: 3,
      klasse: { id: "7a", name: "7a" }, format: typstage.pruef.klasse().dok.format, striche: [
        { i: "cccccc-1", an: "folie:f:Vier", f: "#ff8000", w: 6, p: [1000, 3000, 2000, 0] }] }, ${mehr || "{}"}))`);
    const FOLIEN = ["", "", "blau,rosa", "halt3", "", "kino1"];

    fall = "⌘P im Vortrag, ohne Ergänzungen";
    await laden();
    // Einmal durch: ihre Rahmen bekommt jede Folie erst, wenn sie drankommt.
    for (let i = 0, n = await ev(`typstage.steps.length`); i <= n; i++) { await ev(`typstage.goto(${i % n}, true)`); await schlaf(60); }
    await schlaf(600);
    const vorher = await stand();
    let p = await drucke();
    gleich("Seiten", p.seiten, 6);
    gleich("Maß in pt", p.mass.map(Math.round), [842, 474]);
    gleich("Farben je Seite, nur der letzte Schritt", p.farben, FOLIEN);
    if (/Fremdes/.test(p.text.join())) klage("Fremdes steht mit auf dem Papier");
    await spurlos(vorher);

    fall = "⌘P mitten im Vortrag, mit Strichen";
    await ev(`typstage.goto(typstage.steps.findIndex(function (s) { return s.slide === 3; }), true)`);
    await ev(`typstage.klasse.neu("7a").then(function () { return typstage.klasse.laden(${JSON.stringify(await dok(`{ bis: "f:Zwei",
      striche: [{ i: "cccccc-1", an: "folie:f:Eins", f: "#ff8000", w: 6, p: [1000, 3000, 2000, 0] },
        { i: "cccccc-3", an: "folie:f:Eins", f: "#ffffff", w: 6, p: [5000, 4000, 2000, 0] },
        { i: "cccccc-2", an: "folie:f:Vier", f: "#8000ff", w: 6, k: [0.5, 0.5, 0.5, 0.5], p: [1000, 1000, 2000, 0] }],
      texte: { feld: { t: "Merksatz", r: 1, von: "cccccc" }, hinten: { t: "x\\n".repeat(99), r: 1, von: "cccccc" } },
      verdraengt: [{ art: "text", name: "hinten", t: "nie gesehen", r: 1, von: "cccccc" }] }`))}, { titel: 1, ersetzen: 1 }); })`);
    await schlaf(900);
    const mitten = await stand();
    p = await drucke();
    gleich("Seiten, denn schlichtes ⌘P endet nicht bei „bis hier“", p.seiten, 6);
    gleich("Farben je Seite", p.farben, ["", "tinte", "blau,rosa", "halt3", "tinte2", "kino1"]);
    const nah = (was, l, soll) => { if (!l || l.some((z, i) => Math.abs(z - soll[i]) > 3)) klage(`${was} liegt bei ${l}, erwartet ${soll}`); };
    nah("der Strich", p.lage[1].tinte, [97, 297, 303, 303]);
    // Ein weißer Strich auf Weiß bleibt weiß: Striche haben keinen Rand, auch auf
    // Papier nicht (Entscheidung der Lehrkraft).
    // Vergrößert gelesen, bei 72 dpi rundet poppler die 0,3 pt weg.
    execFileSync("pdftoppm", ["-r", "360", "-f", "2", "-l", "2", "-x", "2600", "-y", "1960", "-W", "800", "-H", "80",
      "-gray", "-singlefile", p.pdf, path.join(tmp, "rand")]);
    const grau = fs.readFileSync(path.join(tmp, "rand.pgm")).filter((x) => x > 130 && x < 180).length;
    if (grau > 200) klage(`der weiße Strich hat einen Rand (${grau} graue Punkte)`);
    // Mit herangefahrener Kamera gezeichnet: auf Papier dort, wo es hingehörte, und halb so breit.
    nah("der Strich im Ausschnitt", p.lage[4].tinte2, [469, 285, 572, 288]);
    if (!/Merksatz/.test(p.text[1])) klage("der Text im Feld fehlt");
    await spurlos(mitten);
    gleich("und es steht noch dort", await ev(`typstage.pruef.stand().folie`), 3);

    fall = "die Stunde, nur bis hier";
    gleich("angekündigt", await ev(`typstage.pruef.druck(true).seiten`), 3);
    gleich("der Name der Datei", await ev(`document.title.replace(/\\d{4}-\\d\\d-\\d\\d$/, "HEUTE")`), "7a – Steigung – HEUTE");
    p = await drucke();
    gleich("Seiten", p.seiten, 3);
    gleich("Farben je Seite", p.farben, ["", "tinte", "blau,rosa"]);
    if (/nie gesehen/.test(p.text.join())) klage("verdrängter Text von einer Folie hinter dem Ende ist dabei");
    await ev(`typstage.pruef.druck(false)`);
    await spurlos(mitten);

    // Der Knopf ohne App druckt dieses Fenster und räumt danach selbst auf.
    fall = "Stunde als PDF im Browser";
    gleich("gedruckt", await ev(`(function () { var n = 0, echt = window.print;
      window.print = function () { dispatchEvent(new Event("beforeprint"));
        n = document.querySelectorAll(".ts-slide:not([data-druck=aus])").length; dispatchEvent(new Event("afterprint")); };
      return typstage.klasse.pdf().then(function (o) { window.print = echt; return n + "" + o.ok; }); })()`), "3true");
    await spurlos(mitten);
    // Die WKWebView einer älteren App überhört `print()`.
    gleich("ein Fenster, das nicht druckt, sagt es", await ev(`(function () { var echt = window.print;
      window.print = function () {};
      return typstage.klasse.pdf().then(function (o) { window.print = echt; return JSON.stringify(o); }); })()`), '{"fehler":"druck"}');
    await spurlos(mitten);

    fall = "aus dem Pult";
    await laden("#speaker");
    p = await drucke();
    gleich("Seiten", p.seiten, 6);
    gleich("Farben je Seite", p.farben, FOLIEN);

    fall = "ein Modell";
    // Schmaler als das Blatt: In einem breiten Fenster fiele der Fehler nicht auf.
    await b.ruf("Emulation.setDeviceMetricsOverride", { width: 640, height: 400, deviceScaleFactor: 1, mobile: false });
    await b.navigiere(url.replace("deck", "modell") + "#2");
    await schlaf(1500);
    p = await drucke();
    await b.ruf("Emulation.clearDeviceMetricsOverride");
    gleich("Farben", p.farben, ["", "gruen"]);
    const m = (p.lage[1] || {}).gruen || [0, 0, 0, 0];
    if (Math.abs(m[2] - m[0] - 200) > 3 || Math.abs(m[3] - m[1] - 200) > 3) klage(`es ist ${m[2] - m[0]} x ${m[3] - m[1]} pt groß, erwartet 200 x 200`);

    fall = "#druck, die Ansicht der App";
    await laden("#druck");
    const lager = await ev(`JSON.stringify(localStorage) + JSON.stringify(sessionStorage)`);
    const lang = Array.from({ length: 400 }, (_, i) => "Zeile " + (i + 1)).join("\n");
    const auftrag = await dok(`{ bis: "f:Fünf", folien: { "f:Weg": { titel: "Alte Folie", nr: 7, gleiche: 1 } },
      striche: [{ i: "cccccc-1", an: "folie:f:Vier", f: "#ff8000", w: 6, p: [1000, 3000, 2000, 0] },
        { i: "cccccc-2", an: "folie:f:Weg", f: "#8000ff", w: 6, p: [1000, 3000, 2000, 0] }],
      texte: { feld: { t: ${JSON.stringify(lang)}, r: 1 }, fort: { t: "verwaister Text", r: 1 } },
      verdraengt: [{ art: "text", name: "feld", t: "unterlegener Text" }] }`);
    const a = JSON.parse(await ev(`Promise.resolve(typstage.app.nimm("druck", { doc: ${JSON.stringify(auftrag)} })).then(JSON.stringify)`));
    p = await drucke();
    gleich("angekündigt wie gedruckt", a.seiten, p.seiten);
    gleich("Format", a.format.map(Math.round), [842, 474]);
    gleich("die Folien", p.farben.slice(0, 6), ["", "", "blau,rosa", "halt3", "tinte", "kino1"]);
    const rest = p.text.slice(6).join("\n");
    gleich("der verwaiste Strich", p.farben.slice(6).filter((x) => x === "tinte2").length, 1);
    for (const t of ["Alte Folie (7)", "verwaister Text", "unterlegener Text"]) if (!rest.includes(t)) klage(`„${t}“ fehlt am Ende`);
    const fehlt = Array.from({ length: 400 }, (_, i) => i + 1).filter((i) => !new RegExp("Zeile " + i + "\\b").test(rest));
    if (fehlt.length) klage(`vom langen Text fehlen ${fehlt.length} Zeilen, die erste ${fehlt[0]}`);
    gleich("die Ablage bleibt unberührt", await ev(`JSON.stringify(localStorage) + JSON.stringify(sessionStorage)`), lager);
    // Ein Dokument aus einem Deck in anderem Maß: Der Ausschnitt der Kamera zieht mit.
    // Gezeichnet auf 421 x 474, also mittig mit 210 pt Rand: x = 210 + (0,5 · 421 + 100 · 0,5).
    const schmal = await dok(`{ bis: "f:Fünf", format: [420.945, 473.5625], striche: [{ i: "cccccc-1", an: "folie:f:Vier",
      f: "#ff8000", w: 6, k: [0.5, 0.5, 0.5, 0.5], p: [1000, 1000, 2000, 0] }] }`);
    await ev(`typstage.app.nimm("druck", { doc: ${JSON.stringify(schmal)} })`);
    p = await drucke();
    nah("ein Strich im Ausschnitt aus einem schmaleren Deck", p.lage[4].tinte, [469, 285, 572, 288]);
    gleich("Unlesbares wird abgelehnt", await ev(`(function () { try { typstage.app.nimm("druck", { doc: "{" }); return "angenommen"; }
      catch (x) { return "abgelehnt"; } })()`), "abgelehnt");
  } catch (e) {
    klagen.push(fall + ": abgebrochen: " + (e.stderr ? String(e.stderr) : e.stack));
  } finally {
    if (b) await b.ende();
    if (server) { if (server.closeAllConnections) server.closeAllConnections(); server.close(); }
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  if (klagen.length) {
    console.log("Druck: " + klagen.length + " Beanstandung(en)");
    klagen.forEach((k) => console.log("  - " + k));
    process.exitCode = 1;
  } else console.log("Druck: jede Folie ein Blatt mit ihrem letzten Schritt, Striche an ihrem Ort, danach keine Spur");
})();
