// =============================================================================
// pruefe-pult-ruhe.js — am Pult bewegt sich nichts
// =============================================================================
// Aufruf:  node .github/scripts/pruefe-pult-ruhe.js [--browser <pfad>] [--stueck <name>] [teil eines Namens]
//
// Am Stueck dauert sie an die zehn Minuten. Ihre Stuecke haengen nicht voneinander
// ab und laufen nebeneinander; zusammen sind sie dasselbe wie der Aufruf ohne:
//   de, en, fr   jeder Zustand in dieser Sprache
//   ohne         das Werteblatt ohne die Mac-App, in allen drei Sprachen
//   griffe       alles mit Beruehrungen, Tastatur und Zwischengroessen
//   lang         viele Folien, viele Schritte: der Folienzaehler
// Wo ein Knopf stehen muss, sagt fuer alle dieselbe Datei, decklauf/ruhe.json;
// nach einer gewollten neuen Anordnung schreibt `--plaetze` sie aus `de` neu.
//
// Jeder Knopf hat einen Platz, der nur von der Fenstergröße abhängt. Geprüft in
// zehn Größen, drei Sprachen, der Schrift des Systems und der breiten von Linux,
// in allen Zuständen: Leiste, Kopf, Bildzeile, Notizkopf, Folie, Blatt und sein
// `×` stehen je Größe an EINER Stelle; alles ist zu treffen, groß genug und
// ganz zu lesen. Dazu echte Berührungen, Griffzahl, Doppeltipp, Nachfrage,
// Zwischengrößen, ein liegender Finger, Bildschirmtastatur und App-Form.
//
// Jeder Fall war einmal rot, mit absichtlich falscher Laufzeit:
//   nichts bewegt sich   ein blasser Knopf der Folienreihe mit `display:none`
//   Berührungen          Farbplätze bei offenem Blatt um 6 px verschoben
//   Griffzahl            „Neu“ öffnet nur die Tafelliste
//   Doppeltipp           Sperre von 400 ms entfernt
//   Nachfrage            schließt sich nach 3 s
//   Zwischengrößen       Plan am Handy 30 px zu tief
//   liegender Finger     „Weiter“ bei jeder Änderung neu gebaut; das Zahlenfeld
//                        bei jedem Wert, der von einem iPad kommt
//   leeres Blatt         „Lücken einzeln“ baute nichts (zwei Funktionen gleichen Namens)
//   Werteblatt           Fuß 6 px höher, sobald das Zahlenfeld offen ist; Satz
//                        auf eine Zeile geklemmt; „iPads sammeln“ ohne Sperre
//   Folienzähler         darf umbrechen wie vorher
//   Tastatur, App-Form   Höhe des Fensters ungeprüft übernommen
// =============================================================================
const fs = require("fs"), path = require("path");
const { weiche, urteil, schlaf, WURZEL } = require("./decklauf/weiche.js");
const { SAMMELAPP } = require("./decklauf/sammelapp.js");

const deck = sprache => `#import "@preview/typstage:0.7.0": *
#set text(lang: "${sprache}")
#show: presentation.with(title: [Zufall])
#let ziel = collection("Würfel", fields: range(1, 7), groups: 7, total: 80)
#let viel = collection("Runde", fields: range(1, 11), groups: 12)
#let hand = collection("Handzeichen", fields: ("ja", "nein", "weiß nicht"))
#let ohm = collection("Ohm", multiple: true, fields: (number-field("I", unit: [A], min: 0, axis: (0, 1)), number-field("U", unit: [V], min: 0, axis: (0, 12))))

== Zufall
#speaker-note[
  / 1: Alle Gruppen würfeln achtzig Mal und schreiben auf.
  / 2: Vergleichen: Warum sind die Säulen nicht gleich hoch?
]
Wir würfeln. #anim[Gleich] #anim[wahrscheinlich]?
#solution[
  / 1: Jede Zahl hat die Chance $1/6$.
  / 2: Schwankungen sind normal.
]
== Feld
#textbox("feld", height: 4cm)
== Lücken
#speaker-note[Erst raten lassen.]
Ein #gap("a")[Sechstel] ist #gap("b")[weniger] als ein #gap("c")[Viertel].
== Film
#video("film.mp4", width: 400pt, height: 220pt)
== Würfel
#class-clock(5)
#side-by-side(data-table(ziel), bar-chart(ziel, percent: true))
== Tabelle
#speaker-note[
  Zeichne die Tabelle ab.
  #table(columns: 4, [x], [1], [2], [3], [y], [2], [4], [6])
]
Text
== Zwei
#side-by-side(data-table(viel), data-table(hand))
== Paare
#side-by-side(data-table(ohm, rows: 6), scatter-chart(ohm, fit: "linear", height: 250pt))
`;

// Ein langes Deck: zweistellige Folien, zweistellige Schritte.
const LANG = sprache => `#import "@preview/typstage:0.7.0": *
#set text(lang: "${sprache}")
#show: presentation.with(title: [Lang])
#for i in range(2, 33) [
  == Folie #i
  #speaker-note[Kurz.]
  #if i in (27, 28, 32) { for j in range(11) [#anim[#j]] } else [Text]
]
`;

// Die Größen und, was der Plan zusagt: Kopf, Folie, Bildzeile, Notiz, Blatt,
// Leiste, erste Farbe, Lücke, Zurück, Stift, Weiter, je `x,y,b,h`.
const SOLL = `
375x667 | 12,2,351,46 | 13,50,350,197 | 12,247,351,48 | 12,299,351,188 | 6,50,363,498 | 0,495,375,172 | 12,499,44,48 | 6,549,90,52 | 6,603,51,60 | 57,603,59,60 | 295,603,74,60
390x844 | 12,2,366,46 | 12,50,366,206 | 12,256,366,48 | 12,308,366,356 | 6,50,378,675 | 0,672,390,172 | 19,676,44,48 | 6,726,94,52 | 6,780,53,60 | 59,780,62,60 | 307,780,77,60
424x790 | 12,2,400,46 | 12,50,400,225 | 12,275,400,48 | 12,327,400,283 | 6,50,412,621 | 0,618,424,172 | 36,622,44,48 | 6,672,103,52 | 6,726,57,60 | 63,726,67,60 | 334,726,84,60
844x390 | 8,0,828,44 | 8,44,418,235 | 434,44,402,48 | 434,94,402,185 | 8,44,828,236 | 0,282,844,108 | 8,286,44,48 | 376,286,115,48 | 8,338,84,50 | 205,338,92,50 | 686,338,150,50
768x1024 | 12,4,744,48 | 12,56,744,419 | 12,477,744,48 | 12,529,484,347 | 12,529,744,347 | 12,884,744,128 | 18,890,44,48 | 398,890,88,48 | 18,944,110,62 | 177,944,86,62 | 570,944,180,62
820x1180 | 12,4,796,48 | 12,56,796,448 | 12,506,796,48 | 12,558,517,474 | 12,558,796,474 | 12,1040,796,128 | 18,1046,44,48 | 450,1046,88,48 | 18,1100,110,62 | 203,1100,86,62 | 622,1100,180,62
1024x768 | 12,4,1000,48 | 12,56,600,338 | 12,396,600,48 | 622,56,390,564 | 622,56,390,564 | 12,628,1000,128 | 18,634,44,48 | 654,634,88,48 | 18,688,110,62 | 305,688,86,62 | 826,688,180,62
1180x728 | 12,4,1156,48 | 12,56,694,390 | 12,448,694,48 | 716,56,452,580 | 716,56,452,580 | 12,644,1156,72 | 355,656,44,48 | 742,650,72,60 | 18,650,70,60 | 92,650,62,60 | 1038,650,124,60
1180x820 | 12,4,1156,48 | 12,56,694,390 | 12,448,694,48 | 716,56,452,672 | 716,56,452,672 | 12,736,1156,72 | 355,748,44,48 | 742,742,72,60 | 18,742,70,60 | 92,742,62,60 | 1038,742,124,60
1440x900 | 12,4,1416,48 | 12,56,850,478 | 12,536,850,48 | 872,56,556,752 | 872,56,556,752 | 12,816,1416,72 | 459,828,44,48 | 884,822,88,60 | 18,822,92,60 | 114,822,78,60 | 1252,822,170,60
`.trim().split("\n").map(z => z.split(" | "));
const NAMEN = ["KOPF", "FOLIE", "ZEILE", "NOTIZ", "BLATT", "LEISTE", "f0", "luecke", "zurueck", "stift", "weiter"];
const GROESSEN = SOLL.map(z => z[0]);
const ZWISCHEN = ["360x640", "700x900", "767x700", "900x920", "1000x540", "1159x1160", "1160x1500",
  "1200x530", "1440x600", "1920x1080", "932x430", "667x375"];

