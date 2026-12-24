// pruefe-sammlung.js — Werte der Klasse: sammeln, verdecken, zeigen, im Browser.
//
//   node .github/scripts/pruefe-sammlung.js [--browser /pfad] [--nur "4 "]
//
// Bühne und bis zu zwei Pulte über die Weiche der App (`decklauf/weiche.js`).
// Dass Papier und Browser gleich rechnen, prüft `pruefe-rechnung.js`, die Seiten
// `pruefe-daten-papier.py`, das Nachreichen und die CSV-Datei `app/pruefe.sh`.
//
//    1 Leer steht nirgends etwas; verdeckt steht keine Zahl im Saal, auch nicht
//      in aria-label, vorgelesener Tabelle, Übersicht und Vorschau
//    2 Zeigen und Verbergen, auch für ein Standbild, das schon dastand
//    3 Ziffern im Blatt starten keine Uhr; OK führt weiter; die Summe sagt, was fehlt
//    4 Zu groß, Buchstaben, Fremdes: abgelehnt am Pult und in der Leitung
//    5 Zehn schnelle +1 sind zehn, von zwei Pulten fünf und fünf; doppelt zählt nicht
//    6 Zwei Pulte, dieselbe Gruppe, verschiedene Felder, 2 und 25 ms
//    7 Ausblenden und wieder einblenden: Bezug und Zeile genau wie vorher
//    8 7a, 7b, 7a, dazwischen neu geladen: keine sieht etwas der anderen
//    9 Offene Klassenfrage: der erste Griff fragt, danach geht es dort weiter
//   10 Eingefroren ändert sich nichts, auch nach dem Neuladen; danach alles
//   11 Tippen öffnet die Zelle, der Stift schreibt, der Saal blättert
//   12 Leeren zweimal, Zurückholen auch später, nicht nach einem Klassenwechsel
//   13 CSV: Bytes, auch mit `=1+1` und Ausgeblendetem; über die Brücke und im Browser
//   14 Maße: jede Taste 44, nichts über der Folie, alle Gruppen auf einmal zu sehen
//   15 Gruppen heute und „zeige Gruppen 1–n“: was wegfällt, steht nicht im Saal
//   16 Die Lösung gibt es nur am Pult
//   17 Entwurf und Klasse: Werte ziehen um, wo Platz ist, sonst bleiben sie lesbar
//   18 Eine Sammlung, die das Deck nicht mehr hat, steht unter „Nicht zugeordnet“
//   19 Gedruckt: Gezeigtes ja, Verdecktes nie
//   22 Felder und Gruppen, die im Deck inzwischen anders heißen: zu sehen, in der
//      CSV, und +1 zählt daneben weiter, auch wo null nicht erlaubt ist
//   23 Das Zahlenfeld bleibt unter dem Finger, was die Leiste auch gerade sagt
//   24 Ziffern gehören dem offenen Blatt, auch nach einem Griff in die Leiste
//   25 Eine Zeile, die heute nicht dabei ist, öffnet keine andere Gruppe
//   26 Auf einer Folie mit Lücke steht „Ergebnis zeigen“ da, solange das Blatt offen ist
//   27 Was nicht gilt, geht nicht still verloren: beim Schließen und beim Blättern
//   28 Eine verlorene Bitte kommt noch einmal, sonst sagt es das Pult
//   29 Haelt die App sie fest (iPad ohne Leitung), gilt sie nicht als verloren
//   30 Zwei Sammlungen, zehn Felder, zwölf Gruppen: wechseln, rollen, Nummer und
//      Zustand bleiben stehen
//   31 Was das Blatt sagt: leer, was fehlt, alle da, gezeigt (ohne die App: pruefe-schueler 1)
//   32 Eine Gruppe mit sechs zweistelligen Werten: zwanzig Griffe, danach die nächste
//   20 Ein Deck ohne Sammlung bekommt keinen Knoten
//   21 Ohne das Modul `values` fehlen Knopf und Tippen, das Bild bleibt
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };

const KOPF = `#import "@preview/typstage:0.6.0": *
#set text(lang: "de")
#show: presentation
`;
const DECK = KOPF + `
#let wurf = collection("wurf", fields: range(1, 7), groups: 7)
#let ziel = collection("ziel", fields: range(1, 7), groups: 7, total: 80)
#let ohm = collection("ohm", multiple: true, fields: (
  number-field("I", unit: [A], min: 0, axis: (0, 1)), number-field("U", unit: [V], min: 0, max: 99, axis: (0, 12))))
#let hand = collection("hand", fields: ("ja", "nein"))
#let team = collection("team", fields: ("a",), groups: ("Rot", "=1+1"))
== Wurf
#side-by-side(data-table(wurf, solution: [GEHEIMNIS]), bar-chart(wurf, percent: true))
== Ohm
#side-by-side(data-table(ohm, rows: 6), scatter-chart(ohm, fit: "linear", height: 250pt))
== Hand
#data-table(hand)
#bar-chart(hand, height: 150pt)
== Team
#data-table(team)
== Ziel
#data-table(ziel)
== Ab
#let ab = collection("ab", fields: (number-field("n", integer: true, min: 2), number-field("m", integer: true, min: 0)))
#data-table(ab)
== Luecke
Eins #gap("l")[Antwort]
#data-table(collection("nah", fields: ("a",)))
== Zwei
#side-by-side(data-table(collection("viel", fields: range(1, 11), groups: 12)), data-table(collection("rot", fields: ("a", "b"), groups: 2)))
`;
const OHNE = KOPF + `
== Eins
Nichts.
`;

const AUS = KOPF.replace("#show: presentation", '#show: presentation.with(speaker-view: (modules: ("notes", "tools")))') + `
#let w = collection("w", fields: ("a", "b"))
== Eins
#data-table(w)
`;

