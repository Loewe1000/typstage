// pruefe-loesung.js — die Musterlösung bleibt am Pult.
//
// Ein Deck mit Notiz und Lösungen, eine Bühne, zwei Pulte, verbunden wie in der
// App. Alles, was sonst reist, reist: geblättert, gezeichnet, geschrieben,
// Klasse gewählt, neu geladen, gedruckt. Danach wird jede Stelle abgesucht, an der
// die Klasse etwas zu sehen bekäme oder die eine Datei wird.
//
//   node .github/scripts/pruefe-loesung.js [--browser /pfad] [--nur kanal]
//
// Gesucht wird doppelt. Ein Prüfwort findet Text. Ein Bild besteht aber aus
// Umrissen, darum trägt jede Zeichnung zusätzlich eine Farbe, die es im Deck
// sonst nirgends gibt.
//
// Gebraucht: node 22, typst, Chrome, poppler (pdftotext, pdftoppm).
const { weiche, urteil, WURZEL } = require("./decklauf/weiche.js");
const { schlaf } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");
const arg = (n) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : null; };

const DECK = `#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Leck], 
  pages: sys.inputs.at("seiten", default: "slide"),
  handout: if "handzettel" in sys.inputs { 1 } else { false })
#let bild = rect(width: 60pt, height: 60pt, fill: rgb("#7b1fa2"), stroke: none)[PRUEFWORT]
#let notizbild = rect(width: 60pt, height: 60pt, fill: rgb("#1fa27b"), stroke: none)[NOTIZWORT]

== Eins
#speaker-note[
  / 1: NOTIZWORT eins
  / 2: NOTIZWORT zwei
  #table(columns: 2, [NOTIZWORT], [b])
  #notizbild
]
#textbox("ideen", height: 2cm, solution: [- PRUEFWORT: $m = 2$ #bild])
#anim[a]
#solution[
  / 1: PRUEFWORT
  #bild
]

== Zwei
#solution[PRUEFWORT]
#anim[b]
`;
// Je Sache ihr Wort und ihre Farbe. Die Notiz darf auf Papier stehen, die Lösung nicht.
const LOESUNG = { was: "die Lösung", wort: /PRUEFWORT/, farbe: [0x7b, 0x1f, 0xa2] };
const NOTIZ = { was: "die Notiz", wort: /NOTIZWORT/, farbe: [0x1f, 0xa2, 0x7b] };

// Läuft auf der Seite mit den Rahmen S, A und B.
const HELFER = `
window.verrat = function (t) { return /PRUEFWORT|NOTIZWORT|7b1fa2|1fa27b/i.test(t); };
// Das ganze Dokument eines Fensters, auch was in einer Vorlage liegt.
window.seite = function (w) { return frames[w].document.documentElement.outerHTML; };
window.ablagen = function () {
  var f = frames.S, aus = [];
  [f.localStorage, f.sessionStorage].forEach(function (s) {
    for (var i = 0; i < s.length; i++) aus.push(s.key(i) + "=" + s.getItem(s.key(i)));
  });
  return aus.join("\\n") + JSON.stringify(ABLAGE);
};
window.karte = function (w) { return frames[w].document.querySelector(".ts-sp-loesung"); };
window.offen = function (w) { var k = karte(w); return !!k && k.getClientRects().length > 0 && /PRUEFWORT/.test(k.textContent); };
// Zu heißt: Der Inhalt ist fort, nicht nur versteckt.
window.fort = function (w) { var k = karte(w); return !k.getClientRects().length && !/PRUEFWORT|7b1fa2/i.test(k.innerHTML); };
window.oeffnen = function (w) { if (!offen(w)) taste(w, "S", { shiftKey: true }); return offen(w); };
window.zeichne = function (w) {
  [.2, .5, .8].forEach(function (x) { frames[w].typstage.sprecher.malen({ n: 7e6, s: 1, f: "#f00", x: x, y: x }); });
};
`;

