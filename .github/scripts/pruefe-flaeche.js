// pruefe-flaeche.js — Schreibfläche, Lücke und Tafel im Browser.
//
//   node .github/scripts/pruefe-flaeche.js [--browser /pfad] [--nur "4 "]
//
// Bühne und bis zu zwei Pulte über die Weiche der App (`decklauf/weiche.js`).
// Stift, Finger und Maus sind nachgestellte Zeigerereignisse samt dem Klick, den
// der Browser danach schickt. Das Papier dazu prüft `pruefe-flaeche.py`.
//
//    1 Ein Strich in einer Fläche liegt auf Bühne und Pult gleich, auch vor der Kamera
//    2 Gleicher Name, gleicher Inhalt auf zwei Folien
//    3 Neben der Lücke geschrieben gehört der Folie, dort getippt öffnet
//    4 Stift, Maus, Finger und der Finger hinter dem Sieb der App: je ein Wechsel
//    5 Ein Strich über ein geschlossenes Textfeld zeichnet, ein offenes behält alles
//    6 Zwei Finger ein Strich, der Stift verdrängt den Finger
//    7 Der Radierer trifft die Mitte einer langen Strecke, auch in der Fläche
//    8 z, x, z über Folie und Fläche in der Reihenfolge des Zeichnens
//    9 `reveal` zählt als Schritt, von Hand Aufgedecktes übersteht das Blättern
//   10 Vorschau und Übersicht folgen ohne Blättern, ohne Nummern
//   11 Tafel: ⇧B, schreiben, Pfeil schließt nur, leere verschwindet, auch gedruckt
//   12 Eingefroren ändert sich im Saal nichts, auch nach einem Neuladen
//   13 Zwei Klassen sehen nichts voneinander
//   14 Getipptes bleibt Text, höchstens 200 Zeichen, Kurztasten ruhen
//   15 Ein Deck ohne Neues bleibt, wie es war
//   16 Tab, Enter, Leertaste; vorgelesen wird die Lösung erst aufgedeckt
//   17 Zwei Pulte ändern dieselbe Lücke; ein Doppeltipp auf langsamer Leitung
//   18 „0,5“ mit dem Stift: das Komma deckt nichts auf
//   19 Das erste Öffnen der Tafel ist leer, ‹ führt zu den alten
//   21 Entwurf und Klasse füllten dieselbe Lücke: keine Antwort geht verloren
//   22 Ebenso beim Mitnehmen in eine andere Klasse
//   23 Die Rückfrage beim Leeren nennt die Klasse und überlebt keinen Wechsel
//   24 Eingefroren und die Klasse gewechselt: im Saal nichts von der neuen
//   25 Gedruckt steht eine offene Lücke sofort da, ohne Einblendung
//   26 Nach einem abgebrochenen Druck zählt der nächste Tipp
//   27 Eine Lücke im Absatz nach `#pause` liegt richtig, auch mitten im Einblenden gemessen
//   28 Folie und Farben am Pult bleiben liegen: Tafel, Leeren, mitten im Strich
//   29 Ohne Notizen keine Notizspalte, die Lösung ist trotzdem zu erreichen
//   30 Nummern nur in leeren Lücken, der Knopf nennt die, die er öffnet
//   31 Auf einer dunklen Karte schreibt der Stift hell; die Seitenzahl liegt oben
//   32 Eine gleichnamige Folie dazu: gefragt wird auch bei Lücken und Flächen
//   20 Die App hebt ohne Leitung je Eintrag und Angabe nur das Letzte auf
const { weiche, urteil, schlaf, WURZEL } = require("./decklauf/weiche.js");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };

const KOPF = `#import "@preview/typstage:0.6.0": *
#set text(lang: "de")
#show: presentation
`;
const DECK = KOPF + `
== Luecken
Es ist #gap("a", [9]) und dann noch #gap("b", [siebzehn]).

Frei: #gap("t", width: 8em)

#textbox("tf", height: 120pt)

== Flaeche
#ink-area("karte", grid: "squares", height: 200pt)

== Nochmal
#ink-area("karte", grid: "squares", height: 200pt)

== Schritt
Es gilt #gap("r", [3], reveal: auto).

== Kamera
#camera(<rechts>, at: "2")
#side-by-side[links][#pin(<rechts>, ink-area("kam", height: 150pt))]
`;
const OHNE = KOPF + `
== Eins
#anim[a] #anim[b]

== Zwei
#textbox("tf", height: 120pt)
`;

// Ohne Notizen, mit mehr als vier Lücken und einer dunklen Karte.
const PULT = KOPF + `
== Viele
#gap("l1")[eins] #gap("l2")[zwei] #gap("l3")[drei] #gap("l4")[vier] #gap("l5")[fünf]

#pause
Danach steht #gap("sp")[sechs] im Absatz.

== Karte
#block(fill: rgb("#223344"), inset: 12pt)[#set text(fill: white); Hier #gap("dk", width: 8em)]
#ink-area("unten", grid: "squares", height: 1fr)
`;