const HELFER = `
function D() { return frames.A.document; }
function q(s) { return D().querySelector(s); }
function qa(s) { return [].slice.call(D().querySelectorAll(s)); }
function k(id) { return q('[data-k="' + id + '"]'); }
function kl(id) { k(id).click(); }
function pult() { return frames.A.typstage.pult; }
function offen() { var b = q("#ts-sp-blatt"); return b.hidden ? "" : b.dataset.name; }
function ist(id) { return k(id).getAttribute("aria-pressed"); }
function sicht(e) { var r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0 && frames.A.getComputedStyle(e).visibility !== "hidden"; }
function kasten(e) { var r = e.getBoundingClientRect(); return [r.left, r.top, r.width, r.height].map(function (x) { return Math.round(x * 2) / 2; }).join(); }
function bereiche() { return { KOPF: q(".ts-sp-kopf"), KLASSE: q(".ts-kl-schild"), BEAMER: q(".ts-sp-saal"), ZEIT: q(".ts-sp-kopfzeit"),
  FOLIE: q("#ts-stage"), ZEILE: q(".ts-sp-zeile"), NOTIZ: q(".ts-sp-notizkasten"), LEISTE: q(".ts-sp-leiste"), BLATT: q("#ts-sp-blatt"), ZU: q(".ts-sp-blattzu") }; }
// Wo alles steht. Knoepfe, die gerade nicht da sind, fehlen; die der drei Reihen
// und des Kopfs muessen da sein (\`muss\`).
function plaetze() {
  var o = {}, b = bereiche();
  Object.keys(b).forEach(function (n) { if (b[n] && sicht(b[n]) && !(n === "NOTIZ" && b[n].hasAttribute("data-gross"))) o[n] = kasten(b[n]); });
  qa(".ts-sp-fk").forEach(function (e) { if (sicht(e)) o[e.dataset.k] = kasten(e); });
  return o;
}
// Was an der Ansicht nicht stimmt.
function mangel(eng) {
  var W = frames.A.innerWidth, H = frames.A.innerHeight, l = [], blatt = q("#ts-sp-blatt"), leib = q(".ts-sp-blattleib");
  function sag(e, t) { l.push((e.dataset && (e.dataset.k || e.dataset.t) || e.className || e.tagName) + " " + t); }
  function texte(e) {
    var g = D().createTreeWalker(e, 4), n, r = D().createRange(), kr = e.getBoundingClientRect(), aus = 0;
    while ((n = g.nextNode())) {
      if (!n.data.trim() || !sicht(n.parentNode)) continue;
      r.selectNodeContents(n);
      [].forEach.call(r.getClientRects(), function (t) {
        if (t.width && (t.left < kr.left - 1 || t.right > kr.right + 1 || t.top < kr.top - 3 || t.bottom > kr.bottom + 3)) aus = Math.max(aus, Math.ceil(Math.max(kr.left - t.left, t.right - kr.right, kr.top - t.top, t.bottom - kr.bottom)));
      });
      var p = n.parentNode;
      if (p.scrollWidth > p.clientWidth + 1 && p.clientWidth && frames.A.getComputedStyle(p).overflowX !== "visible") sag(e, "gekuerzt: " + n.data.trim());
    }
    if (aus && !eng) sag(e, "Text ragt " + aus + " px hinaus: " + e.textContent.trim());
  }
  qa(".ts-sp-fk, #ts-speaker .ts-kl-schild, #ts-speaker .ts-sp-saal, .ts-sp-blattzu").forEach(function (e) {
    if (!sicht(e)) return;
    var r = e.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2;
    if (r.width < 43.5 || r.height < 43.5) sag(e, "nur " + kasten(e));
    if (r.left < -.5 || r.top < -.5 || r.right > W + .5 || r.bottom > H + .5) sag(e, "ausserhalb " + kasten(e));
    var o = D().elementFromPoint(x, y), reihe = e.closest(".ts-sp-leiste,#ts-sp-blatt");
    var zugedeckt = !blatt.hidden && blatt.contains(o) || o && o.closest && o.closest(".ts-sp-notizkasten[data-gross]");
    // Am Handy liegt das Blatt bis zur Folienreihe, also auf den Farben.
    if (reihe && !blatt.hidden && q("#ts-speaker").dataset.form === "handy" && e.closest(".ts-sp-leiste") && y < k("luecke").getBoundingClientRect().top) reihe = null;
    if ((!o || !e.contains(o)) && (reihe || !zugedeckt)) sag(e, "verdeckt von " + (o && (o.className || o.id || o.tagName)));
    texte(e);
  });
  if (!blatt.hidden) {
    if (![].some.call(blatt.querySelectorAll(".ts-sp-blattleib button,.ts-sp-blattleib input,.ts-sp-blattleib span,.ts-sp-nachfrage button"), sicht)) l.push("Blatt " + blatt.dataset.name + " ist leer");
    if (leib.scrollWidth > leib.clientWidth + 1) l.push("Blatt " + blatt.dataset.name + " zu breit um " + (leib.scrollWidth - leib.clientWidth));
    // Der Satz im Werteblatt hat Platz fuer zwei Zeilen, mehr darf er nicht brauchen.
    var satz = blatt.querySelector(".ts-sp-wsatz");
    if (satz && sicht(satz) && satz.scrollHeight > satz.clientHeight + 1) l.push("Satz zu lang: " + satz.textContent);
    var letzte = blatt.querySelector(".ts-sp-werte > .ts-sp-wfuss");
    if (letzte && sicht(letzte)) qa(".ts-sp-wliste,.ts-sp-wrechts,.ts-sp-wdet").forEach(function (e) {
      if (!sicht(e)) return;
      var a = e.getBoundingClientRect(), f = letzte.getBoundingClientRect();
      if (Math.min(a.right, f.right) - Math.max(a.left, f.left) > 1 && Math.min(a.bottom, f.bottom) - Math.max(a.top, f.top) > 1) l.push(e.className + " liegt auf dem Fuss");
    });
    // Zahlen, Tasten und was darueber steht: ganz im Blatt, nicht darunter abgeschnitten.
    qa(".ts-sp-wpad button").forEach(function (e) {
      if (!sicht(e)) return;
      var r = e.getBoundingClientRect(), o = D().elementFromPoint(r.left + r.width / 2, r.bottom - 3);
      if (!o || !e.contains(o)) sag(e, "unten verdeckt");
    });
    [].forEach.call(blatt.querySelectorAll("button,input"), function (e) {
      if (!sicht(e)) return;
      if (e.type === "color") e = e.closest("label") || e;
      var r = e.getBoundingClientRect();
      if (e.type !== "range" && (r.width < (eng ? 30 : 39.5) || r.height < 43.5)) sag(e, "im Blatt nur " + kasten(e));
      if (e.tagName === "BUTTON") texte(e);
    });
  }
  var g = D().createTreeWalker(D().body, 4), n;
  while ((n = g.nextNode())) {
    var p = n.parentNode;
    if (!n.data.trim() || !p.closest("#ts-speaker,#ts-sp-blatt") || p.closest("#ts-stage,.ts-sp-vorbild,.ts-sp-tafelbild,.ts-sp-wbild,.ts-sp-bild,svg,sup,sub,math,script,style") || !sicht(p)) continue;
    var s = parseFloat(frames.A.getComputedStyle(p).fontSize);
    if (s < 13.9) l.push("Schrift " + s + ": " + n.data.trim().slice(0, 30) + " in " + p.className);
  }
  return l.filter(function (x, i) { return l.indexOf(x) === i; });
}
function vergleich(a, b) { return Object.keys(b).filter(function (n) { return a[n] && a[n] !== b[n]; }).map(function (n) { return n + " " + a[n] + " statt vorher " + b[n]; }); }
function blattAuf() { pult().blatt("mehr"); }
// Die Schrift von Linux ist breiter; wo sie fehlt, ist es Verdana.
function schrift(breit) {
  var d = D(), s = d.getElementById("probe-schrift") || d.head.appendChild(Object.assign(d.createElement("style"), { id: "probe-schrift" }));
  s.textContent = breit ? '#ts-speaker,#ts-speaker *,#ts-sp-blatt,#ts-sp-blatt *{font-family:"DejaVu Sans",Verdana!important}' : "";
}
function ortVon(e) {
  if (typeof e === "string") e = q(e);
  if (!e || e.disabled || !sicht(e)) return null;
  if (e.closest(".ts-sp-blattleib")) e.scrollIntoView({ block: "nearest" });
  var r = e.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2, o = D().elementFromPoint(x, y);
  return o && e.contains(o) ? [x, y] : null;
}
function wt(t) { var b = q(/^w-/.test(t) ? "#ts-sp-blatt [data-k=" + t + "]" : '#ts-sp-blatt [data-t="' + t + '"]'); b.click(); }
function werte(n) { geh("A", n || 6, 1); if (offen() !== "werte") kl("werte"); }
function satz() { return q("#ts-sp-blatt .ts-sp-wsatz").textContent; }
function gefragt() { var f = q(".ts-sp-nachfrage"); return !!f && sicht(f); }
function dok(n) { return frames.S.typstage.pruef.klasse().dok.sammlungen[n] || { eintraege: {} }; }
function drei() { lage({ da: 5, belegt: [1, 2, 4, 5, 6] }); gib(1, 1, ["12", "14", "13", "14", "13", "14"]); gib(2, 1, ["13", "13", "13", "14", "13", "14"]); gib(4, 1, ["13", "13", "14", "13", "13", "13"]); }
function weg(n) { return frames.A.typstage.sammlung.leeren(n || "Würfel"); }
function csv(n, t) { werte(n); wt("w-details"); wt("csv:waehle"); setTimeout(dateiText, 100, t); }
function mitText(s, t) { return qa(s).filter(function (e) { return e.textContent.indexOf(t) >= 0 && sicht(e); })[0]; }
`;