const HELFER = `
function D(w) { return frames[w || "A"].document; }
function T(w) { return frames[w || "A"].typstage.sammlung; }
// „Werte“ und „Ergebnis“ haben ihren festen Platz in der Leiste, alles andere steht im Blatt.
function knopf(t, w) {
  var d = D(w), da = function (b) { return !!b && b.getClientRects().length > 0; }, k = d.querySelector(t === "Werte" ? "[data-k=werte]" : "[data-k=ergebnis]");
  if (t === "Werte") return da(k) ? k : undefined;
  if (/^Ergebnis/.test(t)) return da(k) && !k.disabled && (k.getAttribute("aria-pressed") === "true") === /verbergen/.test(t) ? k : undefined;
  return [].filter.call(d.querySelectorAll("#ts-sp-blatt button"), function (b) { return da(b) && b.textContent.trim().indexOf(t) === 0; })[0]; }
function wert(w) { return D(w).querySelector("[data-k=werte] b").textContent; }
// Die Nachfrage im Blatt, und ihr Ja.
function gefragt(w) { var f = D(w).querySelector(".ts-sp-nachfrage"); return f && f.getClientRects().length ? f.querySelector("p").textContent : ""; }
function ja(w) { var b = D(w).querySelector(".ts-sp-nachfrage [data-t=ja]"); if (!gefragt(w)) return "nicht gefragt"; b.click(); return true; }
function drueck(t, w) { var b = t === "zu" ? D(w).querySelector(".ts-sp-blattzu") : /^w-/.test(t) ? blatt(w) && blatt(w).querySelector("[data-k=" + t + "]") : knopf(t, w) || D(w).querySelector('#ts-sp-blatt [data-t="' + t + '"]'); if (!b) return "kein " + t; b.click(); return !b.disabled; }
function blatt(w) { var b = D(w).querySelector("#ts-sp-blatt:not([hidden]) .ts-sp-werte"); return b && !b.hidden ? b : null; }
function satz(w) { var p = blatt(w) && D(w).querySelector("#ts-sp-blatt .ts-sp-wsatz"); return p ? p.textContent : ""; }
function feld(w) { var f = blatt(w) && blatt(w).querySelector(".ts-sp-wfeld[data-an]"); return f ? f.dataset.t.replace(/^f:.*:/, "f:") + "=" + f.textContent : ""; }
// Was ueber dem Zahlenfeld steht: wer dran ist, darunter die Summe.
function summe(w) { var f = blatt(w) && blatt(w).querySelector(".ts-sp-woben > span"); return f && f.getClientRects().length ? f.lastChild.textContent : ""; }
// Rechts in der Zeile: Zeichen oder Wort, und was ein Vorleser dazu sagt.
function zustand(id, w) { var z = blatt(w) && blatt(w).querySelector('.ts-sp-wzeile[data-id="' + id + '"]'); z = z && z.lastChild; return z ? (z.dataset.zeichen || z.textContent) + "|" + (z.getAttribute("aria-label") || "") : "keine Zeile"; }
function gruppe(w) { var f = blatt(w) && blatt(w).querySelector(".ts-sp-wzeile[data-jetzt]"); return f ? "e:" + f.dataset.id : ""; }
function tipptasten(l, w) { l.split(" ").forEach(function (k) {
  var a = D(w).activeElement;
  a.dispatchEvent(new (frames[w || "A"].KeyboardEvent)("keydown", { key: k.replace("⇧", ""), shiftKey: k[0] === "⇧", bubbles: true, cancelable: true })); }); }
function voll(n, g) { T().setze("wurf", { g: String(g || 1), roh: { 1: n[0], 2: n[1], 3: n[2], 4: n[3], 5: n[4], 6: n[5] } }); }
// Alles, was im Saal zu lesen, vorzulesen oder in einem Attribut nachzusehen ist. Pfade,
// Maße und Bilddaten bleiben weg: In ihnen steht jede Ziffernfolge irgendwo.
function lesbar(h) { var t = [];
  h.querySelectorAll("*").forEach(function (x) {
    if (/^(script|style|template)$/i.test(x.tagName)) return;
    [].forEach.call(x.attributes, function (a) { if (/^(aria-|title|alt|data-|value|placeholder)/.test(a.name) && !/^data-da-(geo|def)$/.test(a.name)) t.push(a.value); });
    [].forEach.call(x.childNodes, function (n) { if (n.nodeType === 3) t.push(n.data); }); });
  return t.join("|"); }
function steht(z) { return lesbar(D("S").documentElement).indexOf(z) >= 0; }
function gemalt(w) { return [].map.call(daten("wurf", "balken", w || "S").querySelectorAll(".ts-da text"), function (t) { return t.textContent; })
  .filter(function (t) { return /von|n = /.test(t); }).join("|"); }
function roh(n, e, w) { var s = frames[w || "S"].typstage.pruef.klasse().dok.sammlungen[n]; s = s && s.eintraege[e]; return s && !s.weg ? JSON.stringify(s.roh) : ""; }
function zahl(n, w) { var s = frames[w || "S"].typstage.pruef.klasse().dok.sammlungen[n]; return s ? Object.keys(s.eintraege).filter(function (e) { return !s.eintraege[e].weg; }).length : 0; }
function daten(name, art, w) { return [].filter.call(D(w).querySelectorAll(".ts-slide .ts-data"), function (e) { return e.dataset.daName === name && e.dataset.daArt === art; })[0]; }
function ort2(name, art, x, y, w) { var e = daten(name, art, w), r = e.getBoundingClientRect(), g = JSON.parse(e.dataset.daGeo); return [r.left + x(g) / g.w * r.width, r.top + y(g) / g.h * r.height]; }
function zeig(typ, p, art, w) {
  var z = D(w).elementFromPoint(p[0], p[1]);
  z.dispatchEvent(new (frames[w || "A"].PointerEvent)("pointer" + typ, { pointerId: 1, pointerType: art, button: typ === "move" ? -1 : 0,
    buttons: typ === "up" ? 0 : 1, bubbles: true, cancelable: true, clientX: p[0], clientY: p[1] }));
}
function tipp(p, art, w) { zeig("down", p, art, w); zeig("up", p, art, w);
  D(w).elementFromPoint(p[0], p[1]).dispatchEvent(new (frames[w || "A"].MouseEvent)("click", { bubbles: true, cancelable: true, clientX: p[0], clientY: p[1] })); }
function zellen(name, j, i, w) { return ort2(name, "tab", function (g) { return g.x0 + (j + .5) * (g.x1 - g.x0) / g.sx.length; }, function (g) { return g.kopf + (i + .5) * g.zeile; }, w); }
var GRIFFE = 0;
function striche(w) { return frames[w || "S"].typstage.pruef.klasse().dok.striche.length; }
function kasten(b, h) { D().defaultView.frameElement.style.cssText = "border:0;position:fixed;left:0;top:0;width:" + b + "px;height:" + h + "px"; }
`;