const HELFER = `
function D(w) { return frames[w || "A"].document; }
function buehne(w) { return D(w).getElementById("ts-stage"); }
function el(name, w, folie) { return D(w).querySelectorAll('.ts-slide [data-fl-name="' + name + '"],.ts-slide [data-tb-name="' + name + '"]')[folie || 0]; }
function mitte(e) { var r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; }
function punkt(fx, fy, w) { var r = buehne(w).getBoundingClientRect(); return [r.left + fx * r.width, r.top + fy * r.height]; }
function zeig(typ, p, art, id, w) {
  w = w || "A";
  var z = D(w).elementFromPoint(p[0], p[1]) || buehne(w), ab = typ === "down", los = typ === "up" || typ === "cancel";
  z.dispatchEvent(new (frames[w].PointerEvent)("pointer" + typ, { pointerId: id || 1, pointerType: art || "mouse",
    button: typ === "move" ? -1 : 0, buttons: los ? 0 : 1, bubbles: true, cancelable: true, clientX: p[0], clientY: p[1] }));
  if (ab) zeig.art = art;
}
function klick(p, w, ziel) {
  (ziel || D(w).elementFromPoint(p[0], p[1])).dispatchEvent(new (frames[w || "A"].MouseEvent)("click",
    { bubbles: true, cancelable: true, clientX: p[0], clientY: p[1] }));
}
// Nach dem Loslassen klickt der Browser auf die Bühne: sie hatte den Zeiger gefangen.
function tipp(p, art, w) { zeig("down", p, art, 1, w); zeig("up", p, art, 1, w); klick(p, w, buehne(w)); }
function zug(p, q, art, w, n) {
  n = n || 8;
  zeig("down", p, art, 1, w);
  for (var i = 1; i <= n; i++) zeig("move", [p[0] + (q[0] - p[0]) * i / n, p[1] + (q[1] - p[1]) * i / n], art, 1, w);
  zeig("up", q, art, 1, w); klick(q, w, buehne(w));
}
function plus(p, x, y) { return [p[0] + x, p[1] + y]; }
function auf(name, w) { return el(name, w).hasAttribute("data-auf"); }
function doku(w) { return frames[w || "A"].typstage.pruef.klasse().dok; }
function wo(w) { return doku(w).striche.map(function (s) { return s.an.replace(/^folie:.*/, "folie").replace(/^tafel:.*/, "tafel"); }).join(","); }
function linien(name, w, folie) { return el(name, w, folie).querySelectorAll(".ts-fltinte polyline").length; }
function gemalt(w) { return D(w).querySelectorAll("#ts-ink polyline").length; }
function stift() { frames.A.typstage.sprecher.farbe(0); if (D().documentElement.dataset.tsModus !== "stift") taste("A", "m"); }
function text(name, w) { var t = el(name, w).querySelector(".ts-gap-text"); return t ? t.textContent : ""; }
function tafel(w) { return D(w).getElementById("ts-tafel").hasAttribute("data-on"); }
function B2(w) { taste(w || "A", "B", { shiftKey: true }); }
function knopf(t, w) {
  return [].filter.call(D(w).querySelectorAll("#ts-speaker button,#ts-sp-blatt button"), function (b) {
    return b.getClientRects().length && (b.textContent.trim().indexOf(t) === 0 || (b.getAttribute("aria-label") || "").indexOf(t) === 0); })[0];
}
function tippe(name, s, w) {
  var f = el(name, w).querySelector("input"); f.value += s;
  f.dispatchEvent(new (frames[w || "A"].Event)("input", { bubbles: true }));
}
// Gegen die Kante der Fläche, in Hundertsteln ihrer Breite.
function lage(name, w) {
  var e = el(name, w), r = e.getBoundingClientRect(), l = e.querySelector(".ts-fltinte polyline").getBoundingClientRect();
  return [(l.left - r.left) / r.width, (l.right - r.left) / r.width, (l.top - r.top) / r.height];
}
function gleichauf(name) {
  var a = lage(name, "A"), s = lage(name, "S"), pt = +el(name).querySelector(".ts-fl").dataset.w;
  return a.every(function (x, i) { return Math.abs(x - s[i]) * pt < 0.5; }) || JSON.stringify([a, s]);
}
function klassen(l) { localStorage.setItem("typstage:klassen:v1", JSON.stringify(l.map(function (k) { return { id: k, name: k }; }))); }
// Die Liste erreicht den Saal erst mit dem Ereignis des Speichers. Kam die Wahl ihm zuvor,
// lehnte er sie als unbekannt ab, und alles danach stand in der falschen Klasse.
async function setzeKlasse(k) {
  for (var i = 0; k && i < 100 && !["S", "A"].every(function (f) { return frames[f].typstage.klasse.liste().some(function (x) { return x.id === k; }); }); i++)
    await new Promise(function (f) { setTimeout(f, 50); });
  var a = await frames.A.typstage.klasse.waehle(k);
  if (!a || !a.ok) throw new Error("Klasse " + k + " nicht gewählt: " + JSON.stringify(a));
  return a;
}
`;