(async () => {
  const nur = arg("--nur") || "";
  const w = await weiche({ name: "loesung", deck: DECK, helfer: HELFER, ablage: true, browser: arg("--browser") || undefined, nur });
  const { ev, gleich, klage, b } = w;
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-loesung-pdf-"));
  try {
    // Steht im Deck nichts davon, fände auch niemand etwas.
    const quelle = w.dateien["/deck.html"][1];
    for (const [m, wort] of [["ts-note", "NOTIZWORT"], ["ts-solution", "PRUEFWORT"]]) {
      if (!new RegExp(`<template class="${m}"[\\s\\S]*?${wort}`).test(quelle)) {
        throw new Error(`das Deck trägt kein <template class="${m}"> mit dem Prüfwort, die Probe misst nichts`);
      }
    }
    if (!/7b1fa2/i.test(quelle) || !/1fa27b/i.test(quelle)) throw new Error("das Deck trägt die Prüffarben nicht");

    // Ob eine Sache in einem PDF zu sehen ist: als Wort oder in ihrer Farbe.
    const steht = (f, sache) => {
      if (sache.wort.test(execFileSync("pdftotext", ["-layout", f, "-"], { encoding: "utf8" }))) return true;
      execFileSync("pdftoppm", ["-r", "36", f, path.join(tmp, "s")]);
      let n = 0;
      for (const x of fs.readdirSync(tmp).filter((x) => /^s-.*\.ppm$/.test(x))) {
        const d = fs.readFileSync(path.join(tmp, x)), k = /^P6\s+(\d+)\s+(\d+)\s+255\s/.exec(d.subarray(0, 40).toString("latin1"));
        for (let i = k[0].length; i < d.length; i += 3) {
          if (sache.farbe.every((s, j) => Math.abs(d[i + j] - s) < 16)) n++;
        }
        fs.unlinkSync(path.join(tmp, x));
      }
      return n > 4;
    };

    const sauber = async (wann) => {
      await gleich(wann + ": die Bühne kennt Notiz oder Lösung", `verrat(seite("S"))`, false, 0);
      await gleich(wann + ": die Folien, Standbilder und die Übersicht am Pult", `["A", "B"].filter(p => frames[p]).some(p =>
        [...frames[p].document.querySelectorAll("#ts-stage,#ts-overview,#ts-fly,.ts-mini")].some(e =>
          verrat(e.outerHTML.replace(/ data-note="[^"]*"/g, ""))))`, false, 0);
      await gleich(wann + ": Speicher und Dateien", `verrat(ablagen())`, false, 0);
      await gleich(wann + ": der Stand der Klasse", `["S", "A"].some(f => verrat(JSON.stringify([frames[f].typstage.pruef.klasse(), frames[f].typstage.klasse.stand()])))`, false, 0);
      // Weder Inhalt noch, dass etwas offen ist.
      await gleich(wann + ": Nachrichten mit dem Prüfwort", `(MIT || []).filter(m => verrat(JSON.stringify(m))).map(m => m[1].kanal).join()`, "", 0);
      await gleich(wann + ": Nachrichten, die von einer Lösung sprechen", `(MIT || []).filter(m => /l(oe|ö)sung|solution|zugedeckt/i.test(JSON.stringify(m))).map(m => m[1].kanal).join()`, "", 0);
      await gleich(wann + ": Speicher, der von einer Lösung spricht", `/l(oe|ö)sung|solution|zugedeckt/i.test(ablagen())`, false, 0);
    };

    await w.faelle("kanal, Ablage, Übersicht, Vorschau", 2, async () => {
      // Die Rahmen der Weiche sind klein, und dort steht die Notiz immer unten.
      await ev(`frames.A.frameElement.style.cssText += ";width:1180px;height:820px"`); await schlaf(300);
      await ev(`geh("A", 2, 1)`);
      await gleich("die Bühne folgt", `ort("S")`, "2.1");
      await gleich("die Karte am Pult", `oeffnen("A")`, true, 1500);
      await gleich("und beide Lösungen mit Bild", `karte("A").querySelectorAll(".ts-sp-papier svg").length`, 2, 0);
      await gleich("die Notiz mit Tabelle und Bild", `!!frames.A.document.querySelector(".ts-sp-material table") && /1fa27b/i.test(frames.A.document.querySelector(".ts-sp-material").innerHTML)`, true, 0);
      await ev(`zeichne("A")`);
      await w.tasten("A", ["ArrowRight", "ArrowLeft", "o", "o", "b", "b", "e", "e", "+", "2", "0"]);
      await w.tasten("S", ["o"]);
      await gleich("die Übersicht der Bühne", `frames.S.document.querySelectorAll("#ts-overview .ts-mini").length`, 3, 1000);
      await gleich("sie ist noch offen", `offen("A")`, true, 0);
      await sauber("offen");
      await w.tasten("S", ["o"]);
      // Jeder Griff, der sie zeigt oder versteckt, und beide Anordnungen.
      for (const o of ["below", "side"]) {
        await ev(`frames.A.typstage.pult.notizOrt("${o}")`); await schlaf(200);
        await gleich(o + ": offen", `offen("A")`, true, 0);
        await sauber(o);
      }
      const D = `frames.A.document.querySelector`;
      await ev(`${D}("[data-k=loesung]").click()`); await gleich("Knopf: zu", `fort("A")`, true, 0);
      await schlaf(450);
      await ev(`${D}("[data-k=loesung]").click()`); await gleich("Knopf: auf", `offen("A")`, true, 0);
      await ev(`frames.A.typstage.pult.modul("solution", false)`);
      await gleich("ohne das Modul fehlt der Knopf, die Karte bleibt", `[${D}("[data-k=loesung]").getClientRects().length > 0, offen("A")].join()`, "false,true", 0);
      await ev(`frames.A.typstage.pult.modul("solution", true)`);
      await ev(`${D}(".ts-sp-material").click()`); await schlaf(150); await sauber("Material groß");
      await ev(`${D}(".ts-sp-material").click(); ${D}("[data-k=auge]").click()`); await schlaf(150);
      await gleich("das Auge deckt sie zu", `fort("A")`, true, 0);
      await sauber("Auge");
      await ev(`${D}(".ts-sp-decke button").click()`); await schlaf(100);
      await gleich("und bringt sie nicht zurück", `fort("A")`, true, 0);
      await gleich("wieder offen", `oeffnen("A")`, true, 0);
      // Eine Klasse, damit auch wirklich eine Datei entsteht.
      await ev(`frames.S.typstage.klasse.neu("7a", { mit: true })`);
      await ev(`zeichne("A")`); await schlaf(300);
      await ev(`frames.S.typstage.klasse.sichernJetzt()`);
      await gleich("eine Datei der Klasse", `Object.keys(ABLAGE.dok).length > 0`, true, 2000);
      await sauber("nach dem Sichern");
      if (!(await ev(`MIT.length`) > 20)) klage("durch die Weiche ging fast nichts, die Probe misst nichts");
    }, `window.MIT = []`);

    await w.faelle("wann sie sich zudeckt", 2, async () => {
      await ev(`geh("A", 2, 1)`);
      await gleich("offen", `oeffnen("A")`, true, 1500);
      await ev(`taste("A", "S", { shiftKey: true, repeat: true })`);
      await gleich("eine gehaltene Taste schaltet nicht", `offen("A")`, true, 0);
      await w.tasten("A", ["ArrowRight"]);
      await gleich("auf derselben Folie bleibt sie offen", `ort("A") + offen("A")`, "2.2true", 1000);
      await w.tasten("A", ["Escape"]);
      await gleich("Escape deckt zu und öffnet keine Übersicht", `fort("A") && !frames.A.document.querySelector("#ts-overview").dataset.on`, true, 0);
      await gleich("wieder offen", `oeffnen("A")`, true, 0);
      await w.tasten("A", ["ArrowRight"]);
      await gleich("eine neue Folie deckt zu", `ort("A") + fort("A")`, "3.1true", 1500);
      await gleich("dort offen", `oeffnen("A")`, true, 0);
      // Von der Bühne aus geblättert zählt genauso.
      await w.tasten("S", ["PageUp"]);
      await gleich("die Bühne blättert zurück", `ort("A") + fort("A")`, "2.2true", 2000);
      await gleich("noch einmal offen", `oeffnen("A")`, true, 0);
      await ev(`Object.defineProperty(frames.A.document, "hidden", { configurable: true, get: () => true }); frames.A.document.dispatchEvent(new frames.A.Event("visibilitychange"))`);
      await gleich("die App im Hintergrund deckt zu", `fort("A")`, true, 0);
      await ev(`delete frames.A.document.hidden`);
      await gleich("wieder offen", `oeffnen("A")`, true, 0);
      await ev(`frames.A.document.hasFocus = () => false; frames.A.dispatchEvent(new frames.A.Event("blur"))`);
      await gleich("ein anderes Fenster deckt zu", `fort("A")`, true, 500);
      await gleich("das zweite Pult war nie offen", `fort("B")`, true, 0);
      await sauber("danach");
    }, `window.MIT = []`);

    await w.faelle("neu geladen, während sie offen ist", 2, async () => {
      await ev(`geh("A", 2, 1)`);
      await gleich("offen", `oeffnen("A")`, true, 1500);
      await w.neu("S");
      await gleich("die Folie bleibt", `ort("S")`, "2.1");
      await sauber("Bühne neu");
      await w.neu("A");
      await gleich("nach dem Neuladen ist sie zu", `fort("A")`, true, 0);
      await sauber("Pult neu");
    }, `window.MIT = []`);

    // Was Typst selbst ausgibt: Notiz und Lösung stehen genau da, wo sie hindürfen.
    if ("ausgaben".includes(nur)) {
      w.fall = "ausgaben: PDF, Handzettel und Fassung zum Weitergeben";
      const bisher = w.klagen.length;
      const pkg = path.join(tmp, "pkg"), quelltext = path.join(tmp, "deck.typ");
      fs.mkdirSync(path.join(pkg, "preview", "typstage"), { recursive: true });
      fs.symlinkSync(WURZEL, path.join(pkg, "preview", "typstage", "0.7.0"));
      fs.writeFileSync(quelltext, DECK);
      for (const [art, wer, notiz, loesung] of [["seiten=slide", "", false, false], ["seiten=step", "", false, false],
        ["seiten=slide", "teacher", false, false], ["handzettel=1", "", true, false], ["handzettel=1", "students", false, false],
        ["handzettel=1", "teacher", true, true]]) {
        const f = path.join(tmp, "aus.pdf");
        execFileSync("typst", ["compile", "--package-path", pkg, "--root", tmp, "--input", art,
          ...(wer ? ["--input", "typstage-audience=" + wer] : []), quelltext, f], { stdio: ["ignore", "ignore", "pipe"] });
        for (const [sache, soll] of [[NOTIZ, notiz], [LOESUNG, loesung]]) {
          if (steht(f, sache) !== soll) klage(`${sache.was} ${soll ? "fehlt" : "steht"} in ${art}${wer ? ", " + wer : ""}`);
        }
      }
      const f = path.join(tmp, "aus.html");
      execFileSync("typst", ["compile", "--format", "html", "--features", "html", "--package-path", pkg, "--root", tmp,
        "--input", "typstage-audience=students", quelltext, f], { stdio: ["ignore", "ignore", "pipe"] });
      const html = fs.readFileSync(f, "utf8").replace(/<script[\s\S]*?<\/script>|<style[\s\S]*?<\/style>/g, "");
      // Die Gründe der Tafel sind Raster und tragen nichts aus dem Deck.
      if (/PRUEFWORT|NOTIZWORT|7b1fa2|1fa27b|<template(?! class="ts-tafel-grund")|data-note/i.test(html)) klage("die Fassung für Lernende trägt Notiz oder Lösung im Quelltext");
      console.log((w.klagen.length === bisher ? "  gut  " : "  ROT  ") + w.fall);
    }

    // ⌘P aus jedem Fenster, am Pult mit offener Lösung.
    for (const [wo, h] of [["Bühne", ""], ["Pult", "#speaker"], ["Druckansicht", "#druck"]]) {
      if (!("papier: " + wo).includes(nur)) continue;
      w.fall = "papier: " + wo;
      const bisher = w.klagen.length;
      const url = await ev("location.origin").catch(() => null);
      if (!url || url === "null") { klage("keine Seite offen, `--nur papier` geht nur mit einem Fall davor"); continue; }
      await b.navigiere("about:blank");
      await b.navigiere(url + "/deck.html?" + wo.length + h);
      for (let i = 0; i < 100 && !await ev(`!!(window.typstage && document.readyState === "complete")`).catch(() => false); i++) await schlaf(100);
      await schlaf(400);
      if (h === "#speaker") {
        await ev(`typstage.goto(1, true); document.body.dispatchEvent(new KeyboardEvent("keydown", { key: "S", shiftKey: true, bubbles: true }))`);
        await schlaf(300);
        // Auf dem Schirm steht sie, sonst misst der Druck nichts.
        const bild = path.join(tmp, "schirm.txt");
        fs.writeFileSync(bild, await ev(`(k => k.getClientRects().length ? k.textContent : "")(document.querySelector(".ts-sp-loesung"))`));
        if (!LOESUNG.wort.test(fs.readFileSync(bild, "utf8"))) klage("am Pult ist die Karte nicht offen, der Druck misst nichts");
      }
      const f = path.join(tmp, "d.pdf");
      fs.writeFileSync(f, Buffer.from((await b.ruf("Page.printToPDF", { preferCSSPageSize: true, printBackground: true })).result.data, "base64"));
      if (steht(f, LOESUNG)) klage("die Lösung steht im PDF");
      if (steht(f, NOTIZ)) klage("die Notiz steht im PDF");
      console.log((w.klagen.length === bisher ? "  gut  " : "  ROT  ") + w.fall);
    }
  } catch (e) {
    klage("abgebrochen: " + e.stack.split("\n").slice(0, 3).join(" "));
  } finally {
    await w.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  urteil("Lösung", w.klagen, "weder Bühne noch Kanal, Ablage oder Papier kennt sie");
})();