// Jeder Zustand: Name, hinein, zurueck.
const ZU = `pult().blatt(false)`;
const ZUSTAENDE = [
  ["Start", ``, ``],
  ["Schritt", `geh("A", 2, 2)`, ``],
  ["Loesung", `geh("A", 2, 2); kl("loesung")`, `kl("loesung")`],
  ["zugedeckt", `kl("auge")`, `kl("auge")`],
  ["grosse Schrift", `for (var i = 0; i < 6; i++) kl("groesser")`, `for (var i = 0; i < 6; i++) kl("kleiner")`],
  ["grosse Notiz", `geh("A", 2, 2); if (sicht(k("gross"))) kl("gross")`, `if (ist("gross") === "true") kl("gross")`],
  ["ohne Stift", `kl("stift")`, `kl("stift")`],
  ["Radierer", `kl("radier")`, `kl("radier")`],
  ["schwarz", `kl("schwarz")`, `kl("schwarz")`],
  ["eingefroren", `taste("A", "e")`, `taste("A", "e")`],
  ["Luecken", `geh("A", 4, 1); kl("luecke")`, ``],
  ["Blatt Luecken", `geh("A", 4, 1); pult().blatt("luecken")`, ZU],
  ["Film", `geh("A", 5, 1)`, ``],
  ["Blatt Medien", `geh("A", 5, 1)`, ``, `kl("medien")`, ZU],
  ["Textfeld", `geh("A", 3, 1)`, ``, `q(".ts-textbox").click()`, `kl("ffertig")`],
  ["Folie mit Werten", `geh("A", 6, 1)`, ``],
  ["Blatt Werte", `geh("A", 6, 1); kl("werte")`, ZU],
  ["letzte Folie", `geh("A", 7, 1)`, ``],
  ["Mehr", `kl("mehr")`, ZU], ["Ansicht", `pult().blatt("ansicht")`, ZU], ["Tasten", `pult().blatt("tasten")`, ZU],
  ["Klasse", `q(".ts-kl-schild").click()`, ZU], ["PDF", `pult().blatt("pdf")`, ZU],
  ["Zeichnen", `kl("zeichnen")`, ZU], ["Uhr", `kl("uhr")`, ZU],
  ["Uhr laeuft", `kl("uhr"); qa(".ts-sp-dreier button")[2].click(); ${ZU}`, `kl("uhr"); qa(".ts-sp-dreier button")[0].click(); ${ZU}`],
  ["Tafel", `kl("tafel")`, `kl("tafel")`],
  ["Blatt Tafeln", `kl("tafel"); kl("tname")`, ZU + `; kl("tafel")`]
];
// Das Werteblatt, vom ersten Feld bis zum Ergebnis. Der Reihe nach: Es wird gesammelt.
const OFFEN = `${ZU}; weg()`;
const WERTE = [
  ["Werte eintippen", `werte(); wt("f:g:3:2"); wt("z:1")`, `wt("z:weg"); ${ZU}`],
  ["Werte, letzte Gruppe", `werte(); wt("f:g:7:5")`, ZU],
  ["Werte zu gross", `werte(); wt("f:g:3:2"); wt("z:9"); wt("z:9"); wt("z:ok")`, `wt("z:weg"); wt("z:weg"); ${ZU}`],
  ["Werte Details", `werte(); wt("w-details")`, ZU],
  ["iPads sammeln", `werte(); wt("w-ipads")`, ZU],
  ["drei Gruppen da", `werte(); drei()`, ZU],
  ["die am iPad angetippt", `werte(); wt("f:g:4:0")`, ZU],
  ["Details beim Sammeln", `werte(); wt("w-details")`, ZU],
  ["ohne QR-Code", `werte(); wt("w-qr")`, ZU],
  ["Tafel beim Sammeln", `kl("tafel"); kl("werte")`, `${ZU}; kl("tafel")`],
  ["Stand auf fremder Folie", `geh("A", 4, 1)`, ``],
  ["Ende fragt", `werte(); wt("w-ipads")`, ZU],
  ["Ergebnis fragt", `werte(); kl("ergebnis")`, ZU],
  ["ohne Netz", `werte(); lage({ warnung: "netz", adressen: [], qr: null })`, ZU],
  ["Adresse neu", `werte(); lage({ warnung: "umzug", da: 2 })`, ZU],
  ["Code bei schwarzem Beamer", `werte(); lage({ da: 2 }); wt("w-qr"); kl("schwarz")`, `kl("schwarz"); ${ZU}`],
  ["gezeigt", `werte(); kl("ergebnis"); q("[data-t=ja]").click()`, `kl("ergebnis"); ${OFFEN}`],
  ["zwoelf Gruppen, zehn Felder", `werte(8); wt("f:g:12:9")`, ZU],
  ["Handzeichen", `werte(8); wt("s:Handzeichen"); wt("f:e:0"); wt("z:p1")`, `${ZU}; weg("Handzeichen")`],
  ["Wertepaare", `werte(9); wt("neu"); wt("z:4"); wt("z:ok"); wt("z:9"); wt("z:ok")`, `${ZU}; weg("Ohm")`],
  ["Wertepaare, Details", `werte(9); wt("w-details")`, ZU],
  // Aus einer CSV-Datei: Der Satz im Kopf ist je Sprache einer von vielen, die Zeilen in Details stehen fest.
  ["CSV wird gelesen", `DATEI.name = "Messreihe Kondensator (Kopie 2).csv"; csv(9, "I;U\\n1;1\\n2;2\\n")`, ZU],
  ["CSV, andere Einheit", `csv(9, "I in mA;U\\n1;1\\n2;2\\n")`, ZU],
  ["CSV, Spalte fehlt", `csv(9, "I;x\\n1;1\\n2;2\\n")`, ZU],
  ["CSV, nicht lesbar", `csv(9, "I;U\\n" + "x;1\\n".repeat(200))`, ZU],
  ["CSV, viele Zeilen", `csv(9, "I;U\\n" + "1;1\\n".repeat(12000))`, ZU],
  ["CSV, Einheit und Verlust", `DATEI.zeit = 1758000000; csv(9, "I in mA;U in mV\\n" + "x;1\\n".repeat(200)); setTimeout(function () { DATEI.zeit = 0; }, 200)`, ZU],
  ["CSV, passt nicht", `DATEI.zeit = 1758000000; csv(8, "1;2;3\\n0,5;-1,5;2,5\\n"); setTimeout(function () { DATEI.zeit = 0; }, 200)`, ZU],
  ["CSV, Komma", `csv(9, "I,U\\n1,1,1\\n")`, ZU],
  ["CSV, Datei weg", `werte(9); wt("w-details"); dateiStoer("weg")`, ZU],
  ["CSV gesperrt, Tabelle", `werte(9); dateiStoer("rechte")`, ZU],
  ["CSV zu gross, eintippen", `werte(9); wt("neu"); dateiStoer("gross")`, ZU],
  ["CSV, iPads fragt", `werte(9); wt("w-ipads")`, ZU],
  ["CSV gezeigt", `csv(9, "I;U\\n1;1\\n2;2\\n"); setTimeout(kl, 150, "ergebnis")`, `kl("ergebnis"); ${ZU}`],
  ["CSV, andere Datei fragt", `csv(9, "I;U\\n1;1\\n2;2\\n"); DATEI.ordner = "b"; setTimeout(csv, 200, 9, "I;U\\n5;5\\n")`, ZU],
  ["CSV zu Ende", `werte(9); wt("w-details"); wt("csv:beende")`, ZU],
  ["CSV am iPad", `Object.defineProperty(frames.A.navigator, "maxTouchPoints", { value: 5, configurable: true }); werte(9); wt("w-details")`, `delete frames.A.navigator.maxTouchPoints; ${ZU}; weg("Ohm")`],
  ["CSV, keine Spalte passt", `csv(8, "x;y\\n1;1\\n")`, ZU],
  ["CSV, Gruppe fehlt", `csv(8, "Gruppe;1;2;3\\nEin langer Gruppenname;1;1;1\\n")`, `${ZU}; weg("Runde")`],
  ["CSV geleert", `werte(8); wt("w-details")`, ZU]
];
const OHNE = [["Werte ohne App", `werte()`, ZU], ["Werte ohne App, eintippen", `werte(); wt("w-tippen")`, ZU],
  ["Details ohne App", `werte(9); wt("w-details")`, ZU]];