// Fast alles hier ist Warten: Ohne `--nur` laufen fünf Browser nebeneinander.
const NUR = arg("--nur", ""), TEIL = arg("--teil", "");
if (!NUR && !TEIL) {
  let offen = 5;
  for (let t = 1; t <= 5; t++) {
    require("child_process").spawn(process.execPath, [__filename, "--teil", String(t), ...process.argv.slice(2)], { stdio: "inherit" })
      .on("exit", (code) => {
        if (code) process.exitCode = 1;
        if (!--offen) console.log("Flaeche: " + (process.exitCode ? "Beanstandungen, siehe oben" : "Schreibfläche, Lücke und Tafel halten, was sie zeigen"));
      });
  }
} else (async () => {
  const klagen = [], meins = (name) => TEIL ? parseInt(name, 10) % 5 === TEIL % 5 : name.indexOf(NUR) === 0;
  const w = await weiche({ name: "flaeche", deck: DECK, helfer: HELFER, nur: meins, browser: arg("--browser") });
  const { ev, gleich, bleibt, faelle } = w;
  const ist = (was, js, soll) => gleich(was, js, soll, 0);
  const gemein = async (folie, schritt) => { await ev(`geh("A", ${folie}, ${schritt || 1}); stift()`); await schlaf(300); };
  try {
    await faelle("1 Fläche und Kamera", 1, async () => {
      await gemein(2);
      await ev(`var m = mitte(el("karte")); zug(plus(m, -80, -20), plus(m, 60, 20), "pen")`);
      await gleich("der Strich im Saal", `linien("karte", "S")`, 1);
      await ist("er gehört der Fläche", `wo()`, "flaeche:karte");
      await gleich("gleiche Stelle", `gleichauf("karte")`, true);
      await gemein(5, 2);
      await schlaf(1200);
      await ev(`var m = mitte(el("kam")); zug(plus(m, -60, -20), plus(m, 60, 10), "pen")`);
      await gleich("vor der Kamera im Saal", `linien("kam", "S")`, 1);
      await gleich("gleiche Stelle vor der Kamera", `gleichauf("kam")`, true);
      await ist("sie beginnt unter dem Stift", `Math.abs(el("kam").querySelector(".ts-fltinte polyline").getBoundingClientRect().left - (mitte(el("kam"))[0] - 60)) < 3`, true);
    });

    await faelle("2 gleicher Name", 1, async () => {
      await gemein(2);
      await ev(`var m = mitte(el("karte")); zug(m, plus(m, 60, 20), "pen")`);
      await gleich("Saal", `linien("karte", "S")`, 1);
      await ev(`geh("A", 3, 1)`);
      await gleich("auf der zweiten Folie", `linien("karte", "S", 1) + "/" + linien("karte", "A", 1)`, "1/1");
    });

    await faelle("3 neben der Lücke", 1, async () => {
      await gemein(1);
      await ev(`var r = el("a").getBoundingClientRect(), p = [r.left + r.width / 2, r.top - 14]; zug(p, plus(p, 90, -14), "pen")`);
      await gleich("der Strich gehört der Folie", `wo()`, "folie");
      await schlaf(1600);
      await ev(`taste("A", "x")`);
      await ev(`tipp(p, "pen")`);
      await gleich("dort getippt öffnet", `auf("a") + "/" + auf("a", "S")`, "true/true");
      await ist("und schreibt nichts", `wo()`, "");
    });

    await faelle("4 je ein Wechsel", 1, async () => {
      await gemein(1);
      let soll = false;
      // Der erste Finger, bevor ein Stift da war, dann Stift, Maus, Finger.
      for (const art of ["touch", "pen", "mouse", "pen", "touch"]) {
        soll = !soll;
        await ev(`tipp(mitte(el("a")), "${art}")`);
        await bleibt(art, `auf("a") + "/" + auf("a", "S")`, `${soll}/${soll}`, 500);
      }
      // Das Sieb der App: vom Finger kommt nach dem Stift nur der Klick.
      await ev(`tipp(mitte(el("a")), "pen"); klick(mitte(el("a")))`);
      await bleibt("Stift, dann sofort der Finger", `auf("a")`, true, 400);
      await ev(`klick(mitte(el("a")))`);
      await bleibt("nur ein Klick", `auf("a") + "/" + auf("a", "S")`, "false/false", 400);
      await ev(`zeig("down", mitte(el("a")), "pen"); zeig("cancel", mitte(el("a")), "pen")`);
      await bleibt("abgebrochen", `auf("a")`, false, 400);
      await ist("nichts geschrieben", `wo()`, "");
      await ist("die Folie steht", `ort("S")`, "1.1");
      // Im Saal selbst.
      await ev(`klick(mitte(el("a", "S")), "S")`);
      await gleich("im Saal angetippt", `auf("a") + "/" + auf("a", "S")`, "true/true");
      await ist("ohne zu blättern", `ort("S")`, "1.1");
      await ev(`taste("A", "m")`);
      await ev(`var p = mitte(el("a")); zeig("down", p, "mouse"); zeig("up", p, "mouse"); klick(p)`);
      await gleich("mit dem Zeiger", `auf("a", "S")`, false);
    });

    await faelle("5 Textfeld", 1, async () => {
      await gemein(1);
      await ev(`var m = mitte(el("tf")); zug(plus(m, -90, 0), plus(m, 60, 20), "pen")`);
      await gleich("darüber gezeichnet", `wo() + "/" + !!D().querySelector(".ts-tb-feld")`, "folie/false");
      await ev(`taste("A", "x")`); await schlaf(1600);
      await ev(`tipp(mitte(el("tf")), "pen")`);
      await gleich("getippt öffnet", `!!D().querySelector("textarea.ts-tb-feld")`, true);
      await ev(`var m = mitte(el("tf")); zeig("down", m, "pen"); for (var i = 0; i < 9; i++) zeig("move", plus(m, i * 8, i * 3), "pen"); zeig("up", m, "pen")`);
      await bleibt("offen bleibt es unberührt", `wo() + "/" + !!D().querySelector(".ts-tb-feld")`, "/true", 400);
    });

    await faelle("6 zwei Zeiger", 1, async () => {
      await gemein(2);
      await ev(`var m = mitte(el("karte")); zeig("down", m, "touch", 1); zeig("down", plus(m, 90, 0), "touch", 2);
        for (var i = 1; i < 8; i++) { zeig("move", plus(m, i * 8, 4), "touch", 1); zeig("move", plus(m, 90 + i * 8, 40), "touch", 2); }
        zeig("up", plus(m, 56, 4), "touch", 1); zeig("up", plus(m, 150, 40), "touch", 2)`);
      await gleich("ein Strich", `wo()`, "flaeche:karte");
      await ist("und nur von einem Finger", `el("karte").querySelector(".ts-fltinte polyline").getBoundingClientRect().right < m[0] + 70`, true);
      await ev(`taste("A", "x")`);
      await ev(`zeig("down", m, "touch", 1); for (var i = 1; i < 6; i++) zeig("move", plus(m, i * 8, 4), "touch", 1);
        zeig("down", plus(m, 0, 30), "pen", 9); for (var i = 1; i < 6; i++) zeig("move", plus(m, i * 8, 30), "pen", 9); zeig("up", plus(m, 40, 30), "pen", 9);
        zeig("up", plus(m, 40, 4), "touch", 1)`);
      await gleich("der Stift verdrängt den Finger", `wo()`, "flaeche:karte");
    });

    await faelle("7 Radierer", 1, async () => {
      await gemein(2);
      await ev(`var m = mitte(el("karte")); b = el("karte").getBoundingClientRect().width * .4; zug(plus(m, -b, 0), plus(m, b, 0), "pen", "A", 1)`);
      await gleich("eine Strecke", `linien("karte", "S")`, 1);
      await ev(`knopf("Radierer").click()`);
      await ist("Radierer gewählt", `D().documentElement.dataset.tsModus`, "radier");
      await ev(`zug(plus(m, 10, -40), plus(m, 10, 40), "pen")`);
      await gleich("getroffen", `wo() + "/" + linien("karte", "S")`, "/0");
      await gemein(1);
      await ev(`knopf("Radierer").click()`);
      await ev(`tipp(mitte(el("a")), "pen")`);
      await bleibt("er deckt nichts auf", `auf("a")`, false, 400);
    });

    await faelle("8 zurück und leeren", 1, async () => {
      await gemein(2);
      await ev(`var m = mitte(el("karte")), o = punkt(.3, .04);
        zug(plus(m, -90, -10), plus(m, 0, 10), "pen"); zug(o, plus(o, 90, 5), "pen"); zug(plus(m, 0, 20), plus(m, 90, 30), "pen")`);
      await gleich("drei Striche", `wo()`, "flaeche:karte,folie,flaeche:karte");
      await ev(`taste("A", "z")`);
      await gleich("z nimmt den letzten", `wo()`, "flaeche:karte,folie");
      await ev(`taste("A", "z")`);
      await gleich("dann den der Folie", `wo()`, "flaeche:karte");
      await ev(`zug(o, plus(o, 90, 5), "pen"); zug(plus(m, 0, 20), plus(m, 90, 30), "pen"); taste("A", "x")`);
      await gleich("x leert alles", `wo() + "/" + linien("karte", "S") + gemalt("S")`, "/00");
      await ev(`taste("A", "z")`);
      await gleich("z holt alles in Reihe", `wo()`, "flaeche:karte,folie,flaeche:karte");
      await gleich("auch im Saal", `linien("karte", "S") + "/" + gemalt("S")`, "2/1");
    });

    await faelle("9 reveal", 1, async () => {
      await gemein(4);
      await ist("zählt als Schritt", `frames.A.typstage.steps.filter(function (s) { return s.slide === 3; }).length`, 2);
      await ist("erst verdeckt", `auf("r", "S")`, false);
      await ev(`taste("A", "ArrowRight")`);
      await gleich("dann offen", `"" + auf("r", "S") + ort("S")`, "true4.2");
      await ev(`taste("A", "ArrowLeft")`);
      await gleich("und wieder zu", `auf("r", "S")`, false);
      await ev(`tipp(mitte(el("r")), "mouse")`);
      await gleich("von Hand auf", `auf("r", "S")`, true);
      for (const k of ["ArrowRight", "ArrowRight", "ArrowLeft", "ArrowLeft"]) await w.tasten("A", [k]);
      await bleibt("übersteht das Blättern", `"" + auf("r", "S") + ort("S")`, "true4.1", 400);
    });

    await faelle("10 Vorschau und Übersicht", 1, async () => {
      await gemein(1);
      await ist("Nummern am Pult", `buehne().querySelectorAll(".ts-gap-nr").length`, 2);
      await ev(`geh("A", 4, 1)`); await schlaf(300);
      await ev(`frames.A.typstage.klasse.setze("luecken", "r", { auf: false })`);
      await schlaf(300);
      const v = `D().querySelector(".ts-sp-vorbild [data-fl-name=r]")`;
      await gleich("Vorschau zeigt sie", `!!${v}`, true);
      await ist("zu, wie von Hand gestellt", `${v}.hasAttribute("data-auf")`, false);
      await ev(`frames.A.typstage.klasse.setze("luecken", "r", { auf: true })`);
      await gleich("und folgt", `${v}.hasAttribute("data-auf")`, true);
      await ev(`taste("A", "o")`);
      const o = `D().querySelector("#ts-overview [data-fl-name=r]")`;
      await gleich("in der Übersicht offen", `${o}.hasAttribute("data-auf")`, true);
      await ev(`frames.S.typstage.klasse.setze("luecken", "r", { auf: false })`);
      await gleich("sie folgt auch", `${o}.hasAttribute("data-auf")`, false);
      await ist("ohne Nummern", `D().querySelectorAll("#ts-overview .ts-gap-nr,#ts-speaker .ts-gap-nr").length`, 0);
    });

    await faelle("11 Tafel", 1, async () => {
      await gemein(2);
      await ev(`var deck = frames.A.typstage.steps.length`);
      await ev(`taste("A", "m"); B2()`);
      await gleich("⇧B öffnet beide", `tafel("A") + "/" + tafel("S")`, "true/true");
      await ist("kein Schwarz", `frames.A.typstage.sprecher.schwarz()`, false);
      await ist("mit dem Stift", `D().documentElement.dataset.tsModus`, "stift");
      await ev(`var m = mitte(buehne()); zug(plus(m, -60, 0), plus(m, 60, 30), "pen")`);
      await gleich("geschrieben", `wo() + "/" + gemalt("S") + gemalt("A")`, "tafel/11");
      await ev(`taste("A", "ArrowRight")`);
      await gleich("Weiter schließt nur", `"" + tafel("S") + tafel("A") + ort("S")`, "falsefalse2.1");
      await ist("der alte Modus", `D().documentElement.dataset.tsModus`, "zeiger");
      await ist("die Folie ohne Tafelstrich", `gemalt("S")`, 0);
      await ev(`B2("S")`);
      await gleich("auch von der Bühne", `"" + tafel("S") + tafel("A") + gemalt("S")`, "truetrue1");
      await ev(`knopf("Neu").click()`);
      await gleich("eine zweite", `Object.keys(doku().tafeln).length + "/" + gemalt("S")`, "2/0");
      await ev(`taste("A", "Escape")`);
      await gleich("leer verlassen, ist sie weg", `Object.keys(doku("S").tafeln).filter(function (t) { return !doku("S").tafeln[t].weg; }).length + "/" + tafel("S")`, "1/false");
      await ist("gleich viele Schritte", `frames.A.typstage.steps.length === deck`, true);
      await ev(`taste("A", "b")`);
      await gleich("b bleibt schwarz", `frames.A.typstage.sprecher.schwarz()`, true);
      await ev(`taste("A", "b")`);
      await ev(`B2()`); await gleich("offen", `tafel("S")`, true);
      await ev(`taste("A", "Home")`);
      await gleich("Pos1 schließt und springt", `"" + tafel("S") + ort("S")`, "false1.1");
      // Gedruckt folgt sie auf ihre Folie.
      await ev(`frames.S.dispatchEvent(new (frames.S.Event)("beforeprint"))`);
      await ist("im Druck hinter ihrer Folie", `(function () { var l = [].slice.call(D("S").querySelectorAll("section.ts-slide")); return l.findIndex(function (s) { return s.classList.contains("ts-drucktafel"); }) + "/" + l.length; })()`, "2/6");
      await ev(`frames.S.dispatchEvent(new (frames.S.Event)("afterprint"))`);
      await ist("danach nicht mehr", `D("S").querySelectorAll(".ts-drucktafel").length`, 0);
    });

    await faelle("12 eingefroren", 1, async () => {
      await gemein(2);
      await ev(`var m = mitte(el("karte")); zug(m, plus(m, 50, 5), "pen")`);
      await gleich("ein Strich davor", `linien("karte", "S")`, 1);
      await ev(`taste("A", "e")`); await schlaf(300);
      await ev(`zug(plus(m, 0, 30), plus(m, 50, 35), "pen"); B2()`);
      await gleich("am Pult offen", `tafel("A") + "/" + linien("karte", "A")`, "true/2");
      await ev(`zug(plus(m, 0, 30), plus(m, 50, 35), "pen")`);
      await bleibt("im Saal nicht", `tafel("S") + "/" + linien("karte", "S") + gemalt("S")`, "false/10", 600);
      await ev(`B2(); frames.A.typstage.klasse.setze("luecken", "a", { auf: true })`);
      await schlaf(400);
      await w.neu("S");
      await gleich("auch nach dem Neuladen nicht", `linien("karte", "S") + "/" + auf("a", "S") + frames.S.typstage.sprecher.eingefroren()`, "1/falsetrue");
      await ev(`taste("A", "e")`);
      await gleich("aufgetaut ist alles da", `linien("karte", "S") + "/" + ort("S")`, "2/2.1");
      await ev(`geh("A", 1, 1)`);
      await gleich("auch die Lücke", `auf("a", "S")`, true);
    });

    await faelle("13 Klassenwechsel", 2, async () => {
      await ev(`klassen(["7a", "7b"])`);
      await ev(`setzeKlasse("7a")`); await schlaf(900);
      await gemein(1);
      await ev(`tipp(mitte(el("a")), "mouse"); frames.A.typstage.klasse.setze("luecken", "t", { t: "geheim" }); B2()`);
      await schlaf(200);
      await ev(`var m = mitte(buehne()); zug(m, plus(m, 60, 30), "pen")`);
      await gleich("7a voll", `["S", "A", "B"].map(function (w) { return "" + auf("a", w) + text("t", w) + tafel(w) + gemalt(w); }).join()`, "truegeheimtrue1,truegeheimtrue1,truegeheimtrue1");
      await ev(`setzeKlasse("7b")`);
      await gleich("7b leer, Tafel zu", `["S", "A", "B"].map(function (w) { return "" + auf("a", w) + text("t", w) + tafel(w) + gemalt(w); }).join()`, "falsefalse0,falsefalse0,falsefalse0");
      await ev(`B2()`); await schlaf(300);
      await ist("7b hat nur die eigene Tafel", `Object.keys(doku("S").tafeln).length + "/" + gemalt("S")`, "1/0");
      await ev(`B2(); setzeKlasse("7a")`);
      await gleich("7a wie zuvor", `"" + auf("a", "S") + text("t", "S") + tafel("S") + wo("S")`, "truegeheimfalsetafel");
    });

    await faelle("14 tippen", 1, async () => {
      await gemein(1);
      await ev(`tipp(mitte(el("t")), "touch")`);
      await gleich("ein Feld", `!!el("t").querySelector("input")`, true);
      const boese = '<img src=x onerror="parent.BOESE=1">';
      await ev(`tippe("t", ${JSON.stringify(boese)})`);
      await gleich("als Text im Saal", `text("t", "S").slice(0, 8) + el("t", "S").querySelectorAll("img").length`, "<img src0");
      await ev(`["b", "1", " ", "ArrowRight", "x"].forEach(function (k) { el("t").querySelector("input").dispatchEvent(new (frames.A.KeyboardEvent)("keydown", { key: k, bubbles: true, cancelable: true })); })`);
      await bleibt("Tasten ruhen", `ort("S") + frames.A.typstage.sprecher.schwarz() + typeof BOESE`, "1.1falseundefined", 300);
      await ev(`tippe("t", "y".repeat(300))`);
      await gleich("200 Zeichen", `frames.S.typstage.klasse.eintrag("luecken", "t").t.length`, 200);
      await ist("im Bild gekürzt", `text("t", "S").slice(-1)`, "…");
      await ist("und nicht breiter als die Lücke", `el("t", "S").querySelector(".ts-gap-text text").getBoundingClientRect().width <= el("t", "S").getBoundingClientRect().width + 2`, true);
      await ev(`el("t").querySelector("input").dispatchEvent(new (frames.A.KeyboardEvent)("keydown", { key: "Enter", bubbles: true, cancelable: true }))`);
      await gleich("Enter schließt", `!!el("t").querySelector("input")`, false);
      await ev(`taste("A", "x")`);
      await bleibt("x lässt Getipptes stehen", `frames.S.typstage.klasse.eintrag("luecken", "t").t.length`, 200, 300);
    });

    await faelle("16 Tastatur und Vorlesen", 1, async () => {
      await gemein(1);
      await ist("ein Knopf mit Tab erreichbar", `el("a", "S").tabIndex + el("a", "S").getAttribute("role") + el("a", "S").getAttribute("aria-pressed")`, "0buttonfalse");
      await ist("verdeckt ohne Lösung", `el("b", "S").getAttribute("aria-label")`, "Lücke 2, verdeckt");
      await ist("auch nicht darunter", `el("b", "S").querySelector(".ts-gap-loesung").getAttribute("aria-hidden")`, "true");
      const druck = (k) => ev(`el("b", "S").dispatchEvent(new (frames.S.KeyboardEvent)("keydown", { key: "${k}", bubbles: true, cancelable: true }))`);
      await druck("Enter");
      await gleich("Enter deckt auf", `el("b", "A").getAttribute("aria-label")`, "Lücke 2, aufgedeckt: siebzehn");
      await druck(" ");
      await gleich("Leertaste deckt zu, ohne zu blättern", `"" + auf("b", "S") + ort("S")`, "false1.1");
      await ev(`geh("A", 2, 1)`);
      await gleich("auf der nächsten Folie nicht mehr im Weg", `el("a", "S").hasAttribute("tabindex")`, false);
    });

    await faelle("17 zwei Pulte", 2, async () => {
      await gemein(1);
      await ev(`frames.A.typstage.klasse.setze("luecken", "a", { t: "acht" }); frames.B.typstage.klasse.setze("luecken", "a", { auf: true })`);
      await gleich("beides bleibt", `["S", "A", "B"].map(function (w) { var e = frames[w].typstage.klasse.eintrag("luecken", "a"); return e.t + e.auf; }).join()`, "achttrue,achttrue,achttrue");
      await ev(`ZEIT.A = 25; tipp(mitte(el("b")), "mouse")`);
      await schlaf(40);
      await ev(`B3 = []; var mo = new (frames.A.MutationObserver)(function () { B3.push(auf("b")); }); mo.observe(el("b"), { attributes: true, attributeFilter: ["data-auf"] }); tipp(mitte(el("b")), "mouse")`);
      await bleibt("Doppeltipp endet verdeckt", `["S", "A", "B"].map(function (w) { return auf("b", w); }).join()`, "false,false,false", 500);
      await ist("ohne Flackern", `B3.join()`, "false");
      // Was B eben tippte, kommt bei A an, bevor die Bühne von As Tipp weiß.
      await ev(`ZEIT.A = 60; ["1", "12", "123"].forEach(function (t) { frames.B.typstage.klasse.setze("luecken", "b", { t: t }); });
        tipp(mitte(el("b")), "mouse"); B3 = []`);
      await bleibt("Fremdes deckt nicht wieder zu", `B3.join() + "/" + auf("b", "S") + auf("b", "B")`, "true/truetrue", 500);
      // Gleichzeitig geschlossen und geschrieben: der Strich rettet die Tafel.
      await ev(`ZEIT.A = 0; ZEIT.B = 150; B2("A")`); await schlaf(500);
      await ev(`var m = mitte(buehne("B")); zug(m, plus(m, 50, 20), "pen", "B"); taste("A", "Escape")`);
      await gleich("der späte Strich bleibt", `Object.keys(doku("S").tafeln).filter(function (t) { return !doku("S").tafeln[t].weg; }).length + wo("S")`, "1tafel");
    });

    await faelle("18 mit dem Stift „0,5“", 1, async () => {
      await gemein(1);
      await ev(`var r = el("b").getBoundingClientRect(), y = r.top + r.height / 2;
        zug([r.left + 8, y - 6], [r.left + 12, y + 6], "pen"); zug([r.left + 30, y - 6], [r.left + 34, y + 6], "pen"); tipp([r.left + 22, y + 6], "pen")`);
      await bleibt("die Lösung bleibt verdeckt", `auf("b") + "/" + auf("b", "S")`, "false/false", 400);
      await ist("drei Striche in der Lücke", `wo()`, "flaeche:b,flaeche:b,flaeche:b");
      await schlaf(1300);
      await ev(`tipp([r.left + 30, r.top + 2], "pen")`);
      await bleibt("auch später", `"" + auf("b") + wo().split(",").length`, "false4", 300);
      await ev(`tipp([r.left + 26, y], "touch")`);
      await gleich("der Finger deckt auf", `auf("b", "S") + "/" + linien("b", "S")`, "true/0");
      await ev(`tipp([r.left + 26, y], "pen")`);
      await gleich("der Stift deckt zu, der Strich ist noch da", `auf("b", "S") + "/" + linien("b", "S")`, "false/4");
      await schlaf(1600);
      await ev(`var m = mitte(el("tf")); zug(plus(m, -60, 0), plus(m, -40, 20), "pen"); tipp(plus(m, -50, -10), "pen")`);
      await bleibt("i-Punkt auf beschriebenem Textfeld", `!!D().querySelector(".ts-tb-feld")`, false, 300);
    });

    await faelle("19 die alte Tafel", 1, async () => {
      await gemein(2);
      await ev(`klassen(["7a"])`);
      await ev(`setzeKlasse("7a")`); await schlaf(900);
      await ev(`B2()`); await schlaf(200);
      await ev(`var m = mitte(buehne()); zug(m, plus(m, 60, 30), "pen"); B2()`); await schlaf(300);
      await ev(`B2()`);
      await gleich("dieselbe wieder", `tafel("S") + "/" + gemalt("S")`, "true/1");
      await ev(`B2()`);
      await ev(`setzeKlasse(null)`); await schlaf(900);
      await ev(`setzeKlasse("7a")`); await schlaf(900);
      await ev(`geh("A", 4, 2); B2()`);
      await gleich("nach der Wahl eine leere", `tafel("S") + "/" + gemalt("S")`, "true/0");
      await ev(`knopf("Vorige Tafel").click()`);
      await gleich("‹ zeigt die alte", `gemalt("S")`, 1);
      await ist("und wozu sie gehört", `/^Tafel 1 von 1 zu Folie 2$/.test(D().querySelector("[data-k=tname]").innerText.replace(/\\s+/g, " ").trim())`, true);
      await ev(`D().querySelector("[data-k=tafel]").click()`);
      await gleich("zurück zu Folie und Schritt", `"" + tafel("S") + ort("S")`, "false4.2");
    });

    await faelle("21 Eintrag trifft auf den der Klasse", 1, async () => {
      await ev(`klassen(["7a", "7b"])`); await ev(`setzeKlasse("7a")`); await schlaf(900);
      await ev(`KL = frames.A.typstage.klasse; KL.setze("luecken", "t", { t: "neun" })`); await schlaf(1000);
      await ev(`sessionStorage.clear()`); await w.neu("S");
      await ev(`KL.setze("luecken", "t", { t: "zwoelf" })`); await schlaf(900);
      await ev(`setzeKlasse("7a")`);
      // Zwei Antworten auf dieselbe Lücke: eine steht da, die andere wird angeboten.
      await gleich("beide sind noch da", `[doku("S").luecken.t.t].concat(doku("S").verdraengt.map(function (v) { return v.art + v.t; })).sort().join()`, "lueckezwoelf,neun", 4000);
      await ist("und zu finden", `JSON.stringify(frames.S.typstage.klasse.offen()).indexOf("zwoelf") >= 0`, true);
    });

    await faelle("22 Neues mitnehmen, wo schon etwas steht", 1, async () => {
      await ev(`klassen(["7a", "7b"]); KL = frames.A.typstage.klasse`);
      await ev(`setzeKlasse("7b")`); await schlaf(900);
      await ev(`KL.setze("luecken", "t", { t: "alt" })`); await schlaf(900);
      await ev(`KL.waehle("7a", { mit: false })`); await schlaf(900);
      await ev(`KL.setze("luecken", "t", { t: "heute" })`); await schlaf(900);
      await ev(`KL.waehle("7b", { mit: true })`);
      // In 7b gilt, was dort stand; das Neue bleibt in 7a, statt zu verschwinden.
      await gleich("7b behält das Seine", `doku("S").klasse.id + doku("S").luecken.t.t`, "7balt", 4000);
      await schlaf(600);
      await ev(`KL.waehle("7a", { mit: false })`);
      await gleich("7a hat das Neue noch", `doku("S").klasse.id + (doku("S").luecken.t || {}).t`, "7aheute", 4000);
      // Drüben nur aufgedeckt, nichts geschrieben: dann zieht das Neue um, einmal.
      await ev(`KL.waehle("7b", { mit: false })`); await schlaf(900);
      await ev(`KL.setze("luecken", "a", { auf: true })`); await schlaf(900);
      await ev(`KL.waehle("7a", { mit: false })`); await schlaf(900);
      await ev(`KL.setze("luecken", "a", { t: "mit" })`); await schlaf(900);
      await ev(`KL.waehle("7b", { mit: true })`);
      await gleich("mitgenommen", `doku("S").klasse.id + doku("S").luecken.a.t`, "7bmit", 4000);
      await schlaf(600);
      await ev(`KL.waehle("7a", { mit: false })`);
      await gleich("und hier heraus", `doku("S").klasse.id + ((doku("S").luecken.a || {}).t || "")`, "7a", 4000);
    });

    await faelle("23 „wirklich leeren?“ gilt einer Klasse", 2, async () => {
      await ev(`klassen(["7a", "7b"]); KL = frames.A.typstage.klasse;
        function kn(t) { return [].filter.call(D().querySelectorAll("#ts-sp-blatt button"), function (b) { return b.textContent.trim().indexOf(t) === 0; })[0]; }`);
      await ev(`setzeKlasse("7b")`); await schlaf(900);
      await ev(`KL.setze("luecken", "t", { t: "wichtig" })`); await schlaf(900);
      await ev(`KL.waehle("7a", { mit: false })`); await schlaf(900);
      await ev(`KL.setze("luecken", "t", { t: "x" })`); await schlaf(600);
      await ev(`taste("A", "K", { shiftKey: true })`); await schlaf(300);
      await ev(`kn("7a leeren").click()`);
      await gleich("fragt mit Namen", `D().querySelector(".ts-sp-nachfrage").getClientRects().length && D().querySelector(".ts-sp-nachfrage").textContent.indexOf("7a wirklich leeren?") === 0`, true);
      await ev(`frames.B.typstage.klasse.waehle("7b")`); await schlaf(1200);
      await gleich("nach dem Wechsel fragt niemand mehr", `D().querySelector(".ts-sp-nachfrage").getClientRects().length > 0`, false);
      await ist("7b ist voll", `doku("S").luecken.t.t`, "wichtig");
    });

    await faelle("24 eingefroren, dann eine andere Klasse", 1, async () => {
      await ev(`klassen(["7a", "7b"]); KL = frames.A.typstage.klasse`);
      await ev(`setzeKlasse("7b")`); await schlaf(900);
      await gemein(1);
      await ev(`KL.setze("luecken", "t", { t: "von7b" }); zug(punkt(.5, .9), punkt(.6, .9), "pen")`); await schlaf(900);
      await ev(`KL.waehle("7a", { mit: false })`); await schlaf(900);
      await ev(`KL.setze("luecken", "t", { t: "von7a" })`); await schlaf(500);
      await ev(`taste("A", "e")`); await schlaf(400);
      await ev(`KL.waehle("7b", { mit: false })`);
      await bleibt("im Saal nichts von 7b", `(text("t", "S") === "von7b") + "/" + gemalt("S") + frames.S.typstage.sprecher.eingefroren()`, "false/0true", 1200);
      await ist("am Pult schon", `text("t") + gemalt("A")`, "von7b1");
      await ev(`taste("A", "e")`);
      await gleich("aufgetaut", `text("t", "S") + gemalt("S")`, "von7b1");
    });

    await faelle("25 gedruckt wird ohne Einblendung", 1, async () => {
      await gemein(1);
      await ev(`tipp(mitte(el("a")), "mouse")`);
      await gleich("offen", `auf("a", "S")`, true);
      const dauer = `frames.S.getComputedStyle(el("a", "S").querySelector(".ts-gap-loesung")).transitionDuration`;
      await ist("im Saal blendet sie ein", dauer, "0.18s");
      await ev(`frames.S.dispatchEvent(new frames.S.Event("beforeprint"))`);
      await ist("im Druck steht sie sofort", dauer, "0s");
      await ev(`frames.S.dispatchEvent(new frames.S.Event("afterprint"))`);
      await ist("danach wieder", dauer, "0.18s");
    });

    await faelle("26 ein abgebrochener Druck", 1, async () => {
      await gemein(1);
      await ev(`zeig("down", punkt(.8, .9), "touch"); zeig("cancel", punkt(.8, .9), "touch")`);
      await ev(`klick(mitte(el("a")), "A", buehne())`);
      await gleich("der Tipp danach zählt", `auf("a", "S")`, true);
    });
  } finally { await w.ende(); klagen.push(...w.klagen); }

  if (["27 ", "28 ", "29 ", "30 ", "31 "].some(meins)) {
    const p = await weiche({ name: "flaeche-pult", deck: PULT, helfer: HELFER, nur: meins, browser: arg("--browser") });
    const { ev, gleich, faelle } = p, ist = (was, js, soll) => gleich(was, js, soll, 0);
    const gross = (b, h) => ev(`(function () { var s = document.querySelector("[name=A]").style; s.position = "fixed"; s.left = s.top = 0; s.width = "${b}px"; s.height = "${h}px"; })()`);
    const buehneMass = `(function () { var r = buehne().getBoundingClientRect(); return Math.round(r.width) + "x" + Math.round(r.height); })()`;
    const farbe = `(function () { var r = D().querySelector(".ts-sp-tupf").getBoundingClientRect(); return Math.round(r.left) + "," + Math.round(r.top); })()`;
    try {
      await faelle("27 Lage mitten in der Einblendung", 1, async () => {
        const oben = (f) => `el("sp", "${f}").style.top`;
        await gross(1180, 728); await schlaf(300);
        await ev(`taste("A", "ArrowRight")`); await schlaf(60);
        await ev(`["A", "S"].forEach(function (f) { frames[f].dispatchEvent(new frames[f].Event("resize")); })`);
        await schlaf(1500);
        const da = [await ev(oben("A")), await ev(oben("S"))];
        await ev(`["A", "S"].forEach(function (f) { frames[f].dispatchEvent(new frames[f].Event("resize")); })`); await schlaf(200);
        await ist("in Ruhe gemessen am selben Ort, Pult", oben("A"), da[0]);
        await ist("und Saal", oben("S"), da[1]);
      });

      await faelle("28 die Folie am Pult springt nicht", 1, async () => {
        for (const [b, h] of [[1180, 728], [1440, 900], [1180, 820]]) {
          await gross(b, h); await schlaf(300);
          await ev(`stift(); geh("A", 1, 1)`); await schlaf(300);
          const folie = await ev(buehneMass), wo = await ev(farbe);
          await ev(`geh("A", 2, 1)`); await schlaf(300);
          await ist(`andere Folie ${b}`, buehneMass, folie);
          await ev(`B2()`); await schlaf(300);
          await ist(`Tafel ${b}`, `${buehneMass} + " " + ${farbe}`, folie + " " + wo);
          await ev(`var m = mitte(buehne()); zug(m, plus(m, 60, 30), "pen"); taste("A", "x")`); await schlaf(200);
          await ist(`geleert ${b}`, `${buehneMass} + !knopf("Rückgängig").disabled + !!knopf("Tafel") + !!knopf("Papier")`, folie + "truetruetrue");
          await ev(`knopf("Rückgängig").click()`);
          await gleich(`zurückgeholt ${b}`, `gemalt("S") + "" + !D().querySelector("[data-k=neu]").disabled`, "1true");
          // Mitten im Strich ändert sich das Fenster: erst danach wird gerückt.
          await ev(`zeig("down", m, "pen"); zeig("move", plus(m, 20, 20), "pen")`);
          await gross(b - 200, h); await schlaf(300);
          await ist(`beim Zeichnen ruhig ${b}`, buehneMass, folie);
          await ev(`zeig("up", plus(m, 20, 20), "pen")`); await schlaf(300);
          await ist(`danach nachgeholt ${b}`, `${buehneMass} !== "${folie}"`, true);
          await ev(`taste("A", "x"); B2()`); await schlaf(200);
        }
      });

      await faelle("29 Lösung ohne Notizspalte", 1, async () => {
        await gross(1180, 820); await schlaf(300);
        await ist("keine leere Notiz", `!!D().querySelector(".ts-sp-notiz").getClientRects().length`, false);
        await ev(`knopf("Lösung").click()`); await schlaf(450);
        await ist("die Lösung steht da", `D().querySelector(".ts-sp-loesung").textContent.indexOf("eins") >= 0 && D().querySelector("[data-k=loesung]").getAttribute("aria-pressed") === "true"`, true);
        await ev(`knopf("Lösung").click()`); await schlaf(200);
        await ist("und ist wieder zu", `!!D().querySelector(".ts-sp-loesung").getClientRects().length + "" + !!knopf("Lösung")`, "falsetrue");
        await gross(600, 430); await schlaf(300);
        await ist("auch in einem kleinen Fenster", `!!knopf("Lösung")`, true);
      });

      await faelle("30 Nummern der Lücken", 1, async () => {
        await gross(1440, 900); await schlaf(300);
        const nr = (n) => `(function () { var x = el("${n}").querySelector(".ts-gap-nr"); return x.getClientRects().length ? x.textContent + (parseFloat(frames.A.getComputedStyle(x).fontSize) >= 14) : "weg"; })()`;
        await ist("leer mit Nummer", nr("l1"), "1true");
        await ev(`tipp(mitte(el("l3")), "touch")`);
        await gleich("offen ohne", nr("l3"), "weg");
        await ist("der Knopf nennt, welche aufgeht", `!!knopf("Lücke 1")`, true);
        await ev(`knopf("Lücke 1").click()`);
        await gleich("und die geht auf", `auf("l1", "S") + "" + !!knopf("Lücke 2")`, "truetrue");
        await ist("wie viele offen sind", `D().querySelector("[data-k=luecke] b").textContent === "2/6"`, true);
        await ev(`stift(); var m = mitte(el("l2")); zug(plus(m, -5, 0), plus(m, 5, 4), "pen")`);
        await gleich("beschrieben ohne", nr("l2"), "weg");
      });

      await faelle("31 dunkle Karte, Seitenzahl", 1, async () => {
        await gross(1180, 820); await schlaf(200);
        await ev(`geh("A", 2, 1); stift()`); await schlaf(300);
        await ev(`var m = mitte(el("dk")); zug(plus(m, -5, 0), plus(m, 5, 4), "pen"); m = punkt(.5, .9); zug(m, plus(m, 40, 5), "pen")`); await schlaf(300);
        await ist("weiß auf der Karte, schwarz daneben", `doku("S").striche.map(function (s) { return s.an.split(":")[0] + s.f; }).join()`, "flaeche#ffffff,flaeche#1c1d20");
        await ev(`taste("A", "o")`); await schlaf(500);
        await ist("im Standbild liegt die Seitenzahl oben", `(function () { var m = D().querySelectorAll("#ts-overview .ts-mini")[1], o = m.querySelector(".ts-ov"), z = m.querySelector(".ts-minizier");
          return !!z && !!(o.compareDocumentPosition(z) & 4) && !!z.querySelector("svg path, svg use"); })()`, true);
      });
    } finally { await p.ende(); klagen.push(...p.klagen); }
  }

  if (meins("32 ")) {
    // Eine gleichnamige Folie kommt davor: Was in ihren Lücken und Flächen stand,
    // gehört nicht still zur neuen.
    const alt = `\n== Aufgabe\nHier #gap(width: 8em)[9] #ink-area(height: 100pt)\n`;
    const n = await weiche({ name: "flaeche-neu", deck: KOPF + "\n== Aufgabe\nneu #gap(width: 8em)[9] #ink-area(height: 90pt)\n" + alt + alt, helfer: HELFER, browser: arg("--browser") });
    const neues = n.dateien["/deck.html"][1]; await n.ende();
    const g = await weiche({ name: "flaeche-gleich", deck: KOPF + alt + alt, helfer: HELFER, nur: meins, browser: arg("--browser") });
    try {
      await g.faelle("32 gleichnamige Folie dazu", 1, async () => {
        await g.ev(`klassen(["7a"])`); await g.ev(`setzeKlasse("7a")`); await schlaf(900);
        await g.ev(`frames.A.typstage.klasse.setze("luecken", "f:Aufgabe/l1", { t: "alpha" })`); await schlaf(1200);
        g.dateien["/deck.html"][1] = neues;
        await g.laden("A"); await g.neu("S"); await g.bereit("A");
        await g.gleich("es wird gefragt", `frames.S.typstage.klasse.offen().map(function (o) { return o.id; }).join()`, "anzahl:f:Aufgabe", 4000);
      });
    } finally { await g.ende(); klagen.push(...g.klagen); }
  }

  if (meins("20 ")) {
    // Der Puffer steht als Zeichenkette in der App: hier läuft genau dieser Text.
    const s = require("fs").readFileSync(require("path").join(WURZEL, "app/Sources/Remote.swift"), "utf8");
    const teil = /    var wartet = \[\][\s\S]*?\n    function angekommen/.exec(s)[0].replace("function angekommen", "");
    const puffer = new Function(teil + "return { warte: warte, stand: function () { return [wartet, wartetGross]; } };")();
    const e = (id, w) => puffer.warte(JSON.stringify({ kanal: "eintrag", k: "7a", b: "luecken", id, w }));
    e("a", { t: "1" }); e("a", { auf: true }); e("b", { t: "x" }); e("a", { t: "12" });
    puffer.warte(JSON.stringify({ kanal: "textbox", k: "7a", name: "luecken/a/t", t: "Feld" }));
    e("a", { t: "123" });
    const [liste, gross] = puffer.stand(), da = liste.map((x) => { const d = JSON.parse(x.s); return d.w ? d.id + JSON.stringify(d.w) : d.t; }).join(" ");
    if (da !== 'a{"auf":true} b{"t":"x"} Feld a{"t":"123"}') klagen.push("20 Puffer der App: " + da);
    if (gross !== liste.reduce((n, x) => n + x.s.length, 0)) klagen.push("20 Puffer der App: verzählt");
    console.log("  " + (klagen.some((k) => k.startsWith("20")) ? "ROT" : "gut") + "  20 Puffer der App");
  }
  if (!meins("15 ")) { urteil("Flaeche", klagen, "gut"); return; }
  const o = await weiche({ name: "flaeche-ohne", deck: OHNE, helfer: HELFER, nur: meins, browser: arg("--browser") });
  try {
    await o.faelle("15 ohne Neues", 1, async () => {
      await o.gleich("keine Fläche", `D().querySelectorAll(".ts-fl,.ts-gap,.ts-surface").length`, 0, 0);
      await o.gleich("gleiche Schritte", `frames.A.typstage.steps.length`, 4, 0);
      await o.gleich("nichts im Objektplatz", `[].filter.call(D().querySelectorAll(".ts-sp-objektteil"), function (x) { return x.getClientRects().length; }).length`, 0, 0);
      await o.gleich("die Tafel gibt es", `!!knopf("Tafel")`, true, 0);
    });
    await o.faelle("15 eingefroren und neu geladen, nur ein Textfeld", 1, async () => {
      await o.ev(`taste("A", "e")`); await schlaf(400);
      await o.neu("S");
      await o.ev(`B2()`); await schlaf(300);
      await o.ev(`stift(); var m = mitte(buehne()); zug(m, plus(m, 60, 30), "pen")`);
      await o.bleibt("im Saal keine Tafel", `tafel("A") + "/" + tafel("S") + gemalt("S") + frames.S.typstage.sprecher.eingefroren()`, "true/false0true", 700);
      await o.ev(`taste("A", "e")`);
      await o.gleich("aufgetaut", `tafel("S") + "" + gemalt("S")`, "true1");
    });
  } finally { await o.ende(); klagen.push(...o.klagen); }
  urteil("Flaeche", klagen, "gut");
})();