// Fast alles hier ist Warten: Ohne `--nur` laufen vier Browser nebeneinander.
const NUR = arg("--nur", ""), TEIL = arg("--teil", "");
if (!NUR && !TEIL) {
  let offen = 4;
  for (let t = 1; t <= 4; t++) {
    require("child_process").spawn(process.execPath, [__filename, "--teil", String(t), ...process.argv.slice(2)], { stdio: "inherit" })
      .on("exit", (code) => {
        if (code) process.exitCode = 1;
        if (!--offen) console.log("Werte der Klasse: " + (process.exitCode ? "Beanstandungen, siehe oben" : "gesammelt, verdeckt und gezeigt wie verlangt"));
      });
  }
} else (async () => {
  const meins = (name) => TEIL ? parseInt(name, 10) % 4 === TEIL % 4 : name.indexOf(NUR) === 0;
  const w = await weiche({ name: "sammlung", deck: DECK, helfer: HELFER, ablage: true, browser: arg("--browser"), nur: meins });
  const { ev, gleich, bleibt, faelle, klage } = w;
  const KLASSEN = `ABLAGE.klassen = [{ id: "7a", name: "7a" }, { id: "7b", name: "7b" }]`;
  const waehle = async (k) => { await ev(`frames.A.typstage.klasse.waehle("${k}")`); await gleich("Klasse", `frames.A.typstage.pruef.klasse().k`, k); await schlaf(150); };
  const N = `["971", "972", "973", "974", "975", "976"]`;
  try {
    await faelle("1 leer und verdeckt", 1, async () => {
      await gleich("leer: Text im Diagramm", `gemalt()`, "");
      await gleich("leer: Knopf", `knopf("Werte").disabled + wert()`, "false0/7");
      await ev(`taste("S", "o")`);
      await ev(`voll(${N})`);
      await gleich("angekommen", `roh("wurf", "g:1")`, `{"1":"971","2":"972","3":"973","4":"974","5":"975","6":"976"}`);
      await gleich("Stand im Saal", `gemalt()`, "1 von 7");
      for (const z of ["971", "976", "5841", "16,6"]) await gleich("im Saal steht " + z, `steht("${z}")`, false);
      await gleich("auch in der Folie am Pult nicht", `lesbar(D().querySelector("#ts-stage")).indexOf("971")`, -1);
      await gleich("vorgelesen wird nichts", `D("S").querySelectorAll(".ts-nurlaut").length`, 0);
      await gleich("gesagt wird", `/verdeckt/.test(daten("wurf", "balken", "S").getAttribute("aria-label"))`, true);
    });

    await faelle("2 zeigen und verbergen", 1, async () => {
      await ev(`taste("S", "o"); voll(${N})`);
      await gleich("da", `gemalt()`, "1 von 7");
      await gleich("gedrueckt", `drueck("Ergebnis zeigen")`, true);
      await gleich("gezeigt", `steht("971") && D("S").querySelectorAll(".ts-nurlaut").length > 0`, true);
      await gleich("auch im Standbild", `D("S").querySelector("#ts-overview .ts-da text") !== null && D("S").querySelector("#ts-overview").textContent.indexOf("971") >= 0`, true);
      await gleich("der Knopf sagt es", `!!knopf("Ergebnis verbergen").hasAttribute("data-saal")`, true);
      await gleich("und der Kopf des Pults auch", `D("A").querySelector(".ts-sp-saal").textContent`, "Beamer: Ergebnis");
      await ev(`drueck("Ergebnis verbergen")`);
      await gleich("verborgen steht oben wieder die Folie", `D("A").querySelector(".ts-sp-saal").textContent`, "Beamer: diese Folie");
      await gleich("wieder weg, ueberall", `steht("971") || steht("5841")`, false);
      await gleich("auch am Pult", `lesbar(D().querySelector("#ts-stage")).indexOf("971")`, -1);
    });

    await faelle("3 Ziffern, OK und Summe", 1, async () => {
      await ev(`geh("S", 5, 1)`); await schlaf(400);
      await ev(`drueck("Werte")`);
      await gleich("das Blatt", `!!blatt()`, true);
      await gleich("keine Bildschirmtastatur", `blatt().querySelectorAll("input,textarea,[contenteditable]").length`, 0);
      await ev(`tipptasten("1 2 Enter 1 3")`);
      await gleich("Feld", `feld()`, "f:1=13");
      await gleich("keine Uhr", `!!frames.S.typstage.pruef.clock()`, false);
      await gleich("Summe zwischendurch", `summe()`, "25 von 80");
      await ev(`tipptasten("Enter 1 4 Enter 1 5 Enter 1 3 Enter 7")`);
      await gleich("Summe", `summe()`, "74 von 80");
      await ev(`tipptasten("Backspace 1 4")`);
      await gleich("zu viel", `summe()`, "81 von 80");
      await ev(`tipptasten("Backspace 3")`);
      await gleich("genau", `summe()`, "80 von 80");
      await ev(`tipptasten("Enter")`);
      await gleich("die naechste leere Gruppe", `gruppe() + " " + feld()`, "e:g:2 f:0=");
      await gleich("gesichert", `roh("ziel", "g:1")`, `{"1":"12","2":"13","3":"14","4":"15","5":"13","6":"13"}`);
      await ev(`tipptasten("⇧Enter ArrowUp")`);
      await gleich("zurueck", `gruppe()`, "e:g:1");
      await ev(`tipptasten("Backspace")`);
      await ev(`taste("A", "ArrowLeft")`);
      await gleich("Blaettern sichert das Feld", `roh("ziel", "g:1").slice(0, 9)`, `{"1":"1",`);
      await gleich("und schliesst das Blatt", `!!blatt()`, false);
      await ev(`geh("S", 5, 1)`); await schlaf(300);
      await ev(`drueck("Werte"); drueck("w-tippen"); drueck("z:7"); drueck("zu")`);
      await gleich("Schliessen sichert auch", `roh("ziel", "g:2")`, `{"1":"7"}`);
    });

    await faelle("4 abgelehnt", 1, async () => {
      await ev(`geh("S", 2, 1)`); await schlaf(300);
      await ev(`drueck("Werte"); tipptasten("0 , 4 Enter 1 0 0 Enter")`);
      await gleich("sagt, warum", `satz()`, "! höchstens 99");
      await gleich("bleibt stehen", `feld()`, "f:1=100");
      await gleich("nichts gesendet", `JSON.stringify(Object.values(frames.S.typstage.pruef.klasse().dok.sammlungen.ohm.eintraege).map(function (e) { return e.roh; }))`, `[{"I":"0,4"}]`);
      await ev(`tipptasten("Backspace Enter")`);
      await gleich("neuer Eintrag", `gruppe() + feld()`, "e:f:0=");
      for (const [was, d] of [["zu viel", `{ id: "ohm", e: "abcdef-1", w: { roh: { U: "100" } } }`], ["Buchstaben", `{ id: "ohm", e: "abcdef-1", w: { roh: { U: "x" } } }`],
        ["ein fremdes Feld", `{ id: "ohm", e: "abcdef-1", w: { roh: { Z: "1" } } }`], ["halb", `{ id: "wurf", e: "g:1", w: { roh: { 1: "1,5" } } }`],
        ["eine fremde Gruppe", `{ id: "wurf", e: "g:9", w: { roh: { 1: "1" } } }`], ["eine fremde Sammlung", `{ id: "nix", e: "e", w: { roh: { 1: "1" } } }`],
        ["negativ", `{ id: "hand", e: "e", w: { plus: { ja: -1 } } }`]])
        await ev(`frames.A.typstage.kanal.sende("eintrag", Object.assign({ b: "sammlungen", n: 900 }, ${d}))`).then(() => was);
      await bleibt("in der Leitung abgelehnt", `JSON.stringify(["wurf", "ohm", "hand", "nix"].map(function (n) { return zahl(n); }))`, "[0,1,0,0]", 400);
      await gleich("dieselbe Regel von aussen", `JSON.stringify([T().pruefe("ohm", { U: "100" }).grund, T().pruefe("wurf", { 1: "1,5" }).grund, T().pruefe("ohm", { U: "9" }).ok])`, `["atMost","whole",true]`);
    });

    await faelle("5 zaehlen", 2, async () => {
      await ev(`geh("S", 3, 1); ZEIT.A = 2; ZEIT.B = 25`); await schlaf(400);
      await ev(`drueck("Werte"); drueck("w-tippen"); drueck("Werte", "B"); drueck("w-tippen", "B")`);
      await ev(`for (var i = 0; i < 10; i++) drueck("z:p1")`);
      await gleich("zehn", `roh("hand", "e")`, `{"ja":"10","nein":"0"}`);
      await ev(`for (var i = 0; i < 5; i++) { drueck("z:p1"); drueck("z:p1", "B"); }`);
      await gleich("fuenf und fuenf", `roh("hand", "e")`, `{"ja":"20","nein":"0"}`);
      await gleich("beide Pulte zeigen es", `feld() + feld("B")`, "f:0=20f:0=20");
      await ev(`drueck("z:m1")`);
      await gleich("minus", `roh("hand", "e")`, `{"ja":"19","nein":"0"}`);
      // Die App reicht nach einem Abriss vielleicht zweimal dasselbe nach.
      await ev(`var g = { b: "sammlungen", id: "hand", e: "e", w: { plus: { nein: 1 } }, n: 5000 }; for (var i = 0; i < 3; i++) frames.A.typstage.kanal.sende("eintrag", g)`);
      await gleich("doppelt zaehlt nicht", `roh("hand", "e")`, `{"ja":"19","nein":"1"}`);
    });

    await faelle("6 zwei Pulte, eine Gruppe", 2, async () => {
      await ev(`ZEIT.A = 2; ZEIT.B = 25`);
      await ev(`[1, 2, 3].forEach(function (i) { var a = {}, b = {}; a[i] = "1" + i; b[i + 3] = "2" + i; T("A").setze("wurf", { g: "1", roh: a }); T("B").setze("wurf", { g: "1", roh: b }); })`);
      const soll = `{"1":"11","2":"12","3":"13","4":"21","5":"22","6":"23"}`;
      for (const f of ["S", "A", "B"]) await gleich("alle sechs bei " + f, `roh("wurf", "g:1", "${f}")`, soll);
    });

    await faelle("7 ausblenden", 1, async () => {
      await ev(`voll(["12", "14", "9", "15", "13", "17"]); voll(["80", "0", "0", "0", "0", "0"], 2); T().zeige("wurf")`);
      await gleich("mit", `steht("57,5")`, true);
      await ev(`window.VOR = JSON.stringify(frames.S.typstage.pruef.sammlung("wurf")); drueck("Werte"); drueck("f:g:2:0")`);
      await gleich("gedrueckt", `drueck("zaehlt")`, true);
      await gleich("ohne", `steht("57,5") || !/n = 80 \\(1 ausgeblendet\\)/.test(gemalt())`, false);
      await gleich("bleibt in der Liste", `zustand("g:2")`, "–|zählt nicht mit");
      await ev(`drueck("zaehlt")`);
      await gleich("genau wie vorher", `JSON.stringify(frames.S.typstage.pruef.sammlung("wurf")) === VOR`, true);
    });

    await faelle("8 zwei Klassen", 1, async () => {
      await waehle("7a");
      await ev(`voll(${N}); T().zeige("wurf")`);
      await gleich("7a", `steht("971")`, true);
      await waehle("7b");
      await gleich("7b sieht nichts", `steht("971") || JSON.stringify(frames.S.typstage.pruef.klasse().dok).indexOf("971") >= 0 || lesbar(D().documentElement).indexOf("971") >= 0`, false);
      await gleich("7b leer", `zahl("wurf")`, 0);
      await w.neu("S");
      await gleich("nach dem Neuladen auch", `steht("971")`, false);
      await waehle("7a");
      await gleich("7a wieder", `roh("wurf", "g:1").slice(0, 10)`, `{"1":"971"`);
      await gleich("und wieder gezeigt", `steht("971")`, true);
    }, KLASSEN);

    await faelle("9 Klassenfrage im Blatt", 1, async () => {
      await gleich("fragt", `frames.A.typstage.klasse.stand().z`, "fragt");
      await ev(`drueck("Werte")`);
      await gleich("ansehen geht", `!!blatt()`, true);
      await gleich("gesammelt wird nicht", `T().setze("wurf", { g: "1", roh: { 1: "3" } })`, false);
      await ev(`drueck("f:g:2:3")`);
      await gleich("der erste Griff fragt nach der Klasse", `!blatt() && !!knopf("7a") && !!knopf("Ohne Klasse")`, true);
      await ev(`knopf("7a").click()`);
      await gleich("danach geht es genau dort weiter", `frames.A.typstage.klasse.stand().k + gruppe() + feld()`, "7ae:g:2f:3=");
      await ev(`drueck("f:g:1:0")`);
      await ev(`tipptasten("5 Enter")`);
      await gleich("in der 7a", `roh("wurf", "g:1")`, `{"1":"5"}`);
      await waehle("7b");
      await gleich("ein Wechsel schliesst es", `!!blatt()`, false);
    }, KLASSEN);

    await faelle("10 eingefroren", 1, async () => {
      await ev(`voll(${N})`);
      await gleich("Stand", `gemalt()`, "1 von 7");
      await w.tasten("A", ["e"]); await schlaf(300);
      await ev(`T().zeige("wurf"); voll(["961", "2", "3", "4", "5", "6"], 2)`);
      await gleich("kam an", `zahl("wurf")`, 2);
      await bleibt("im Saal nichts davon", `gemalt() + steht("971")`, "1 von 7false", 300);
      await w.neu("S");
      await gleich("auch neu geladen nicht", `gemalt() + steht("971")`, "1 von 7false");
      await w.tasten("A", ["e"]);
      await gleich("aufgetaut", `steht("971") && steht("961")`, true);
      // Leer eingefroren ist auch ein Stand.
      await ev(`T().leeren("wurf")`); await gleich("leer", `gemalt()`, "");
      await w.tasten("A", ["e"]); await schlaf(300);
      await ev(`voll(${N}); T().zeige("wurf")`);
      await bleibt("aus leer wird nichts", `gemalt()`, "", 400);
      await w.tasten("A", ["e"]);
      await gleich("danach", `steht("971")`, true);
    });

    await faelle("11 tippen", 1, async () => {
      await ev(`kasten(1180, 820)`); await schlaf(500);
      await ev(`tipp(zellen("wurf", 3, 2), "touch")`);
      await gleich("der Finger oeffnet die Zelle", `gruppe() + feld()`, "e:g:3f:3=");
      await ev(`drueck("zu"); tipp(zellen("wurf", 1, 4), "mouse")`);
      await gleich("die Maus auch", `gruppe() + feld()`, "e:g:5f:1=");
      await ev(`drueck("zu"); tipp(zellen("wurf", 2, 1), "pen")`);
      await gleich("der Stift schreibt", `striche() + "" + !!blatt()`, "1false");
      await ev(`T().setze("ohm", { roh: { I: "0,2", U: "3" } }); T().setze("ohm", { roh: { I: "0,8", U: "9" } }); geh("S", 2, 1)`); await schlaf(500);
      await ev(`T().zeige("ohm")`); await gleich("Punkte", `daten("ohm", "punkte").querySelectorAll("circle").length`, 2);
      await ev(`var c = daten("ohm", "punkte").querySelectorAll("circle")[1].getBoundingClientRect(); tipp([c.left + 14, c.top + 10], "touch")`);
      await gleich("am Punkt sein Eintrag", `(blatt().querySelector("[data-marke] b") || {}).textContent`, "2");
      await ev(`geh("S", 1, 1)`); await schlaf(400);
      await ev(`var p = zellen("wurf", 2, 2, "S"); D("S").elementFromPoint(p[0], p[1]).dispatchEvent(new frames.S.MouseEvent("click", { bubbles: true, cancelable: true, clientX: p[0], clientY: p[1] }))`);
      await gleich("im Saal blaettert ein Klick auf die Tabelle", `ort("S")`, "2.1");
      await gleich("und dort gibt es kein Blatt", `!!D("S").querySelector(".ts-sp-werte")`, false);
    });

    await faelle("12 leeren", 1, async () => {
      await waehle("7a");
      await ev(`voll(${N}); T().zeige("wurf"); drueck("Werte"); drueck("w-details")`); await gleich("da", `zahl("wurf")`, 1);
      await ev(`drueck("leeren")`);
      await gleich("einmal reicht nicht", `zahl("wurf") + gefragt()`, "1Alle Werte dieser Sammlung leeren?");
      await ev(`ja()`);
      await gleich("leer und verdeckt", `zahl("wurf") + gemalt() + T().stand("wurf").gezeigt`, "0false");
      await ev(`T().setze("wurf", { g: "2", roh: { 1: "4" } })`);
      await w.neu("A");
      await ev(`drueck("Werte"); drueck("w-details")`);
      await gleich("auch ein neu geladenes Pult holt zurueck", `drueck("Zurückholen")`, true);
      await gleich("beides da", `roh("wurf", "g:1").slice(0, 10) + roh("wurf", "g:2")`, `{"1":"971"{"1":"4"}`);
      await gleich("nicht von selbst gezeigt", `steht("971")`, false);
      await gleich("nur einmal", `drueck("zurueck")`, false);
      await ev(`T().leeren("wurf")`); await gleich("leer", `zahl("wurf")`, 0);
      await waehle("7b"); await waehle("7a");
      await ev(`T().zurueck("wurf")`);
      await bleibt("nach dem Klassenwechsel nicht mehr", `zahl("wurf")`, 0, 300);
    }, KLASSEN);

    await faelle("13 CSV", 1, async () => {
      await waehle("7a");
      await ev(`T().setze("ohm", { roh: { I: "0,40", U: "7" } }); T().setze("ohm", { roh: { I: "0,5" } }); T().setze("team", { g: "=1+1", roh: { a: "3" } }); T().setze("team", { g: "Rot", roh: { a: "4" } }); T().ausblenden("team", "g:Rot")`);
      await gleich("da", `zahl("ohm") + zahl("team")`, 4);
      await gleich("ohm", `T().csv("ohm")`, "\ufeffNr;Status;I (A);U (V)\r\n1;gültig;0,40;7\r\n2;unvollständig;0,5;\r\n");
      await gleich("team", `T().csv("team")`, "\ufeffNr;Gruppe;Status;a\r\n1;Rot;zählt nicht mit;4\r\n2;'=1+1;gültig;3\r\n");
      await ev(`geh("S", 2, 1)`); await schlaf(300);
      await ev(`drueck("Werte"); drueck("w-details"); drueck("csv")`);
      await gleich("ueber die Bruecke", `blatt() && satz() === "Gesichert: ohm.csv"`, true);
      await gleich("mit Klasse, Namen und Text", `JSON.stringify([ABLAGE.csv.klasse, ABLAGE.csv.id, ABLAGE.csv.text === T().csv("ohm")])`, `["7a","ohm",true]`);
      // Eine aeltere App kennt das nicht: dann sichert der Browser.
      await ev(`ABLAGE.fehler["csv:7a"] = "alt"; var F = frames.A; F.URL.createObjectURL = function (b) { b.arrayBuffer().then(function (x) { window.BYTES = [].slice.call(new Uint8Array(x), 0, 6).join(); }); return "blob:x"; };
        F.HTMLAnchorElement.prototype.click = function () { window.NAME = this.download; }; drueck("csv")`);
      await gleich("Name", `/^7a – ohm – \\d{4}-\\d\\d-\\d\\d\\.csv$/.test(window.NAME)`, true);
      await gleich("UTF-8 mit BOM", `window.BYTES`, "239,187,191,78,114,59");
    }, KLASSEN);

    await faelle("14 Masse", 1, async () => {
      await ev(`voll(${N}); drueck("Werte")`);
      for (const [b, h] of [[1180, 820], [820, 1180], [1180, 728], [1280, 800]]) for (const f of [5, 2, 3]) {
        await ev(`kasten(${b}, ${h}); geh("S", ${f}, 1)`);
        await w.b.ruf("Emulation.setDeviceMetricsOverride", { width: b, height: h, deviceScaleFactor: 1, mobile: false });
        await schlaf(350);
        await ev(`if (!blatt()) drueck("Werte")`); await schlaf(120);
        const m = JSON.parse(await ev(`(function () {
          var k = blatt(); if (!k) return '{"kein":1}';
          var r = k.getBoundingClientRect(), s = D().getElementById("ts-stage").getBoundingClientRect(), kl = [], raus = [];
          k.querySelectorAll("button").forEach(function (b) { var q = b.getBoundingClientRect();
            if (q.width && (q.width < 43.5 || q.height < 43.5)) kl.push(b.dataset.t + " " + Math.round(q.width) + "x" + Math.round(q.height));
            if (q.bottom > r.bottom + 1 || q.right > r.right + 1 && !b.closest(".ts-sp-wreihe")) raus.push(b.dataset.t); });
          var n = D().querySelector(".ts-sp-weiter").getBoundingClientRect(), u = D().querySelector("[data-k=uhr]").getBoundingClientRect(), L = D().querySelector(".ts-sp-leiste").getBoundingClientRect();
          var fe = k.querySelector(".ts-sp-wliste");
          return JSON.stringify({ klein: kl, raus: raus, rollt: fe.scrollHeight - fe.clientHeight > 1 && [k.clientWidth, k.clientHeight, fe.scrollHeight, fe.clientHeight].join("/"),
            ueber: Math.min(r.right, s.right) - Math.max(r.left, s.left) > 1 && Math.min(r.bottom, s.bottom) - Math.max(r.top, s.top) > 1,
            eng: Math.abs(u.top - n.top) < 20 && n.left - u.right < 7 || r.bottom > L.top + 1 }); })()`));
        const wo = `${b}x${h} Folie ${f}: `;
        if (m.kein) { klage(wo + "kein Blatt"); continue; }
        if (m.klein.length) klage(wo + "zu klein " + m.klein.join(", "));
        if (m.raus.length || m.rollt) klage(wo + "nicht alles zu sehen: " + (m.raus.join(", ") || "die Felder rollen " + m.rollt));
        if (m.ueber) klage(wo + "das Blatt liegt auf der Folie");
        if (m.eng) klage(wo + "Knopf zu dicht an Weiter, oder das Blatt liegt auf der Leiste");
      }
    });

    await faelle("15 Gruppen heute", 1, async () => {
      await ev(`voll(["1", "2", "3", "4", "5", "65"]); voll(["941", "2", "3", "4", "5", "6"], 4); voll(["951", "2", "3", "4", "5", "6"], 7); T().zeige("wurf")`);
      await gleich("alle", `steht("941") && steht("951")`, true);
      await ev(`drueck("Werte"); drueck("w-details"); drueck("heute-")`);
      await gleich("fragt, weil Gruppe 7 Werte hat", `T().stand("wurf").heute + "" + /^Gruppe 7 hat schon Werte/.test(gefragt())`, "7true");
      await ev(`ja()`);
      await gleich("sechs", `steht("951") + wert()`, "false2/6");
      await ev(`T().ansicht("wurf", { bis: 1 })`);
      await gleich("nur Gruppe 1", `steht("941") || steht("951")`, false);
      await ev(`T().ansicht("wurf", { bis: 3 })`);
      await bleibt("bis 3 auch nicht", `steht("941")`, false, 300);
      for (const n of [4, 5]) { await ev(`drueck("bis+")`); await gleich("bis " + n, `T().stand("wurf").ansicht.bis`, n); }
      await ev(`drueck("bis+")`);
      await gleich("wieder alle, ohne Grenze", `T().stand("wurf").ansicht.bis == null`, true);
      await gleich("alle", `steht("941")`, true);
      await ev(`T().heute("wurf", 7)`);
      await gleich("nichts verloren", `steht("951")`, true);
    });

    await faelle("16 die Loesung", 1, async () => {
      await gleich("im Saal nicht", `steht("GEHEIMNIS")`, false);
      await ev(`taste("A", "S", { shiftKey: true })`);
      await gleich("am Pult", `/GEHEIMNIS/.test(D().querySelector(".ts-sp-loesung").textContent)`, true);
      await ev(`drueck("Werte")`);
      await gleich("nie beide Karten", `!!blatt() && D().querySelector(".ts-sp-loesung").hidden`, true);
      await ev(`taste("A", "Escape")`);
      await gleich("Escape schliesst", `!!blatt()`, false);
    });

    await faelle("17 Entwurf und Klasse", 1, async () => {
      await waehle("7a");
      await ev(`T().setze("wurf", { g: "1", roh: { 1: "55" } })`); await gleich("7a", `zahl("wurf")`, 1);
      await waehle("");
      await ev(`T().setze("wurf", { g: "1", roh: { 1: "66" } }); T().setze("hand", { roh: { ja: "77" } })`); await gleich("ohne", `zahl("wurf") + zahl("hand")`, 2);
      await ev(`frames.A.typstage.klasse.waehle("7a", { mit: true })`); await gleich("7a", `frames.S.typstage.pruef.klasse().k`, "7a");
      await gleich("wo Platz war, zog es um", `roh("hand", "e")`, `{"ja":"77"}`);
      await gleich("sonst gilt die Klasse", `roh("wurf", "g:1")`, `{"1":"55"}`);
      await gleich("und das andere bleibt lesbar", `JSON.stringify(frames.S.typstage.klasse.offen().map(function (o) { return [o.name, o.t]; }))`, `[["wurf","Gruppe 1: 1 = 66"]]`);
      // Falsche Klasse gewaehlt: Das Neue zieht weiter, nur wo dort nichts steht.
      await waehle("7b");
      await ev(`T().setze("wurf", { g: "2", roh: { 1: "88" } }); T().setze("team", { g: "Rot", roh: { a: "99" } })`); await gleich("7b", `zahl("wurf") + zahl("team")`, 2);
      await ev(`frames.A.typstage.klasse.waehle("7a", { mit: true })`); await gleich("7a", `frames.S.typstage.pruef.klasse().k`, "7a");
      await gleich("mitgekommen", `roh("team", "g:Rot") + roh("wurf", "g:2")`, `{"a":"99"}`);
      await waehle("7b");
      await gleich("dort geblieben und dort fort", `roh("wurf", "g:2") + "|" + roh("team", "g:Rot")`, `{"1":"88"}|`);
      // Was in der falschen Klasse gezeigt wurde, zeigt dort nicht ihre alten Werte.
      await ev(`T().setze("ziel", { g: "1", roh: { 1: "71" } }); T().ansicht("ziel", { bis: 1 })`); await gleich("7b alt", `roh("ziel", "g:1") + T().stand("ziel").ansicht.bis`, `{"1":"71"}1`);
      await waehle(""); await waehle("7b");
      await ev(`T().setze("ziel", { g: "2", roh: { 1: "72" } }); T().zeige("ziel"); T().heute("ziel", 4); T().ansicht("ziel", { bis: 3 })`);
      await gleich("gezeigt", `T().stand("ziel").gezeigt && T().stand("ziel").heute === 4 && T().stand("ziel").ansicht.bis === 3`, true);
      await ev(`frames.A.typstage.klasse.waehle("7a", { mit: true })`); await gleich("7a", `frames.S.typstage.pruef.klasse().k + roh("ziel", "g:2")`, `7a{"1":"72"}`);
      await waehle("7b");
      await gleich("der Kopf wieder wie vorher", `roh("ziel", "g:1") + roh("ziel", "g:2") + JSON.stringify([T().stand("ziel").gezeigt, T().stand("ziel").heute, T().stand("ziel").ansicht.bis])`, `{"1":"71"}[false,7,1]`);
      await waehle("7a");
      await ev(`var a = { v: 1, art: "typstage-klasse", ep: "aaaaaa", rev: 3, von: "aaaaaa", folien: {}, texte: {}, striche: [], geloescht: [], luecken: {}, tafeln: {}, verdraengt: [], verworfen: [],
        sammlungen: { wurf: { r: 1, von: "aaaaaa", eintraege: { "g:1": { r: 2, von: "aaaaaa", nr: 1, g: "1", roh: { 1: "5", 2: "6" }, w: {} } } } } }, b = JSON.parse(JSON.stringify(a));
        b.von = b.sammlungen.wurf.von = b.sammlungen.wurf.eintraege["g:1"].von = "bbbbbb"; b.sammlungen.wurf.eintraege["g:1"].roh = { 1: "7", 2: "6" };
        window.V = frames.S.typstage.pruef.vereinige(a, b)`);
      await gleich("zwei Staende derselben Gruppe", `V.sammlungen.wurf.eintraege["g:1"].roh[1] + "/" + V.verdraengt.map(function (x) { return x.t; }).join()`, "7/Gruppe 1: 1 = 5");
    }, KLASSEN);

    await faelle("18 nicht zugeordnet", 1, async () => {
      await waehle("7a");
      await gleich("genannt", `JSON.stringify(frames.S.typstage.klasse.offen().map(function (o) { return [o.art, o.name, o.t]; }))`, `[["werte","alt","Rot: a = 0,40; b = 7"]]`);
      await ev(`drueck("Werte")`);
      await gleich("eine Gruppe, die es nicht mehr gibt", `/nicht im Deck/.test(zustand("g:12"))`, true);
      await ev(`frames.A.typstage.klasse.verwerfen("werte:alt")`);
      await gleich("verworfen", `frames.S.typstage.klasse.offen().length`, 0);
      await waehle(""); await ev(`T().setze("hand", { roh: { ja: "7" } })`); await gleich("ohne Klasse", `zahl("hand")`, 1);
      await waehle("7a");
      await gleich("der Entwurf nennt Werte", `JSON.stringify(frames.A.typstage.klasse.entwuerfe().map(function (e) { return [e.striche, e.texte, e.werte]; }))`, "[[0,0,true]]");
    }, KLASSEN + `; ABLAGE.dok["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", ep: "abcabc", rev: 4, von: "abcabc", klasse: { id: "7a", name: "7a" }, sammlungen: {
      alt: { r: 1, von: "abcabc", eintraege: { "g:Rot": { r: 1, von: "abcabc", nr: 1, g: "Rot", roh: { a: "0,40", b: "7" } } } },
      wurf: { r: 1, von: "abcabc", eintraege: { "g:12": { r: 1, von: "abcabc", nr: 1, g: "12", roh: { 1: "3" } } } } } })`);

    await faelle("22 frueher hiess es anders", 1, async () => {
      await waehle("7a");
      await ev(`geh("S", 3, 1)`); await schlaf(300);
      await ev(`drueck("Werte"); drueck("f:e:0"); drueck("z:p1")`);
      await gleich("+1 neben einem alten Feld", `roh("hand", "e")`, `{"ja":"4","vielleicht":"2","nein":"0"}`);
      await gleich("das alte Feld steht da", `T().csv("hand")`, "\ufeffNr;Status;ja;nein;vielleicht\r\n1;gültig;4;0;2\r\n");
      await ev(`geh("S", 2, 1)`); await schlaf(300);
      await ev(`drueck("Werte")`);
      await gleich("nur alte Felder: eine Zeile mit Werten", `blatt().querySelector(".ts-sp-wzeile").textContent + zustand(blatt().querySelector(".ts-sp-wzeile").dataset.id)`, "1··!!|unvollständig: W = 5");
      await gleich("auch in der CSV", `T().csv("ohm")`, "\ufeffNr;Status;I (A);U (V);W\r\n1;unvollständig;;;5\r\n");
      await ev(`geh("S", 1, 1)`); await schlaf(300);
      await ev(`T().zeige("wurf")`);
      await gleich("frueher multiple: nicht in der Zeile der Gruppe", `T().stand("wurf").gezeigt + "" + steht("733")`, "truefalse");
      await gleich("am Pult mit Hinweis", `/nicht im Deck/.test(JSON.stringify(T().stand("wurf")))`, true);
      await ev(`geh("S", 6, 1)`); await schlaf(300);
      await ev(`drueck("Werte"); drueck("f:e:1"); drueck("z:p1")`);
      await gleich("+1 neben einem Feld, das bei 2 anfaengt", `roh("ab", "e")`, `{"m":"1"}`);
    }, KLASSEN + `; ABLAGE.dok["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", ep: "abcabc", rev: 4, von: "abcabc", klasse: { id: "7a", name: "7a" }, sammlungen: {
      hand: { r: 1, von: "abcabc", eintraege: { e: { r: 1, von: "abcabc", nr: 1, roh: { ja: "3", vielleicht: "2" } } } },
      ohm: { r: 1, von: "abcabc", eintraege: { "abcabc-1": { r: 1, von: "abcabc", nr: 1, roh: { W: "5" } } } },
      wurf: { r: 1, von: "abcabc", eintraege: { "abcabc-1": { r: 1, von: "abcabc", nr: 1, g: "1", roh: { 1: "733", 2: "1", 3: "1", 4: "1", 5: "1", 6: "1" } } } } } })`);

    await faelle("23 nichts rueckt", 1, async () => {
      let nr = 0;
      for (const [b, h] of [[1180, 820], [1180, 728], [1194, 834], [820, 1180], [1440, 900], [1024, 768]]) {
        await ev(`kasten(${b}, ${h}); geh("S", 5, 1); T().leeren("ziel")`);
        await w.b.ruf("Emulation.setDeviceMetricsOverride", { width: b, height: h, deviceScaleFactor: 1, mobile: false });
        await schlaf(350);
        await ev(`if (!blatt()) drueck("Werte"); drueck("f:g:1:0")`); await schlaf(150);
        const lage = `(function () { var r = blatt().querySelector('[data-t="z:5"]').getBoundingClientRect(), s = D().getElementById("ts-stage").getBoundingClientRect(); return [r.left, r.top, s.top, s.width].map(Math.round).join(); })()`;
        const vor = await ev(lage), wo = `${b}x${h}: `;
        await ev(`drueck("z:5"); drueck("z:ok")`);
        await gleich(wo + "halb getippt ist noch kein „!“", `wert() + ${lage}`, "0/7" + vor);
        await ev(`T().setze("ziel", { g: "2", roh: { 1: "1", 2: "1", 3: "1", 4: "1", 5: "1", 6: "1" } })`);
        await gleich(wo + "„!“ in der Leiste", `/!$/.test(wert())`, true);
        await gleich(wo + "Taste nach dem ersten Feld", lage, vor);
        await ev(`T().setze("ziel", { g: "1", roh: { 1: "5", 2: "15", 3: "15", 4: "15", 5: "15", 6: "15" } })`);
        await gleich(wo + "nach einer vollen Gruppe", `wert() + ${lage}`, "2/7 !" + vor);
        await ev(`drueck("Ergebnis zeigen")`);
        await gleich(wo + "nach dem Zeigen", `!!knopf("Ergebnis verbergen") + ${lage}`, "true" + vor);
        await ev(`drueck("Ergebnis verbergen")`);
        await gleich(wo + "nach dem Verbergen", `!!knopf("Ergebnis zeigen") + ${lage}`, "true" + vor);
      }
    });

    await faelle("24 Ziffern nach einem Griff daneben", 1, async () => {
      await ev(`geh("S", 5, 1)`); await schlaf(400);
      await ev(`drueck("Werte")`);
      await gleich("Fokus im Blatt", `blatt().contains(D().activeElement)`, true);
      // Was die Leiste bei jedem Druck tut.
      await ev(`D().activeElement.blur(); D().querySelector("[data-k=ergebnis]").click(); tipptasten("4 2")`);
      await gleich("ins Feld", `feld() + !!frames.S.typstage.pruef.clock()`, "f:0=42false");
      await ev(`D().activeElement.blur(); tipptasten("Backspace"); D().activeElement.blur(); tipptasten("Enter")`);
      await gleich("auch Loeschen und Eingabe", `feld() + ort("S") + roh("ziel", "g:1")`, `f:1=5.1{"1":"4"}`);
      await gleich("die Taste heisst", `blatt().querySelector('[data-t="z:weg"]').getAttribute("aria-label")`, "Löschen");
      await ev(`drueck("zu"); D().activeElement.blur(); tipptasten("3")`);
      await gleich("danach wieder die Uhr", `!!frames.S.typstage.pruef.clock()`, true);
    });

    await faelle("25 heute nicht dabei", 1, async () => {
      await ev(`kasten(1180, 820); T().heute("wurf", 5)`); await gleich("fuenf", `T().stand("wurf").heute`, 5); await schlaf(400);
      await ev(`tipp(zellen("wurf", 2, 6), "touch")`);
      await gleich("Gruppe 7: das Blatt sagt es, und Gruppen heute steht da", `blatt().hasAttribute("data-det") + satz() + gruppe()`, "trueheute nicht dabei: Gruppe 7");
      await ev(`drueck("zu"); tipp(zellen("wurf", 2, 7), "touch")`);
      await gleich("die Summe: das Blatt ohne Wahl", `"" + blatt().hasAttribute("data-det") + /nicht dabei/.test(satz()) + gruppe()`, "falsefalse");
      await ev(`drueck("zu"); tipp(zellen("wurf", 2, 4), "touch")`);
      await gleich("Gruppe 5 wie bisher", `gruppe() + feld()`, "e:g:5f:2=");
    });

    await faelle("26 Folie mit Luecke", 1, async () => {
      await ev(`kasten(1180, 820); geh("S", 7, 1)`); await schlaf(500);
      const plaetze = `["luecke", "werte", "ergebnis"].map(function (k) { k = D().querySelector("[data-k=" + k + "]"); var r = k.getBoundingClientRect(); return [r.left, r.top, r.width].map(Math.round).join(); }).join(" ")`, vor = await ev(plaetze);
      await gleich("Luecke und Werte nebeneinander", `D().querySelector("[data-k=luecke]").disabled + "" + !!knopf("Werte")`, "falsetrue");
      await ev(`tipp(zellen("nah", 0, 0), "touch")`);
      await gleich("mit offenem Blatt die Werte", `!!blatt() + ${plaetze}`, "true" + vor);
      await ev(`drueck("zu")`);
      await gleich("danach wieder die Luecke", `!!blatt() + ${plaetze}`, "false" + vor);
    });

    await faelle("27 Ungueltiges", 1, async () => {
      await ev(`geh("S", 5, 1)`); await schlaf(400);
      await ev(`drueck("Werte"); tipptasten("9 9 9"); drueck("zu")`);
      await gleich("das erste Schliessen sagt, warum", `!!blatt() + satz()`, "true! höchstens 80");
      await ev(`drueck("zu")`);
      await gleich("das zweite schliesst", `!!blatt() + D().getElementById("ts-hint").textContent`, "false999 nicht übernommen: höchstens 80");
      await ev(`drueck("Werte"); tipptasten("9 8"); taste("A", "ArrowRight")`);
      await gleich("Blaettern sagt es", `!!blatt() + D().getElementById("ts-hint").textContent`, "false98 nicht übernommen: höchstens 80");
      await gleich("nichts davon kam an", `zahl("ziel")`, 0);
    });

    await faelle("28 verlorene Bitte", 1, async () => {
      await ev(`geh("S", 3, 1)`); await schlaf(400);
      await ev(`drueck("Werte"); drueck("w-tippen"); VERLOREN.S = "eintrag"; drueck("z:p1")`); await schlaf(300);
      await ev(`VERLOREN.S = ""`);
      await gleich("kommt noch einmal", `roh("hand", "e")`, `{"ja":"1","nein":"0"}`, 4000);
      await ev(`VERLOREN.S = "eintrag"; drueck("z:p1")`);
      await gleich("dann sagt es das Pult", `D().getElementById("ts-hint").textContent + feld() + !!blatt().querySelector("[data-offen]")`, "+1 nicht übernommen: keine Verbindungf:0=1false", 7000);
    });

    await faelle("29 die App reicht nach", 1, async () => {
      await ev(`geh("S", 3, 1)`); await schlaf(400);
      // Am iPad haelt die App fest, was ohne Leitung getippt wurde: nicht verloren, nur unterwegs.
      await ev(`HAELT = true; frames.A.__tsHub = { haelt: function () { return HAELT; } }; drueck("Werte"); drueck("w-tippen"); D().getElementById("ts-hint").textContent = "";
        VERLOREN.S = "eintrag"; drueck("z:p1")`);
      await bleibt("nicht als verloren gemeldet", `D().getElementById("ts-hint").textContent`, "", 6500);
      await ev(`HAELT = false; VERLOREN.S = ""`);
      await gleich("und einmal gezaehlt", `roh("hand", "e")`, `{"ja":"1","nein":"0"}`, 4000);
      await ev(`delete frames.A.__tsHub`);
    });

    await faelle("30 zwei Sammlungen, viele Felder", 1, async () => {
      await ev(`kasten(390, 844); geh("S", 8, 1)`); await schlaf(500);
      await ev(`drueck("Werte")`);
      const lage = `(function () { var l = blatt().querySelector(".ts-sp-wliste"), z = blatt().querySelector("[data-jetzt]"), L = l.getBoundingClientRect(), n = z.firstChild.getBoundingClientRect(), s = z.lastChild.getBoundingClientRect(),
        f = z.querySelector("[data-an]").getBoundingClientRect(), k = blatt().querySelector(".ts-sp-wreihe").getBoundingClientRect();
        return [Math.round(n.left - L.left), Math.round(L.right - s.right), Math.round(k.top - L.top)].join() + (f.left >= n.right - 1 && f.right <= s.left + 1 && f.top >= k.bottom - 1 && f.bottom <= L.bottom + 1) + (f.width >= 43.5); })()`;
      await gleich("die erste, und beide zur Wahl", `D().querySelectorAll(".ts-sp-wkopf [data-t^='s:']").length + D().querySelector(".ts-sp-wkopf [aria-pressed=true]").textContent`, "2viel");
      await ev(`drueck("f:g:12:9")`);
      await gleich("Gruppe 12, Feld 10: ganz zu sehen, Nummer, Zustand und Kopf stehen", lage, "0,0,0truetrue");
      await ev(`drueck("f:g:1:0")`);
      await gleich("und zurueck", lage, "0,0,0truetrue");
      await ev(`tipptasten("7"); drueck("s:rot")`);
      await gleich("der Wechsel sichert", `roh("viel", "g:1") + blatt().querySelectorAll(".ts-sp-wzeile").length + gruppe()`, `{"1":"7"}2`);
      await gleich("„Ergebnis“ und „Werte“ meinen die gewaehlte", `wert()`, "0/2");
    });

    await faelle("31 der eine Satz", 1, async () => {
      await ev(`drueck("Werte")`);
      const bild = `frames.A.getComputedStyle(blatt().querySelector(".ts-sp-wbild")).visibility`;
      await gleich("ohne Werte auch kein leeres Blatt Papier", bild, "hidden");
      await gleich("leer", `satz()`, "Noch keine Werte. Ein Feld antippen, oder „iPads sammeln“ zeigt vorn den QR-Code.");
      for (const g of [1, 2]) await ev(`voll(${N}, ${g})`);
      await gleich("fuenf fehlen", `satz()`, "5 Gruppen fehlen noch. Die Klasse sieht noch nichts.");
      for (const g of [3, 4, 5]) await ev(`voll(${N}, ${g})`);
      await gleich("zwei fehlen", `satz()`, "Es fehlen die Gruppen 6, 7. Die Klasse sieht noch nichts.");
      await ev(`voll(${N}, 6)`);
      await gleich("eine fehlt", `satz() + knopf("Ergebnis zeigen").hasAttribute("data-rahmen")`, "Es fehlt Gruppe 7. Die Klasse sieht noch nichts.false");
      await ev(`voll(${N}, 7)`);
      await gleich("alle da, und „Ergebnis“ ist der naechste Griff", `satz() + knopf("Ergebnis zeigen").hasAttribute("data-rahmen")`, "Alle Gruppen sind da. „Ergebnis“ zeigt es der Klasse.true");
      await gleich("ein Griff zeigt es", `drueck("Ergebnis zeigen")`, true);
      await gleich("gezeigt", `satz() + gefragt()`, "Die Klasse sieht das Ergebnis. „iPads sammeln“ verdeckt es wieder.");
    });

    await faelle("32 eine Gruppe", 1, async () => {
      await ev(`GRIFFE = 0; ["Werte", "w-tippen"].concat("12 13 14 15 16 17".split(" ").reduce(function (l, z) { return l.concat("z:" + z[0], "z:" + z[1], "z:ok"); }, [])).forEach(function (t) { if (drueck(t) === true) GRIFFE++; })`);
      await gleich("zwanzig Griffe", `GRIFFE + roh("wurf", "g:1")`, `20{"1":"12","2":"13","3":"14","4":"15","5":"16","6":"17"}`);
      await gleich("und die naechste ist dran", `gruppe() + feld() + zustand("g:1")`, "e:g:2f:0=haken|gültig");
    });

    await faelle("19 gedruckt", 1, async () => {
      await ev(`voll(${N}); T().setze("hand", { roh: { ja: "444", nein: "1" } }); T().zeige("hand")`);
      await gleich("da", `steht("444")`, true);
      await ev(`frames.S.typstage.pruef.druck(true)`);
      await gleich("Gezeigtes ja, Verdecktes nie, auch nicht wie viele", `steht("444") + "" + steht("971") + steht("1 von 7")`, "truefalsefalse");
      await ev(`frames.S.typstage.pruef.druck(false)`);
      await gleich("danach wie vorher", `steht("1 von 7")`, true);
    });
    // Was hinter den Folien steht: nur, was die Klasse gesehen hat.
    await faelle("19 gedruckt, der Rest", 1, async () => {
      await waehle("7a");
      await ev(`frames.S.typstage.pruef.druck(true)`);
      await gleich("Gezeigtes, bis Gruppe 2, ohne Ausgeblendetes, Verdecktes und Verdraengtes",
        `(function () { var t = [].map.call(D("S").querySelectorAll(".ts-druckrest"), function (s) { return s.textContent; }).join("|"); return ["811", "812", "813", "814", "815", "816", "817", "ein alter Text"].map(function (z) { return t.indexOf(z) >= 0 ? 1 : 0; }).join(""); })()`, "10100001");
      await ev(`frames.S.typstage.pruef.druck(false)`);
      await gleich("am Pult bleibt alles lesbar", `["812", "814", "817"].every(function (z) { return JSON.stringify(frames.S.typstage.klasse.offen()).indexOf(z) >= 0; })`, true);
    }, KLASSEN + `; ABLAGE.dok["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", ep: "abcabc", rev: 4, von: "abcabc", klasse: { id: "7a", name: "7a" },
      verdraengt: [{ art: "werte", name: "wurf", t: "Gruppe 1: 1 = 817", zeit: "2026-01-01T10:00:00" }, { art: "text", name: "x", t: "ein alter Text", zeit: "2026-01-01T10:00:00" }], sammlungen: {
      alt: { r: 1, von: "abcabc", gezeigt: true, ansicht: { bis: 2 }, eintraege: { "g:1": { r: 1, von: "abcabc", nr: 1, g: "1", roh: { a: "811" } }, "g:2": { r: 1, von: "abcabc", nr: 2, g: "2", st: "aus", roh: { a: "812" } }, "g:3": { r: 1, von: "abcabc", nr: 3, g: "3", roh: { a: "816" } } } },
      alt2: { r: 1, von: "abcabc", gezeigt: true, heute: 1, eintraege: { "g:1": { r: 1, von: "abcabc", nr: 1, g: "1", roh: { a: "813" } }, "g:2": { r: 1, von: "abcabc", nr: 2, g: "2", roh: { a: "815" } } } },
      zu: { r: 1, von: "abcabc", gezeigt: false, eintraege: { e: { r: 1, von: "abcabc", nr: 1, roh: { a: "814" } } } } } })`);
  } catch (e) { klage(e.stack.split("\n").slice(0, 3).join(" ")); }
  await w.ende();

  for (const [name, deck, tun] of [["20 ohne Sammlung", OHNE, async (o) => {
    await o.gleich("kein Knoten", `D().querySelectorAll('.ts-sp-werte,.ts-da,[data-k=werte]:not(:disabled),[data-k=ergebnis]:not(:disabled)').length + D("S").querySelectorAll(".ts-da,.ts-nurlaut").length`, 0);
    await o.gleich("kein Eintrag unter Mehr", `(taste("A", ","), [].some.call(D().querySelectorAll("#ts-sp-blatt button"), function (b) { return /Werte|iPad/.test(b.textContent); }))`, false);
  }], ["21 am Pult ausgeblendet", AUS, async (o) => {
    await o.gleich("kein Knopf", `!!knopf("Werte") || !!knopf("Ergebnis")`, false);
    await o.ev(`tipp(zellen("w", 0, 0), "mouse")`);
    await o.bleibt("und ein Tippen oeffnet nichts", `!!blatt()`, false, 300);
    await o.ev(`T().setze("w", { roh: { a: "3" } }); T().zeige("w")`);
    await o.gleich("gezeichnet wird", `daten("w", "tab", "S").querySelector(".ts-da").textContent.indexOf("3") >= 0`, true);
    await o.ev(`frames.A.typstage.pult.modul("values", true)`);
    await o.gleich("eingeblendet", `!!knopf("Werte")`, true);
    await o.ev(`tipp(zellen("w", 0, 0), "mouse")`);
    await o.gleich("dann schon", `!!blatt()`, true);
    await o.gleich("ohne die App sind iPads und QR-Code blass", `["w-tippen", "w-ipads", "w-qr", "w-details"].map(function (k) { return blatt().querySelector("[data-k=" + k + "]").disabled ? 0 : 1; }).join("")`, "1001");
  }]]) {
    if (!meins(name)) continue;
    const o = await weiche({ name: "sammlung-" + parseInt(name, 10), deck, helfer: HELFER, browser: arg("--browser") });
    try { await o.faelle(name, 1, () => tun(o)); } finally { await o.ende(); }
    w.klagen.push(...o.klagen);
  }
  urteil("Werte der Klasse", w.klagen, "gut");
})();