(async () => {
  const args = process.argv.slice(2);
  const si = args.indexOf("--stueck"), stueck = si < 0 ? "" : args.splice(si, 2)[1];
  const pi = args.indexOf("--plaetze"), neu = pi >= 0 && !!args.splice(pi, 1);
  if (stueck && !/^(de|en|fr|ohne|griffe|lang)$/.test(stueck)) throw new Error("unbekanntes Stueck: " + stueck);
  const dran = n => neu ? n === "de" : !stueck || stueck === n;
  const bi = args.indexOf("--browser"), browser = bi < 0 ? undefined : args.splice(bi, 2)[1];
  const film = fs.readFileSync(path.join(WURZEL, "examples/demo.mp4")), klagen = [];

  async function lauf(sprache, tun, ohneApp, inhalt) {
    const w = await weiche({ name: "ruhe-" + sprache + (ohneApp ? "-ohne" : "") + (inhalt ? "-lang" : "") + (stueck && "-" + stueck), deck: (inhalt || deck)(sprache), helfer: ohneApp ? HELFER : SAMMELAPP + HELFER, ablage: !ohneApp,
      dateien: { "/film.mp4": ["video/mp4", film] }, browser, nur: args[0] });
    w.gr = async (g, warte) => {
      const [b, h] = g.split("x").map(Number);
      await w.b.ruf("Emulation.setDeviceMetricsOverride", { width: b, height: h, deviceScaleFactor: 1, mobile: false });
      await w.ev(`frames.A.frameElement.style.cssText = "position:fixed;left:0;top:0;border:0;z-index:9;width:${b}px;height:${h}px"; 1`);
      // Gelegt ist, wenn die Leiste unten und rechts am Rand steht.
      for (let i = 0; i < 40; i++) {
        await schlaf(25);
        if (await w.ev(`(function () { var r = q(".ts-sp-leiste").getBoundingClientRect(), d = frames.A.innerWidth - r.right;
          return frames.A.innerWidth === ${b} && frames.A.innerHeight === ${h} && d <= 12 && d >= 0 && Math.abs(frames.A.innerHeight - r.bottom - d) < 1; })()`)) break;
      }
      await schlaf(warte || 25);
    };
    const druck = w.druck = async (p, art) => w.b.ruf("Input.dispatchTouchEvent", { type: art, touchPoints: art === "touchEnd" ? [] : [{ x: p[0], y: p[1] }] });
    w.griffe = 0;
    // Ein Finger auf `was`: ein Name (`data-k`), ein Selektor oder ein Ausdruck.
    w.tipp = async (was, o = {}) => {
      const js = /^[a-z][a-z0-9-]*$/.test(was) ? `k("${was}")` : /^[.#[]/.test(was) ? `q(${JSON.stringify(was)})` : was;
      const p = await w.ev(`ortVon(${js})`);
      w.griffe++;
      if (!p) { w.klage((o.wo || "") + " nicht zu treffen: " + was); return; }
      for (let i = 0; i < (o.mal || 1); i++) { if (i) await schlaf(o.pause || 0); await druck(p, "touchStart"); await druck(p, "touchEnd"); }
      await schlaf(o.warte || 430);
      if (o.soll) {
        const weg = await w.ev(`vergleich(plaetze(), ${JSON.stringify(o.soll)})`);
        if (weg.length) w.klage(`${o.wo} nach „${was}“ gerueckt: ${weg.join("; ")}`);
      }
    };
    try { await tun(w); } finally { klagen.push(...w.klagen.map(x => sprache + (ohneApp ? " ohne App, " : ", ") + x)); await w.ende(); }
  }

  // ── Jeder Zustand in jeder Größe, Sprache und Schrift ──
  const TAFEL = path.join(__dirname, "decklauf/ruhe.json"), EINE = neu ? {} : JSON.parse(fs.readFileSync(TAFEL, "utf8"));
  for (const z of SOLL) for (const n of NAMEN) {
    // Bilder dürfen gerundet um 1 px abweichen, Knöpfe nicht.
    const a = EINE[z[0]] && EINE[z[0]][n], e = z[NAMEN.indexOf(n) + 1].split(",").map(Number), frei = /^[A-Z]/.test(n) ? 2 : 0;
    if (!neu && (!a || a.split(",").some((x, i) => Math.abs(x - e[i]) > frei))) klagen.push(`decklauf/ruhe.json, ${z[0]}: ${n} bei ${a}, zugesagt ${e}`);
  }
  async function alle(w, breit, zustaende) {
    for (const [name, vor, zurueck, je, jeZurueck] of zustaende) {
      await w.ev(`geh("A", 2, 1); 1`);
      await w.ev(`${vor || 0}; 1`);
      await schlaf(200);
      for (const g of GROESSEN) {
        await w.gr(g);
        if (je) { await w.ev(je + "; 1"); await schlaf(120); }
        const wo = `${name}, ${g}${breit ? ", breite Schrift" : ""}`;
        const r = await w.ev(`({ p: plaetze(), m: mangel(false) })`);
        const eine = EINE[g] = EINE[g] || {};
        for (const n in r.p) {
          if (neu && !eine[n]) eine[n] = r.p[n];
          if (eine[n] !== r.p[n]) w.klage(`${wo}: ${n} steht bei ${r.p[n]}, sonst ${eine[n]}`);
        }
        for (const n of ["KOPF", "KLASSE", "BEAMER", "ZEIT", "FOLIE", "LEISTE", "zurueck", "stift", "tafel", "schwarz", "mehr", "weiter",
          "f0", "f1", "f2", "f3", "marker", "radier", "undo", "zeichnen", "luecke", "werte", "ergebnis", "uhr"]) {
          if (!r.p[n]) w.klage(`${wo}: ${n} fehlt`);
        }
        for (const m of r.m) w.klage(`${wo}: ${m}`);
        if (jeZurueck) { await w.ev(jeZurueck + "; 1"); await schlaf(60); }
      }
      await w.ev(`${zurueck || 0}; 1`);
      await schlaf(120);
      if (await w.ev(`offen()`)) w.klage(`${name}: ein Blatt blieb offen`);
    }
  }

  // Erst die Schrift des Systems, dann die breite.
  function beide(zustaende) {
    return async w => { await alle(w, false, zustaende); await w.ev(`schrift(true)`); await alle(w, true, zustaende); await w.ev(`schrift(false)`); };
  }

  if (dran("griffe")) await lauf("de", async w => {
    // ── Echte Berührungen; nach jedem Griff steht alles, wo es stand ──
    await w.b.ruf("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
    let erforscht = false;
    const mitschrift = () => w.ev(`window.PROTO = []; (function () {
      var W = frames.A, F = W.document;
      if (W.mitschrift) return; W.mitschrift = 1;
      ["touchstart", "touchmove", "touchend", "touchcancel", "pointerdown", "pointerup", "pointercancel", "mousedown", "mouseup", "click", "contextmenu", "scroll"].forEach(function (n) {
        W.addEventListener(n, function (e) {
          var z = e.target.closest && e.target.closest("[data-k],[id]"), wo = z ? z.dataset.k || "#" + z.id : e.target.nodeName;
          PROTO.push(n + " " + wo + " " + Math.round(e.timeStamp) + (n === "click" ? " x" + e.detail + (e.isTrusted ? "" : " unecht") : "") + (k("undo").disabled ? " (blass)" : ""));
          if (n === "click") setTimeout(function () { PROTO.push("danach " + (e.defaultPrevented ? "verhindert, " : "") + (k("undo").disabled ? "blass" : "noch zu druecken")); }, 0);
        }, true);
      });
    })(); 1`);
    // Woran liegt es? Derselbe Tipp noch einmal, spaeter, nach einem Strich, der ruhig endet,
    // und laenger gehalten; dazu ein anderer Knopf gleich nach dem Strich. Nur Auskunft: Rot ist der Fall schon.
    const erforschen = async (g, pt) => {
      const aus = [(await w.b.ruf("Browser.getVersion", {})).result.product];
      const strich = async ruhig => {
        await w.druck(pt(0), "touchStart");
        for (let i = 1; i < 5; i++) await w.druck(pt(i), "touchMove");
        if (ruhig) { await schlaf(300); await w.druck(pt(4), "touchMove"); }
        await w.druck(pt(4), "touchEnd");
      };
      const versuch = async (name, was, vor, halten) => {
        await vor(); await mitschrift();
        const p = await w.ev(`ortVon(k("${was}"))`), t = Date.now();
        if (!p) { aus.push(name + ": nicht zu treffen"); return; }
        await w.druck(p, "touchStart"); const ab = Date.now() - t; await schlaf(halten || 0); await w.druck(p, "touchEnd"); const zu = Date.now() - t;
        await schlaf(600);
        aus.push(`${name}: ${await w.ev(`k("undo").disabled ? "leer" : "Strich da"`)}, Druck ${ab} ms, los ${zu} ms, ${await w.ev(`PROTO.join(" | ")`)}`);
        for (let i = 0; i < 9 && !await w.ev(`k("undo").disabled`); i++) { await w.ev(`kl("undo"); 1`); await schlaf(100); }
      };
      await versuch("noch einmal", "undo", async () => {});
      await versuch("200 ms danach", "undo", async () => { await strich(); await schlaf(200); });
      await versuch("2 s danach", "undo", async () => { await strich(); await schlaf(2000); });
      await versuch("ruhiges Ende", "undo", async () => { await strich(true); await schlaf(200); });
      await versuch("60 ms gehalten", "undo", async () => { await strich(); await schlaf(200); }, 60);
      await versuch("Blau statt Rueckgaengig", "f2", async () => { await strich(); await schlaf(200); });
      await w.ev(`kl("f1"); 1`);
      for (const a of aus) w.klage(`${g} Auskunft, ${a}`);
    };
    await w.faelle("Beruehrungen", 1, async () => {
      for (const g of GROESSEN) {
        await w.gr(g, 250);
        await w.ev(`geh("A", 2, 1); 1`); await schlaf(250);
        const o = { wo: g, soll: await w.ev(`plaetze()`) }, tipp = (was, m) => w.tipp(was, { ...o, ...m });
        await tipp("weiter"); await w.gleich(g + " Weiter", `ort("A")`, "2.2");
        await tipp("zurueck"); await w.gleich(g + " Zurück", `ort("A")`, "2.1");
        await tipp("f1"); await w.gleich(g + " Rot", `ist("f1") + ist("stift")`, "truetrue");
        const b = await w.ev(`(function () { var r = q("#ts-stage").getBoundingClientRect(); return [r.left, r.top, r.width, r.height]; })()`);
        const pt = i => [b[0] + b[2] * (.3 + i * .08), b[1] + b[3] * .6];
        await w.druck(pt(0), "touchStart");
        for (let i = 1; i < 5; i++) await w.druck(pt(i), "touchMove");
        await w.druck(pt(4), "touchEnd"); await schlaf(200);
        await w.gleich(g + " ein Fingerzug malt", `k("undo").disabled`, false);
        // Auf dem Läufer blieb hier einmal ein Strich liegen (Lauf zu 78e9e1c). Dann sagt
        // der Test, welcher in welchem Fenster, und die nächste Größe beginnt wieder leer.
        const striche = () => w.ev(`JSON.stringify(["A", "S"].map(function (f) { var d = frames[f].typstage.pruef.klasse().dok;
          return f + " " + d.striche.map(function (s) { return s.i + " " + s.an + " " + s.p.length; }).join(", ") + " / weg " + d.geloescht.slice(-3).join(", "); }))`);
        const vorher = await striche();
        // Auf dem Laeufer nahm dieser Tipp dreimal in jeder Groesse nichts zurueck, am Mac nie.
        // Das Protokoll sagt dann, ob der Klick ausblieb oder ankam und nichts tat.
        // `mouseup` ohne `click` heisst: angekommen, aber von der Laufzeit geschluckt oder der Knopf war blass.
        await mitschrift();
        await tipp("undo");
        if (!await w.gleich(g + " Rückgängig", `k("undo").disabled`, true)) {
          w.klage(`${g} Striche vor dem Griff ${vorher}, danach ${await striche()}`);
          w.klage(`${g} Ereignisse nach dem Strich: ${await w.ev(`PROTO.join(" | ")`)}`);
          if (!erforscht) { erforscht = true; await erforschen(g, pt); }
          for (let i = 0; i < 9 && !await w.ev(`k("undo").disabled`); i++) { await w.ev(`kl("undo"); 1`); await schlaf(100); }
        }
        await tipp("radier"); await w.gleich(g + " Radierer", `ist("radier") + ist("stift")`, "truefalse");
        await tipp("stift"); await tipp("f0");
        for (const n of ["mehr", "zeichnen", "uhr"]) {
          if (n === "zeichnen" && g.length < 8 && g !== "844x390") await tipp(".ts-sp-blattzu");
          await tipp(n); await w.gleich(g + " Blatt " + n, `offen() + ist("${n}")`, n + "true");
          await tipp("weiter"); await tipp("zurueck");
          await w.gleich(g + " Blättern lässt das Blatt", `offen()`, n);
        }
        await tipp(".ts-sp-blattzu"); await w.gleich(g + " Blatt zu", `offen()`, "");
        await tipp(".ts-kl-schild"); await w.gleich(g + " Klasse", `offen()`, "klasse"); await tipp(".ts-sp-blattzu");
        await tipp("tafel"); await w.gleich(g + " Tafel", `ist("tafel") + "|" + k("tname").innerText.replace(/\\s+/g, " ").trim()`, "true|Tafel 1 von 1 zu Folie 2");
        await tipp("papier"); await w.gleich(g + " Papier", `offen()`, "tafeln"); await tipp(".ts-sp-blattzu");
        await tipp("tafel"); await w.gleich(g + " Tafel zu", `ist("tafel")`, "false");
        await tipp("schwarz"); await w.gleich(g + " schwarz", `ist("schwarz")`, "true"); await tipp("schwarz");
        await tipp("loesung"); await w.gleich(g + " Lösung", `ist("loesung")`, "true"); await tipp("loesung");
        await tipp("auge"); await tipp("auge");
      }
    });

    // ── So viele Griffe, nicht mehr ──
    await w.faelle("Griffzahl", 1, async () => {
      const zahl = async (was, n, tun, js, soll) => {
        w.griffe = 0; await tun(); await w.gleich(was, js, soll);
        if (w.griffe !== n) w.klage(`${was}: ${w.griffe} Griffe statt ${n}`);
        await w.ev(`pult().blatt(false); 1`); await schlaf(450);
      };
      await w.gr("390x844", 250);
      await w.ev(`geh("A", 4, 1); 1`); await schlaf(250);
      await zahl("Lücke", 1, () => w.tipp("luecke"), `k("luecke").textContent.slice(0, 3)`, "1/3");
      await w.ev(`geh("A", 2, 1); 1`); await schlaf(250);
      await zahl("Uhr", 2, async () => { await w.tipp("uhr"); await w.tipp(`qa(".ts-sp-dreier button")[2]`); }, `/\\d:\\d\\d/.test(k("uhr").textContent)`, true);
      await w.tipp("uhr"); await w.tipp(`qa(".ts-sp-dreier button")[0]`); await w.tipp(".ts-sp-blattzu");
      await w.tipp("tafel");
      await zahl("Papier", 2, async () => { await w.tipp("papier"); await w.tipp(`qa("#ts-sp-blatt .ts-sp-seg button")[1]`); },
        `Object.values(frames.A.typstage.pruef.stand().tafeln || {}).length >= 0 && k("papier").dataset.zeichen`, "linien");
      // Eine leere Tafel bekommt keine zweite; ein Strich genuegt.
      const b = await w.ev(`(function () { var r = q("#ts-stage").getBoundingClientRect(); return [r.left, r.top, r.width, r.height]; })()`);
      await w.druck([b[0] + 60, b[1] + 60], "touchStart"); await w.druck([b[0] + 120, b[1] + 90], "touchMove"); await w.druck([b[0] + 160, b[1] + 90], "touchMove"); await w.druck([0, 0], "touchEnd");
      await w.gleich("Neu ist frei", `k("neu").disabled`, false);
      await zahl("neue Tafel", 1, () => w.tipp("neu"), `k("tname").innerText.replace(/\\s+/g, " ").trim()`, "Tafel 2 von 2 zu Folie 2");
    });

    await w.faelle("Griffzahl Werte", 1, async () => {
      const zahl = async (was, n, tun, js, soll) => {
        w.griffe = 0; await tun(); await w.gleich(was, js, soll);
        if (w.griffe !== n) w.klage(`${was}: ${w.griffe} Griffe statt ${n}`);
        await w.ev(`pult().blatt(false); 1`); await schlaf(450);
      };
      const N = `["12", "14", "13", "14", "13", "14"]`;
      for (const g of ["390x844", "844x390", "1180x820"]) {
        await w.gr(g, 250); await w.ev(`geh("A", 6, 1); 1`); await schlaf(300);
        await zahl(g + " eine Gruppe", 20, async () => {
          await w.tipp("werte"); await w.tipp("w-tippen");
          for (const z of ["12", "14", "13", "14", "13", "14"]) for (const t of [z[0], z[1], "ok"]) await w.tipp(`[data-t="z:${t}"]`, { warte: 60, wo: g });
        }, `JSON.stringify((dok("Würfel").eintraege["g:1"] || {}).roh)`, `{"1":"12","2":"14","3":"13","4":"14","5":"13","6":"14"}`);
        await zahl(g + " QR-Code", 2, async () => { await w.tipp("werte"); await w.tipp("w-ipads"); }, `!!D().getElementById("ts-einladung") && !!frames.S.document.getElementById("ts-einladung")`, true);
        await zahl(g + " Ergebnis, es fehlen welche", 2, async () => { await w.tipp("ergebnis"); await w.tipp(".ts-sp-nachfrage [data-t=ja]"); }, `dok("Würfel").gezeigt + dok("Würfel").phase`, "truefertig");
        await zahl(g + " verdecken", 1, () => w.tipp("ergebnis"), `dok("Würfel").gezeigt`, false);
        await w.ev(`["2", "3", "4", "5", "6", "7"].forEach(function (g) { var r = {}; ${N}.forEach(function (x, i) { r[i + 1] = x; }); frames.A.typstage.sammlung.setze("Würfel", { g: g, roh: r }); }); 1`); await schlaf(200);
        await zahl(g + " Ergebnis, alle da", 1, () => w.tipp("ergebnis"), `dok("Würfel").gezeigt`, true);
        await w.ev(`weg(); 1`); await schlaf(200);
      }
    });

    // ── Zweimal schnell getippt ist einmal ──
    await w.faelle("Doppeltipp", 1, async () => {
      for (const g of ["390x844", "820x1180", "1180x820"]) {
        await w.gr(g, 250);
        for (const [was, blatt] of [["mehr", "mehr"], ["uhr", "uhr"], ["zeichnen", "zeichnen"], [".ts-kl-schild", "klasse"]]) {
          await w.tipp(was, { mal: 2, wo: g }); await w.gleich(`${g} ${was} zweimal`, `offen()`, blatt, 400);
          await w.ev(`pult().blatt(false); 1`); await schlaf(450);
        }
        // Eine Zeile in „Mehr“ öffnet ein Blatt: Der zweite Tipp trifft nichts darin.
        await w.tipp("mehr"); await w.tipp(`mitText(".ts-sp-zl", "Ansicht")`, { mal: 2, wo: g });
        await w.gleich(g + " Ansicht, nichts verstellt", `offen() + (pult().stand().visible.length === pult().stand().available.length)`, "ansichttrue", 400);
        await w.tipp(".ts-sp-blattzu", { mal: 2, wo: g });
        await w.gleich(g + " × zweimal", `offen()`, "", 400);
        await w.ev(`geh("A", 5, 1); 1`); await schlaf(300);
        await w.tipp("medien", { mal: 2, wo: g }); await w.gleich(g + " Medien zweimal", `offen()`, "medien", 400);
        await w.ev(`pult().blatt(false); geh("A", 6, 1); 1`); await schlaf(450);
        await w.tipp("werte", { mal: 2, wo: g }); await w.gleich(g + " Werte zweimal", `offen()`, "werte", 400);
        // Zwei Tipps im Abstand eines Doppeltipps: gestartet, und noch nicht nach dem Ende gefragt.
        for (const pause of [0, 180]) {
          await w.tipp("w-ipads", { mal: 2, pause, wo: g });
          await w.gleich(`${g} iPads sammeln zweimal, ${pause} ms`, `dok("Würfel").phase + gefragt() + APPS.offen`, "offenfalse1");
          await schlaf(300);
          await w.tipp("w-ipads", { mal: 2, pause, wo: g });
          await w.gleich(`${g} beenden zweimal, ${pause} ms: gefragt, nicht beendet`, `dok("Würfel").phase + gefragt()`, "offentrue");
          await w.tipp(".ts-sp-nachfrage [data-t=ja]", { mal: 2, pause, wo: g });
          await w.gleich(`${g} beendet`, `dok("Würfel").phase + gefragt() + offen() + APPS.offen`, "fertigfalsewerte0");
          await schlaf(300);
        }
        await w.tipp("w-details"); await w.ev(`frames.A.typstage.sammlung.setze("Würfel", { g: "1", roh: { 1: "5" } }); 1`); await schlaf(200);
        await w.tipp("[data-t=leeren]", { mal: 2, pause: 180, wo: g });
        await w.gleich(g + " Leeren zweimal: gefragt, nichts geleert", `gefragt() + Object.values(dok("Würfel").eintraege).filter(function (e) { return !e.weg; }).length`, 2);
        await w.ev(`weg(); 1`);
        await w.ev(`pult().blatt(false); geh("A", 2, 1); 1`); await schlaf(450);
        await w.tipp("tafel", { mal: 2, wo: g }); await w.gleich(g + " Tafel zweimal", `ist("tafel")`, "true", 400);
        await w.tipp("tname", { mal: 2, wo: g }); await w.gleich(g + " Tafeln zweimal", `offen()`, "tafeln", 400);
        await w.tipp(".ts-sp-blattzu"); await w.tipp("tafel");
        // Weiter zählt jeden Tipp.
        await w.tipp("weiter", { mal: 2, wo: g }); await w.gleich(g + " Weiter zweimal", `ort("A")`, "2.3");
        await w.ev(`geh("A", 2, 1); 1`);
      }
    });

    // ── Die Nachfrage steht, bis jemand antwortet ──
    await w.faelle("Nachfrage", 1, async () => {
      await w.gr("390x844", 250);
      const strich = `k("undo").disabled`;
      await w.tipp("tafel");
      const b = await w.ev(`(function () { var r = q("#ts-stage").getBoundingClientRect(); return [r.left, r.top]; })()`);
      await w.druck([b[0] + 60, b[1] + 60], "touchStart"); await w.druck([b[0] + 120, b[1] + 90], "touchMove"); await w.druck([b[0] + 160, b[1] + 90], "touchMove"); await w.druck([0, 0], "touchEnd");
      await w.gleich("ein Strich", strich, false);
      const vorher = await w.ev(`plaetze()`);
      await w.tipp("tname"); await w.tipp(`mitText(".ts-sp-zl", "Tafel löschen")`, { mal: 2 });
      await w.gleich("fragt, löscht nicht", `sicht(q(".ts-sp-nachfrage")) + "|" + k("tname").innerText.slice(0, 11)`, "true|Tafel 1 von");
      const satz = await w.ev(`q(".ts-sp-nachfrage").innerText`);
      await schlaf(15000);
      await w.gleich("nach 15 s unverändert", `q(".ts-sp-nachfrage").innerText`, satz, 0);
      await w.gleich("nichts gerueckt", `vergleich(plaetze(), ${JSON.stringify(vorher)}).join()`, "", 0);
      await w.tipp(`qa(".ts-sp-nachfrage button")[0]`);
      await w.gleich("Abbrechen ändert nichts", `sicht(q(".ts-sp-nachfrage")) + offen() + ${strich}`, "falsetafelnfalse");
      await w.tipp(`mitText(".ts-sp-zl", "Tafel löschen")`); await w.tipp(`.ts-sp-nachfrage [data-t="ja"]`);
      await w.gleich("gelöscht", `/Tafel 1 von 1/.test(k("tname").innerText) && !${strich}`, false);
    });

    await w.faelle("Zwischengroessen", 1, async () => {
      for (const g of ZWISCHEN) {
        await w.gr(g, 200);
        const eng = /^(360|667)x/.test(g);
        for (const [n, tun] of [["Start", `geh("A", 2, 2)`], ["Mehr", `kl("mehr")`], ["Uhr", `kl("uhr")`], ["Film", `${ZU}; geh("A", 5, 1)`],
          ["Tafel", `geh("A", 2, 1); kl("tafel")`], ["Tafeln", `kl("tname")`], ["Werte", `${ZU}; kl("tafel"); geh("A", 6, 1); kl("werte")`],
          ["Eintippen", `wt("f:g:7:0")`], ["Details", `wt("w-details")`]]) {
          await w.ev(tun + "; 1"); await schlaf(120);
          for (const m of await w.ev(`mangel(${eng})`)) w.klage(`${g} ${n}: ${m}`);
        }
        await w.ev(ZU + "; 1");
      }
    });

    // ── Kommt etwas an, waehrend ein Finger liegt, zaehlt der Tipp trotzdem ──
    await w.faelle("liegender Finger", 1, async () => {
      await w.gr("390x844", 250);
      await w.ev(`geh("A", 2, 1); 1`); await schlaf(250);
      for (const [was, js, soll] of [["weiter", `ort("A")`, "2.2"], ["uhr", `offen()`, "uhr"]]) {
        const p = await w.ev(`ortVon(k("${was}"))`);
        await w.ev(`window.liegt = k("${was}"); 1`);
        await w.druck(p, "touchStart");
        await w.ev(`taste("S", "5"); 1`); await schlaf(300);
        await w.ev(`taste("A", "e"); 1`); await schlaf(300);
        await w.druck(p, "touchEnd");
        await w.gleich("Tipp auf " + was, js, soll);
        // Chrome fände auch einen neu gebauten Knopf, Safari nicht: Es muss derselbe sein.
        await w.gleich(was + " ist noch derselbe Knopf", `window.liegt === k("${was}") && liegt.isConnected`, true, 0);
      }
    });

    await w.faelle("liegender Finger, ein Wert vom iPad", 1, async () => {
      for (const g of ["390x844", "1180x820"]) {
        await w.gr(g, 250);
        await w.ev(`werte(); wt("w-ipads"); 1`);
        await w.gleich(g + " es wird gesammelt", `dok("Würfel").phase`, "offen"); await schlaf(500);
        await w.ev(`frames.A.typstage.sammlung.karte(false); wt("f:g:7:0"); 1`); await schlaf(200);
        for (const [was, el, js, soll] of [["Ziffer", `q('[data-t="z:7"]')`, `q(".ts-sp-wfeld[data-an]").textContent`, "7"], ["Zelle", `q('[data-t="f:g:6:1"]')`, `q(".ts-sp-wfeld[data-an]").dataset.t`, "f:g:6:1"],
          ["Weiter", `k("weiter")`, `ort("A")`, "7.1"]]) {
          await w.ev(`${el}.scrollIntoView({ block: "nearest" }); 1`);
          const p = await w.ev(`ortVon(${el})`);
          if (!p) { w.klage(`${g} ${was}: nicht zu treffen`); continue; }
          await w.ev(`window.liegt = ${el}; 1`);
          await w.druck(p, "touchStart");
          await w.ev(`drei(); lage({ da: 6, belegt: [1, 2, 3, 4, 5, 6] }); 1`); await schlaf(300);
          await w.druck(p, "touchEnd");
          await w.gleich(`${g} Tipp auf ${was}`, js, soll);
          await w.gleich(`${g} ${was} ist noch derselbe Knopf`, `liegt === ${el} && liegt.isConnected`, true, 0);
          if (was === "Ziffer") await w.ev(`wt("z:weg"); 1`);
        }
        await w.gleich(g + " und die Werte sind da", `["g:1", "g:2", "g:4"].every(function (e) { return dok("Würfel").eintraege[e]; })`, true);
        await w.ev(`${ZU}; frames.A.typstage.sammlung.zeige("Würfel", true); 1`); await schlaf(200);
        await w.ev(`weg(); 1`); await schlaf(300);
      }
    });

    await w.faelle("Bildschirmtastatur und App-Form", 1, async () => {
      for (const g of ["390x844", "820x1180", "1180x820"]) {
        const [b, h] = g.split("x");
        await w.gr(g, 250);
        const soll = await w.ev(`plaetze()`);
        await w.ev(`q(".ts-kl-schild").click(); q("#ts-sp-blatt input").focus(); 1`); await schlaf(150);
        await w.gr(b + "x" + Math.round(h * .58), 250);
        await w.gleich(g + " Tastatur", `vergleich(plaetze(), ${JSON.stringify(soll)}).filter(function (x) { return x.indexOf("BLATT"); }).join("; ")`, "", 0);
        await w.gr(g, 250); await w.ev(ZU + "; D().activeElement.blur(); 1");
        await w.ev(`q("#ts-speaker").setAttribute("data-app", ""); 1`); await schlaf(100);
        await w.gleich(g + " App-Form", `vergleich(plaetze(), ${JSON.stringify(soll)}).join("; ") + sicht(k("weiter")) + sicht(k("zurueck")) + sicht(k("mehr"))`, "falsefalsetrue", 0);
        await w.ev(`q("#ts-speaker").removeAttribute("data-app"); 1`);
      }
      // Das Fenster selbst wird kleiner, während im Feld getippt wird: Danach gilt sein Maß.
      await w.gr("1180x820", 250);
      const unten = `q(".ts-sp-leiste").getBoundingClientRect().bottom <= frames.A.innerHeight + 1`;
      await w.ev(`q(".ts-kl-schild").click(); q("#ts-sp-blatt input").focus(); 1`); await w.gr("1180x600", 250);
      await w.gleich("solange getippt wird, bleibt alles", unten, false, 0);
      await w.ev(`D().activeElement.blur(); 1`);
      await w.gleich("nach dem Feld ist die Leiste im Fenster", unten, true, 1500);
    });
  });
  // Jeder Zustand; und ohne die Mac-App.
  await Promise.all(["de", "en", "fr"].filter(dran).map(s => lauf(s, w => w.faelle("nichts bewegt sich", 1, () => beide(ZUSTAENDE.concat(WERTE))(w)))));
  if (neu) {
    if (klagen.length || args.length) throw new Error("nicht geschrieben:\n" + klagen.join("\n"));
    fs.writeFileSync(TAFEL, "{\n" + Object.keys(EINE).map(g => JSON.stringify(g) + ": " + JSON.stringify(EINE[g])).join(",\n") + "\n}\n");
    return;
  }
  if (dran("ohne")) for (const s of ["de", "en", "fr"]) await lauf(s, w => w.faelle("nichts bewegt sich, ohne App", 1, () => beide(OHNE)(w)), true);
  if (dran("lang")) await Promise.all(["de", "fr"].map(s => lauf(s, w => w.faelle("Folienzähler", 1, async () => {
    const eineZeile = `(function () { var r = D().createRange(), l = [], e = q(".ts-sp-ort"); r.selectNodeContents(e);
      [].forEach.call(r.getClientRects(), function (t) { if (t.width && !l.some(function (y) { return Math.abs(y - t.top) < 6; })) l.push(t.top); });
      return l.length > (/^(handy|flach)$/.test(q("#ts-speaker").dataset.form) ? 2 : 1) ? e.innerText + " in " + l.length + " Zeilen" : ""; })()`;
    for (const breit of [false, true]) {
      await w.ev(`schrift(${breit})`);
      for (const [name, tun, zurueck] of [["Folie 10", `geh("A", 10, 1)`], ["Schritt 10", `geh("A", 27, 10)`], ["Schritt 11, danach eine Folie mit Schritten", `geh("A", 27, 11)`],
        ["am Ende", `geh("A", 32, 11)`], ["Tafel", `geh("A", 27, 10); kl("tafel")`, `kl("tafel")`]]) {
        await w.ev(tun + "; 1"); await schlaf(200);
        for (const g of GROESSEN.concat(ZWISCHEN)) {
          await w.gr(g);
          const wo = `${name}, ${g}${breit ? ", breite Schrift" : ""}`, r = await w.ev(`({ p: plaetze(), m: mangel(${/^(360|667)x/.test(g)}), z: ${zurueck ? '""' : eineZeile} })`);
          if (EINE[g]) for (const n in r.p) if (EINE[g][n] !== r.p[n]) w.klage(`${wo}: ${n} steht bei ${r.p[n]}, sonst ${EINE[g][n]}`);
          for (const m of r.m.concat(r.z || [])) w.klage(`${wo}: ${m}`);
        }
        if (zurueck) { await w.ev(zurueck + "; 1"); await schlaf(200); }
      }
    }
  }), false, LANG)));
  urteil("Ruhe am Pult" + (stueck && ", " + stueck), klagen, `jeder Knopf an einer Stelle, ${GROESSEN.length} Größen, ${ZUSTAENDE.length + WERTE.length + OHNE.length} Zustände, drei Sprachen`);
})().catch(e => { console.error(e); process.exit(1); });
