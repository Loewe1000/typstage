// pruefe-csv.js — Werte aus einer CSV-Datei: Bühne und Pult, im Browser.
//
//   node .github/scripts/pruefe-csv.js [--browser /pfad] [--nur "4 "]
//
// Bühne und Pult über die Weiche der App (`decklauf/weiche.js`), die Mac-App ist die
// Attrappe aus `decklauf/sammelapp.js`. Den Dateidialog, das Nachsehen und die
// Zeichensätze prüft `app/pruefe.sh datei`.
//
//    1 Zuordnen: Trenner, Überschriften, Einheiten, Reihenfolge, Gruppen, fehlende und
//      fremde Spalten, Komma als Trenner; nichts wird still geraten
//    2 Zahlen: was gilt, was nicht, und was davon gemeldet wird
//    3 Nachlesen: Zeilen dazu, geändert, entfallen; die halbe letzte Zeile; Unverändertes
//      wird nicht neu geschrieben, Gelöschtes wächst nicht
//    4 Von Hand und vom iPad bleibt; ausgeblendet bleibt ausgeblendet
//    5 Mehr Zeilen, als Einträge Platz haben: die neuesten
//    6 Handzeichen: eine Zeile, die letzte vollständige
//    7 Störungen: Werte bleiben, der Satz sagt es, danach geht es weiter
//    8 „Als CSV sichern“ lässt sich wieder einlesen
//    9 Bedienung: lesen, Takt, beenden, weiter lesen; das zweite Pult sieht dasselbe;
//      verdeckt steht nichts im Saal, nach „Ergebnis“ wächst es weiter
//   10 Ende: Klassenwechsel, Leeren (eine Bitte und die ganze Klasse), Laden der Bühne
//   11 iPads und Datei nicht zugleich: Das andere fragt
//   12 Ohne App, ältere App, iPad und Handy: was geht und was dasteht
//   14 t ist nicht T, und Einheiten, die dem Feld widersprechen
//   15 Tausenderzeichen und Dezimalkomma: gemeldet, nicht geraten
//   16 Gruppen verrutschen nicht: Leerzeile, zu lange Zeile, Einheitenzeile, Nummer
//   17 Titel und Angaben vor den Überschriften; Daten ohne Überschrift
//   18 Die Datei beginnt neu, während laufend geschrieben wird; Reihenfolge und Ausgeblendetes
//   19 Eine andere Datei, auch gleichen Namens: behalten oder ersetzen; volle Sammlung;
//      zwei Sammlungen; Gelöschtes wächst auch über viele Dateien nicht
//   20 Was man sieht: „Werte“ zeigt Lesen und Störung bei geschlossenem Blatt, das Datum einer
//      alten Datei, der Satz nach „Beenden“, die Tabelle rollt mit
//   13 In 390x844, 844x390, 1180x820 und 1440x900 bleibt alles stehen
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const { SAMMELAPP } = require("./decklauf/sammelapp.js");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };

const DECK = `#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
#show: presentation
#let wurf = collection("wurf", fields: range(1, 4), groups: 7)
#let ohm = collection("ohm", multiple: true, fields: (
  number-field("I", unit: [A], min: 0), number-field("U", label: "Spannung", unit: [V], min: 0, max: 99)))
#let tisch = collection("tisch", groups: ("Rot", "Blau", "=Grün"), fields: ("a", "b"))
#let team = collection("team", multiple: true, groups: ("Rot", "Blau"), fields: ("a",))
#let hand = collection("hand", fields: ("ja", "nein"))
#let temp = collection("temp", multiple: true, fields: (number-field("T", unit: [°C]),))
#let beide = collection("beide", multiple: true, fields: (number-field("t", unit: [s]), number-field("T", unit: [°C])))
#let grad = collection("grad", groups: 7, fields: (number-field("T", unit: [°C]),))
== Ohm
#side-by-side(data-table(ohm, rows: 6), scatter-chart(ohm))
== Wurf
#data-table(wurf)
== Tisch
#data-table(tisch)
== Team
#data-table(team, rows: 6)
== Hand
#data-table(hand)
== Temperatur
#data-table(temp, rows: 6)
== Beide
#data-table(beide, rows: 6)
== Grad
#data-table(grad)
== Leer
Text
`;
const FOLIE = { ohm: 1, wurf: 2, tisch: 3, team: 4, hand: 5, temp: 6, beide: 7, grad: 8 };

const HELFER = `
function D(w) { return frames[w || "A"].document; }
function K(w) { return frames[w || "S"].typstage.pruef.klasse(); }
function sml(n, w) { return K(w).dok.sammlungen[n] || { eintraege: {} }; }
function ein(n, w) { var l = sml(n, w).eintraege; return Object.keys(l).filter(function (e) { return !l[e].weg; }).sort(function (a, b) { return l[a].nr - l[b].nr; }).map(function (e) { return Object.assign({ id: e }, l[e]); }); }
function eine(e) { return (e.g != null ? e.g + "=" : "") + Object.keys(e.roh).sort().map(function (f) { return e.roh[f]; }).join("|") + (e.st === "aus" ? " aus" : ""); }
function werte(n, w) { var l = ein(n, w).map(eine); return (n === "grad" ? l.sort() : l).join(" "); }
function alle(n) { return Object.keys(sml(n).eintraege).length; }
function blatt(w) { var b = D(w).querySelector("#ts-sp-blatt:not([hidden]) .ts-sp-werte"); return b && !b.hidden ? b : null; }
function satz(w) { var p = blatt(w) && D(w).querySelector("#ts-sp-blatt .ts-sp-wsatz"); return p ? p.textContent.replace(/\\d\\d:\\d\\d:\\d\\d/, "UHR") : ""; }
function knopf(t, w) { return D(w).querySelector(/^w-/.test(t) ? "#ts-sp-blatt [data-k=" + t + "]" : /^(werte|ergebnis)$/.test(t) ? "[data-k=" + t + "]" : '#ts-sp-blatt [data-t="' + t + '"]'); }
function drueck(t, w) { var b = knopf(t, w); if (!b) return "kein " + t; if (b.disabled) return "blass " + t; b.click(); return true; }
function auf(n, folie, w) { geh(w || "A", folie, 1); var T = frames[w || "A"].typstage.pult; T.blatt(false); return drueck("werte", w); }
function details(w) { if (!blatt(w).hasAttribute("data-det")) drueck("w-details", w); }
function gefragt(w) { var f = D(w).querySelector(".ts-sp-nachfrage"); return f && f.getClientRects().length ? f.querySelector("p").textContent : ""; }
function zeilen(w) { return ["csv:waehle", "csv:weiter", "csv:5", "csv:10", "csv:beende"].map(function (t) { var b = knopf(t, w);
  return b.textContent.trim() + (b.disabled ? " blass" : "") + (b.getAttribute("aria-pressed") === "true" ? " an" : ""); }).join(" / "); }
function plaetze(w) { return [].map.call(D(w).querySelectorAll("#ts-sp-blatt .ts-sp-wdet button, #ts-sp-blatt .ts-sp-wdet small, #ts-sp-blatt .ts-sp-wfuss button"), function (b) { var r = b.getBoundingClientRect(); return b.tagName === "SMALL" ? "" : [r.left, r.top, r.width, r.height].map(Math.round).join(); }).join(" "); }
function antworte(t, w) { var b = D(w).querySelector(t === "ja" ? ".ts-sp-nachfrage [data-t=ja]" : ".ts-sp-nachfrage [data-rahmen]"); b.click(); return b.textContent; }
function werteKnopf(w) { var b = knopf("werte", w); return b.querySelector("b").textContent + " " + b.dataset.zeichen + (b.disabled ? " blass" : ""); }
function gerufen(was) { return DATEI.ruf.filter(function (m) { return m.was === was; }); }
function imSaal(t) { return D("S").getElementById("ts-stage").textContent.indexOf(t) >= 0; }
function klasse(k) { frames.A.typstage.klasse.waehle(k); return 1; }
function zeilenBis(n, von) { var t = "I;U"; for (var i = von || 1; i <= n; i++) t += "\\n" + i + ";" + i % 99; return t + "\\n"; }
`;

(async () => {
  const w = await weiche({ name: "csv", deck: DECK, helfer: SAMMELAPP + HELFER, ablage: true, browser: arg("--browser"), nur: (n) => n.indexOf(arg("--nur", "")) === 0 });
  const { ev, gleich, bleibt, faelle } = w;
  const KLASSEN = `ABLAGE.klassen = [{ id: "7a", name: "7a" }, { id: "7b", name: "7b" }]`;
  const J = JSON.stringify;
  const start = async (n) => {
    await ev(`frames.A.typstage.klasse.waehle("7a")`); await gleich("Klasse", `K("A").k`, "7a"); await schlaf(200);
    if (n) await lies(n);
  };
  const lies = async (n, pult) => {
    await gleich("Blatt", `auf("${n}", ${FOLIE[n]}, "${pult || "A"}")`, true);
    await ev(`details("${pult || "A"}"); 1`);
    await gleich("CSV-Datei lesen", `drueck("csv:waehle", "${pult || "A"}")`, true);
    if (await ev(`/noch eine CSV-Datei gelesen/.test(gefragt("${pult || "A"}"))`)) { await schlaf(450); await ev(`antworte("ja", "${pult || "A"}"); 1`); }
    await gleich("Lauf", `frames.A.typstage.sammlung.lage().csv.id || ""`, n);
    await schlaf(450);
  };
  // Ein Text der Datei, danach die Werte und der Satz im Blatt.
  const probe = async (was, n, text, soll, satz, fest) => {
    await ev(`dateiText(${J(text)}, ${fest !== false}); 1`);
    await gleich(was, `werte("${n}")`, soll, 1500);
    await gleich(was + ", am Pult", `werte("${n}", "A")`, soll, 1500);
    if (satz) await gleich(was + ", Satz", `satz()`, satz.replace(/^\+/, "messung.csv: "), 1500);
  };
  const NOCH = " Die Klasse sieht noch nichts.";

  try {
    await faelle("1 Zuordnen", 1, async () => {
      await start("ohm");
      const zwei = "+2 Zeilen, zuletzt UHR.", gut = zwei + NOCH, o = (a, b, c, d) => probe(a, "ohm", b, c == null ? "0,1|1,5 0,2|3" : c, d || gut);
      await o("Semikolon", "I;U\n0,1;1,5\n0,2;3\n");
      await o("CRLF, ohne Zeilenende", "I;U\r\n0,1;1,5\r\n0,2;3");
      await o("nur CR", "I;U\r0,1;1,5\r0,2;3\r");
      await o("Tab", "I\tU\n0,1\t1,5\n0,2\t3\n");
      await o("Komma und Punkt", "I,U\n0.1,1.5\n0.2,3\n", "0.1|1.5 0.2|3");
      await o("Komma in Anführungszeichen", 'I,U\n"0,1","1,5"\n"0,2",3\n');
      await o("sep=;", "sep=;\nI;U\n0,1;1,5\n0,2;3\n");
      await o("andersherum, Leerzeichen, klein", "  u ;\"I\"\n1,5; 0,1 \n3;0,2\n", null, zwei + " „u“ gilt als „U“.");
      await o("Beschriftung", "I;spannung\n0,1;1,5\n0,2;3\n");
      for (const [a, b] of [["I (A)", "U (V)"], ["I [A]", "U [V]"], ["I in A", "U in V"], ["I/A", "U / V"], ["I", "Spannung (V)"]]) await o("Einheit " + a, `${a};${b}\n0,1;1,5\n0,2;3\n`);
      await o("andere Einheit", "I in mA;U in V\n0,1;1,5\n0,2;3\n", null, zwei + " Achtung: „I in mA“, nicht in A.");
      await o("überzählige Spalte und Leerzeilen", "Zeit;I;U;\n\n8:00;0,1;1,5;\n\n8:01;0,2;3;\n");
      await o("der Reihe nach", "Strom;Volt\n0,1;1,5\n0,2;3\n", null, zwei + " Spalten der Reihe nach.");
      await o("ohne Überschrift", "0,1;1,5\n0,2;3\n", null, zwei + " Spalten der Reihe nach.");
      await o("eine Spalte fehlt", "I;Zeit;Ort\n0,1;8;9\n0,2;9;9\n", "0,1 0,2", zwei + " Es fehlt: Spannung (V).");
      await o("zu lange Zeile", "I;U\n0,1;1,5\n7;7;7\n0,2;3\n", null, zwei + " Zeile 3 hat zu viele Spalten.");
      // Ab hier passt nichts, und die Werte von eben bleiben.
      await o("Dezimalkomma und Komma", "I,U\n1,5,2,3\n", null, "! messung.csv: Zu viele Spalten. Bei Dezimalkomma mit Semikolon trennen.");
      await o("dasselbe ohne Überschrift", "1,5,2,3\n", null, "! messung.csv: Zu viele Spalten. Bei Dezimalkomma mit Semikolon trennen.");
      await o("nichts passt", "a;b;c\n1;2;3\n", null, "! messung.csv: Keine Spalte passt. Gesucht: I (A), Spannung (V).");
      await o("Titelzeile, aber keine Überschrift passt", "Messung vom 3. Mai\nx;y\n1;2\n", null, "! messung.csv: Keine Spalte passt. Gesucht: I (A), Spannung (V).");
      await o("nur die Überschrift", "I;U\n", "", "+0 Zeilen, zuletzt UHR." + NOCH);

      await lies("wurf");
      const g = (a, b, c, d) => probe(a, "wurf", b, c, d);
      await g("Felder heißen wie Zahlen, Zeile 1 ist Gruppe 1", "3;2;1\n30;20;10\n31;21;11\n", "1=10|20|30 2=11|21|31", gut);
      await g("Zahlen ohne Überschrift", "10;20;30\n11;21;31\n", "1=10|20|30 2=11|21|31", zwei + " Spalten der Reihe nach.");
      await g("Spalte Gruppe", "Gruppe;1;2;3\n5;1;2;3\nGruppe 3;4;5;6\n", "3=4|5|6 5=1|2|3", gut);
      await g("Spalte Group, dahinter", "1;2;3;Group\n1;2;3;07\n", "7=1|2|3", "+1 Zeile, zuletzt UHR." + NOCH);
      await g("erste Spalte ohne Feld", "Tisch;1;2;3\n2;1;2;3\n4;4;5;6\n", "2=1|2|3 4=4|5|6", zwei + " Gruppen nach „Tisch“.");
      await g("Gruppe gibt es nicht", "Gruppe;1;2;3\n9;1;2;3\n1;4;5;6\n", "1=4|5|6", zwei + " Zeile 2: Gruppe „9“ gibt es nicht.");
      await g("Gruppe doppelt", "Gruppe;1;2;3\n1;1;2;3\n1;4;5;6\n", "1=4|5|6", zwei + " Gruppe 1 steht doppelt da, die letzte gilt.");
      await g("mehr Zeilen als Gruppen", "1;2;3\n" + "1;1;1\n".repeat(8), [1, 2, 3, 4, 5, 6, 7].map((i) => i + "=1|1|1").join(" "), "+8 Zeilen, zuletzt UHR. Es gibt nur 7 Gruppen.");
      await lies("tisch");
      await probe("Gruppen mit Namen, und einer mit „=“", "tisch", "Gruppe;a;b\nblau;1;2\n'=Grün;3;4\n", "Blau=1|2 =Grün=3|4", gut);
      await lies("team");
      await probe("mehrere je Gruppe", "team", "Gruppe;a\nRot;1\nBlau;2\nRot;3\n;4\n", "Rot=1 Blau=2 Rot=3 4", null);
      await lies("temp");
      await probe("eine Spalte, Dezimalkomma ohne Trenner", "temp", "T in °C\n1,5\n-2,5\n", "1,5 -2,5", gut);
    }, KLASSEN);

    await faelle("2 Zahlen", 1, async () => {
      await start("temp");
      for (const [t, soll] of [["1,50", "1,50"], ["−3", "−3"], ["+4.5", "+4.5"], ["1.2E-3", "0.0012"], ["1,5e3", "1500"], ["-2.5E+2", "-250"], ["1.23456789", "1.234568"], [".5", "0.5"], ["5,", "5"], ["0,000", "0,000"]]) {
        await probe(t, "temp", "T\n7\n" + t + "\n", "7 " + soll, "+2 Zeilen, zuletzt UHR." + NOCH);
      }
      for (const t of ["1.234,5", "1,234.5", "1 234", "12 V", "abc", "1.2E-9", "1234567890", "NaN", "0x10", "1e400", "=1+1", "<b>1</b>"]) {
        await probe(t, "temp", "T\n7\n" + t + "\n8\n", "7 8", "+3 Zeilen, zuletzt UHR. Nicht lesbar: 1, zuerst in Zeile 3.");
      }
      await lies("ohm");
      await probe("Grenzen gelten wie beim Eintippen", "ohm", "I;U\n1;2\n-1;3\n2;100\n", "1|2 3 2", "+3 Zeilen, zuletzt UHR. Passt nicht: 2, zuerst in Zeile 3: I mindestens 0.");
      await probe("leer ist kein Fehler", "ohm", "I;U\n1;\n;\n2;3\n", "1 2|3", "+2 Zeilen, zuletzt UHR." + NOCH);
      await probe("Anführungszeichen ohne Ende", "ohm", 'I;U\n1;2\n";3\n4;5\n', "1|2 3 4|5", "+3 Zeilen, zuletzt UHR. Nicht lesbar: 1, zuerst in Zeile 3.");
      await lies("wurf");
      await probe("nur ganze Zahlen", "wurf", "1;2;3\n1;2,5;3\n", "1=1|3", "+1 Zeile, zuletzt UHR. Passt nicht: 1, zuerst in Zeile 2: 2 nur ganze Zahlen.");
    }, KLASSEN);

    await faelle("3 Nachlesen", 1, async () => {
      await start("ohm");
      await probe("Anfang", "ohm", "I;U\n1;1\n2;2\n", "1|1 2|2");
      const ids = await ev(`ein("ohm").map(function (e) { return e.id + e.r; }).join()`);
      await ev(`MIT = []; 1`);
      await probe("eine Zeile dazu", "ohm", "I;U\n1;1\n2;2\n3;3\n", "1|1 2|2 3|3");
      await gleich("Unverändertes bleibt, wie es war", `ein("ohm").map(function (e) { return e.id + e.r; }).slice(0, 2).join()`, ids);
      await gleich("nur der neue Eintrag geht hinaus", `MIT.filter(function (x) { return x[0] === "S" && x[1].kanal === "eintrag"; }).length`, 1);
      await probe("halbe letzte Zeile", "ohm", "I;U\n1;1\n2;2\n3;3\n4;4\n5;1", "1|1 2|2 3|3 4|4", "+4 Zeilen, zuletzt UHR." + NOCH, false);
      await probe("dann ist sie ganz", "ohm", "I;U\n1;1\n2;2\n3;3\n4;4\n5;12\n", "1|1 2|2 3|3 4|4 5|12", null, false);
      await probe("beim nächsten Blick unverändert: auch ohne Zeilenende", "ohm", "I;U\n1;1\n2;2\n3;3\n4;4\n5;12\n6;6", "1|1 2|2 3|3 4|4 5|12 6|6");
      await probe("halb neu geschrieben: nichts verschwindet", "ohm", "I;U\n1;1\n2;", "1|1 2|2 3|3 4|4 5|12 6|6", null, false);
      await probe("geändert und entfallen", "ohm", "I;U\n1;1\n2;9\n", "1|1 2|9");
      const da = await ev(`alle("ohm")`);
      for (let i = 0; i < 6; i++) { await ev(`dateiText("I;U\\n1;1\\n"); dateiText("I;U\\n1;1\\n2;2\\n3;3\\n4;4\\n5;5\\n6;6\\n"); 1`); }
      await gleich("wieder sechs", `werte("ohm")`, "1|1 2|2 3|3 4|4 5|5 6|6");
      await gleich("Gelöschtes wächst nicht", `alle("ohm")`, da);
      const rev = await ev(`K().dok.rev`);
      await ev(`dateiText("I;U\\n1;1\\n2;2\\n3;3\\n4;4\\n5;5\\n6;6\\n"); 1`);
      await bleibt("dieselbe Datei schreibt nichts", `K().dok.rev`, rev);
      // Eine andere Datei: Was aus der ersten kam, bleibt.
      await ev(`DATEI.name = "zweite.csv"; 1`);
      await lies("ohm");
      await ev(`dateiText("I;U\\n"); 1`);
      await gleich("fragt", `gefragt()`, "Die 6 Werte aus der vorigen Datei behalten?"); await schlaf(450);
      await gleich("behalten", `antworte("nein")`, "Behalten");
      await probe("zweite Datei", "ohm", "I;U\n8;8\n", "1|1 2|2 3|3 4|4 5|5 6|6 8|8");
      await ev(`dateiText("I;U\\n"); 1`);
      await gleich("nur ihre Zeile geht", `werte("ohm")`, "1|1 2|2 3|3 4|4 5|5 6|6");
      await ev(`nimm("datei", { lauf: "datei1", text: "I;U\\n77;77\\n", fest: true }); 1`);
      await bleibt("ein alter Lauf zählt nicht", `werte("ohm")`, "1|1 2|2 3|3 4|4 5|5 6|6");
    }, KLASSEN);

    await faelle("4 Von Hand und vom iPad", 1, async () => {
      await start("wurf");
      await ev(`frames.A.typstage.sammlung.setze("wurf", { g: 2, roh: { 1: "50", 2: "51", 3: "52" } }); 1`);
      await gleich("von Hand", `werte("wurf")`, "2=50|51|52");
      const T = (a) => "1;2;3\n" + [1, 2, 3, 4].map((i) => `${a + i};${a};${a}`).join("\n") + "\n";
      await probe("Gruppe 2 bleibt", "wurf", T(10), "2=50|51|52 1=11|10|10 3=13|10|10 4=14|10|10", "+4 Zeilen, zuletzt UHR. Von Hand, bleibt: 1.");
      await ev(`frames.A.typstage.sammlung.setze("wurf", { g: 3, roh: { 1: "99" } }); frames.A.typstage.sammlung.ausblenden("wurf", "g:4"); 1`);
      await gleich("geändert und ausgeblendet", `werte("wurf")`, "2=50|51|52 1=11|10|10 3=99|10|10 4=14|10|10 aus");
      await probe("neue Werte in der Datei", "wurf", T(20), "2=50|51|52 1=21|20|20 3=99|10|10 4=24|20|20 aus", "+4 Zeilen, zuletzt UHR. Von Hand, bleibt: 2.");
      await probe("die Datei schrumpft", "wurf", "1;2;3\n1;1;1\n", "2=50|51|52 1=1|1|1 3=99|10|10");
      await ev(`frames.A.typstage.sammlung.setze("wurf", { g: 1, roh: { 1: null, 2: null, 3: null } }); 1`);
      await gleich("von Hand geleert", `werte("wurf")`, "2=50|51|52 3=99|10|10");
      await probe("kommt nicht zurück", "wurf", "1;2;3\n2;2;2\n", "2=50|51|52 3=99|10|10");
      await lies("ohm");
      await probe("ohm", "ohm", "I;U\n1;1\n2;2\n3;3\n", "1|1 2|2 3|3");
      await ev(`frames.A.typstage.sammlung.setze("ohm", { id: ein("ohm")[1].id, roh: { U: "50" } }); frames.A.typstage.sammlung.setze("ohm", { roh: { I: "9", U: "9" } }); 1`);
      await gleich("eine geändert, eine dazu", `werte("ohm")`, "1|1 2|50 3|3 9|9");
      await probe("beide bleiben", "ohm", "I;U\n1;5\n2;5\n3;5\n4;5\n", "1|5 2|50 3|5 9|9 4|5");
      // Das iPad hat zuerst abgegeben: Sein Wert bleibt.
      await lies("tisch");
      await ev(`auf("tisch", 3); 1`); await schlaf(450);
      await ev(`frames.A.typstage.sammlung.oeffne("tisch"); 1`);
      await gleich("iPads sammeln beendet das Lesen", `DATEI.lauf`, "");
      await gleich("gesammelt wird", `APPS.offen`, 1); await schlaf(400);
      await ev(`nimm("abgabe", { id: "geraet01-1", n: 1, ger: "geraet01", g: 1, roh: { a: "7", b: "7" } }); 1`);
      await gleich("vom iPad", `werte("tisch")`, "Rot=7|7");
      await ev(`frames.A.typstage.sammlung.schliesse("tisch"); 1`);
      await gleich("Ende", `APPS.offen`, 0);
      await lies("tisch");
      await probe("der Wert vom iPad bleibt", "tisch", "a;b\n1;1\n2;2\n", "Rot=7|7 Blau=2|2", "+2 Zeilen, zuletzt UHR. Von Hand, bleibt: 1.");
    }, KLASSEN);

    await faelle("5 Viele Zeilen", 1, async () => {
      await start("ohm");
      await ev(`dateiText(zeilenBis(700)); 1`);
      await gleich("die neuesten 500", `var l = ein("ohm"); l.length + ": " + eine(l[0]) + " bis " + eine(l[499])`, "500: 201|3 bis 700|7");
      await gleich("Satz", `satz()`, "messung.csv: 700 Zeilen, zuletzt UHR. Die letzten 500 von 700.");
      await gleich("am Pult", `ein("ohm", "A").length`, 500);
      await ev(`frames.A.typstage.sammlung.setze("ohm", { id: ein("ohm")[1].id, roh: { U: "77" } }); 1`);
      await gleich("eine von Hand", `eine(ein("ohm")[1])`, "202|77");
      await ev(`dateiText(zeilenBis(1500)); 1`);
      await gleich("weiter", `var l = ein("ohm"); l.length + ": " + eine(l[0]) + " " + eine(l[1]) + " bis " + eine(l[499])`, "500: 202|77 1002|12 bis 1500|15");
      await gleich("Gelöschtes wächst nicht", `alle("ohm") <= 501`, true);
      await gleich("am Pult dasselbe", `werte("ohm") === werte("ohm", "A")`, true);
    }, KLASSEN);

    await faelle("6 Handzeichen", 1, async () => {
      await start("hand");
      await probe("eine Zeile", "hand", "ja;nein\n12;5\n", "12|5", "+1 Zeile, zuletzt UHR." + NOCH);
      await probe("die letzte vollständige", "hand", "ja;nein\n12;5\n14;6\n15;\n", "14|6");
      await probe("nichts mehr", "hand", "ja;nein\n", "");
    }, KLASSEN);

    await faelle("7 Stoerungen", 1, async () => {
      await start("ohm");
      await gleich("noch kein Text", `satz()`, "messung.csv: Wird gelesen." + NOCH);
      await probe("Anfang", "ohm", "I;U\n1;1\n", "1|1");
      for (const [f, t] of [["weg", "Die Datei ist gerade nicht da. Die Werte bleiben."], ["rechte", "Die Datei lässt sich nicht lesen. Die Werte bleiben."],
        ["leer", "Die Datei ist leer. Die Werte bleiben."], ["gross", "Größer als 2 MB, nichts Neues gelesen."]]) {
        await ev(`dateiStoer("${f}"); 1`);
        await gleich(f, `satz() + werte("ohm")`, "! messung.csv: " + t + "1|1");
      }
      await ev(`dateiStoer(""); 1`);
      await gleich("wieder da, unverändert", `satz()`, "messung.csv: 1 Zeile, zuletzt UHR." + NOCH);
      await probe("wieder da, mehr", "ohm", "I;U\n1;1\n2;2\n", "1|1 2|2", "+2 Zeilen, zuletzt UHR." + NOCH);
      // Was wie Auszeichnung aussieht, bleibt Text.
      await ev(`DATEI.name = "<img src=x onerror=parent.BOESE=1>.csv"; BOESE = 0; 1`);
      await lies("wurf");
      await ev(`dateiText("Gruppe;1;2;3\\n<img src=x onerror=parent.BOESE=1>;1;2;3\\n"); 1`);
      await gleich("Satz", `/<img src=x/.test(satz())`, true);
      await bleibt("nichts davon läuft", `BOESE + D("S").querySelectorAll("img[src=x]").length + D().querySelectorAll("img[src=x]").length`, 0);
      for (const g of ["__proto__", "constructor", "toString"]) await probe(g, "wurf", `Gruppe;1;2;3\n${g};1;2;3\n1;1;1;1\n`, "1=1|1|1", `<img src=x on…E=1>.csv: 2 Zeilen, zuletzt UHR. Zeile 2: Gruppe „${g}“ gibt es nicht.`);
    }, KLASSEN);

    await faelle("8 Eigene Ausgabe", 1, async () => {
      await start();
      const S = `frames.S.typstage.sammlung`;
      await ev(`${S}.setze("tisch", { g: "Rot", roh: { a: "1", b: "2" } }); ${S}.setze("tisch", { g: "=Grün", roh: { a: "3" } }); ${S}.setze("tisch", { g: "Blau", roh: { a: "5", b: "6" } }); ${S}.ausblenden("tisch", "g:Blau");
        ${S}.setze("ohm", { roh: { I: "0,25", U: "1,5" } }); ${S}.setze("ohm", { roh: { I: "2", U: "3" } }); ${S}.ausblenden("ohm", ein("ohm")[1].id);
        ${S}.setze("team", { g: "Blau", roh: { a: "4" } }); ${S}.setze("hand", { roh: { ja: "7", nein: "8" } }); 1`);
      for (const [n, soll] of [["tisch", "Rot=1|2 Blau=5|6 aus =Grün=3"], ["ohm", "0,25|1,5 2|3 aus"], ["team", "Blau=4"], ["hand", "7|8"]]) {
        await ev(`AUS = ${S}.csv("${n}"); ${S}.leeren("${n}"); 1`);
        await gleich(n + " leer", `werte("${n}")`, "");
        await lies(n);
        await ev(`dateiText(AUS); 1`);
        await gleich(n + " wieder da", `werte("${n}").split(" ").sort().join(" ")`, soll.split(" ").sort().join(" "));
        await gleich(n + ", nichts zu melden", `/zuletzt UHR\\. Die Klasse/.test(satz())`, true);
      }
    }, KLASSEN);

    await faelle("9 Bedienung", 2, async () => {
      await start();
      await ev(`auf("ohm", 1); details(); 1`);
      await gleich("noch keine Datei", `zeilen()`, "CSV-Datei lesen … / Weiter lesen blass / alle 5 s blass an / alle 10 s blass / Beenden blass");
      const vorher = await ev(`plaetze()`);
      await ev(`DATEI.name = ""; 1`); await schlaf(450);
      await gleich("abgebrochen", `drueck("csv:waehle")`, true);
      await gleich("kein Lauf", `zeilen()`, "CSV-Datei lesen … / Weiter lesen blass / alle 5 s blass an / alle 10 s blass / Beenden blass");
      await ev(`DATEI.name = "messung.csv"; 1`); await schlaf(450);
      await gleich("gewählt", `drueck("csv:waehle")`, true);
      await gleich("es liest", `zeilen()`, "CSV-Datei lesen … / Liest: messung.csv blass / alle 5 s an / alle 10 s / Beenden");
      await gleich("nichts gerückt", `plaetze()`, vorher);
      await gleich("Vorgabe 5 s", `gerufen("waehle").pop().takt`, 5);
      await ev(`dateiText("I;U\\n0,1;81,5\\n"); 1`);
      await gleich("Satz mit Uhr", `/^messung\\.csv: 1 Zeile, zuletzt \\d\\d:\\d\\d:\\d\\d\\. Die Klasse/.test(D().querySelector(".ts-sp-wsatz").textContent)`, true);
      await gleich("verdeckt im Saal", `imSaal("81,5")`, false);
      await ev(`auf("ohm", 1, "B"); details("B"); 1`);
      await gleich("das zweite Pult", `zeilen("B") + satz("B")`, "CSV-Datei lesen … / Liest: messung.csv blass / alle 5 s an / alle 10 s / Beendenmessung.csv: 1 Zeile, zuletzt UHR." + NOCH);
      await schlaf(450);
      await gleich("Takt vom zweiten", `drueck("csv:10", "B")`, true);
      await gleich("an beiden", `[zeilen(), zeilen("B")].every(function (z) { return z.indexOf("alle 10 s an") > 0; })`, true);
      await gleich("und in der App", `gerufen("takt").pop().takt`, 10);
      await schlaf(450);
      await ev(`drueck("ergebnis"); 1`);
      await gleich("gezeigt", `imSaal("81,5")`, true);
      await ev(`dateiText("I;U\\n0,1;81,5\\n0,2;82,5\\n"); 1`);
      await gleich("wächst weiter", `imSaal("82,5")`, true);
      await gleich("und sagt es", `satz()`, "messung.csv: 2 Zeilen, zuletzt UHR. Die Klasse sieht das Ergebnis.");
      await ev(`geh("A", 2, 1); 1`); await schlaf(300);
      await gleich("Blättern beendet nichts", `DATEI.lauf !== ""`, true);
      await ev(`auf("ohm", 1); details(); 1`); await schlaf(450);
      await gleich("Beenden", `drueck("csv:beende")`, true);
      await gleich("zu Ende, die Werte bleiben", `[DATEI.lauf, werte("ohm"), zeilen()].join()`, ",0,1|81,5 0,2|82,5,CSV-Datei lesen … / Weiter lesen: messung.csv / alle 5 s blass / alle 10 s blass an / Beenden blass");
      await ev(`auf("ohm", 1, "B"); details("B"); 1`); await schlaf(450);
      await gleich("weiter vom zweiten Pult", `drueck("csv:weiter", "B")`, true);
      await gleich("es liest wieder, alle 10 s", `gerufen("weiter").pop().takt + (DATEI.lauf ? " an" : " aus")`, "10 an");
      await gleich("an beiden", `zeilen() === zeilen("B") && zeilen().indexOf("Beenden") > 0 && !knopf("csv:beende").disabled`, true);
    }, KLASSEN);

    await faelle("10 Ende", 1, async () => {
      await start("ohm");
      await probe("Anfang", "ohm", "I;U\n1;1\n2;2\n", "1|1 2|2");
      const alt = await ev(`DATEI.lauf`);
      await ev(`klasse("7b")`); await gleich("7b", `K("A").k`, "7b");
      await gleich("Lauf zu Ende", `DATEI.lauf`, "");
      await ev(`nimm("datei", { lauf: "${alt}", text: "I;U\\n5;5\\n", fest: true }); 1`);
      await bleibt("nichts in der anderen Klasse", `werte("ohm")`, "");
      await ev(`klasse("7a")`); await gleich("7a", `K("A").k`, "7a");
      await gleich("dort liegt es noch", `werte("ohm")`, "1|1 2|2");
      await ev(`auf("ohm", 1); details(); 1`); await schlaf(450);
      await gleich("Weiter lesen", `drueck("csv:weiter")`, true); await gleich("liest", `DATEI.lauf !== ""`, true);
      await ev(`dateiText("I;U\\n1;1\\n2;2\\n3;3\\n"); 1`);
      await gleich("ohne Doppelte", `werte("ohm")`, "1|1 2|2 3|3");
      await schlaf(450);
      await ev(`drueck("leeren"); 1`); await schlaf(450); await ev(`D().querySelector(".ts-sp-nachfrage [data-t=ja]").click(); 1`);
      await gleich("Leeren beendet", `DATEI.lauf + werte("ohm") + satz()`, "Geleert. Die Datei wird nicht mehr gelesen.");
      await schlaf(450);
      await gleich("wieder", `drueck("csv:weiter")`, true); await gleich("liest", `DATEI.lauf !== ""`, true);
      await probe("alles kommt wieder", "ohm", "I;U\n1;1\n2;2\n3;3\n", "1|1 2|2 3|3");
      // Die Bühne lädt neu: Sie bietet es an, von selbst beginnt nichts.
      await w.neu("S");
      await ev(`dateiText("I;U\\n9;9\\n"); 1`);
      await bleibt("nach dem Laden beginnt nichts von selbst", `werte("ohm") + frames.A.typstage.sammlung.lage().csv.lauf`, "1|1 2|2 3|3undefined");
      await ev(`auf("ohm", 1); details(); 1`); await schlaf(450);
      await gleich("angeboten", `/ Weiter lesen: messung\\.csv \\//.test(zeilen())`, true);
      await gleich("Weiter lesen", `drueck("csv:weiter")`, true); await gleich("liest", `DATEI.lauf !== ""`, true);
      await probe("dieselben Einträge", "ohm", "I;U\n1;1\n2;2\n3;4\n", "1|1 2|2 3|4");
      await ev(`frames.A.typstage.klasse.leeren(); 1`);
      await gleich("Klasse geleert", `DATEI.lauf + werte("ohm")`, "");
      // Die Klasse wechselt, waehrend der Dialog offen ist.
      await ev(`DATEI.warte = 900; auf("ohm", 1); details(); 1`); await schlaf(450);
      await gleich("Dialog", `drueck("csv:waehle")`, true); await schlaf(200);
      await ev(`klasse("7b")`); await gleich("7b", `K("A").k`, "7b");
      await schlaf(1200);
      await gleich("die Wahl gilt nicht mehr", `DATEI.lauf + (frames.A.typstage.sammlung.lage().csv.lauf || "")`, "");
    }, KLASSEN);

    await faelle("11 Nicht mit iPads zugleich", 1, async () => {
      await start("ohm");
      await gleich("iPads", `drueck("w-ipads")`, true);
      await gleich("fragt", `gefragt()`, "Die CSV-Datei wird noch gelesen. Beenden und iPads sammeln?");
      await gleich("liest noch", `DATEI.lauf !== "" && !APPS.offen`, true); await schlaf(450);
      await ev(`D().querySelector(".ts-sp-nachfrage [data-t=ja]").click(); 1`);
      await gleich("jetzt iPads", `APPS.offen + DATEI.lauf`, "1"); await schlaf(500);
      await ev(`details(); 1`);
      await gleich("Datei", `drueck("csv:weiter")`, true);
      await gleich("fragt auch", `gefragt()`, "Sammeln beenden? Wer noch nicht abgegeben hat, muss danach neu scannen."); await schlaf(450);
      await ev(`D().querySelector(".ts-sp-nachfrage [data-t=ja]").click(); 1`);
      await gleich("jetzt die Datei", `APPS.offen + " " + (DATEI.lauf !== "")`, "0 true");
      await gleich("Phase", `sml("ohm").phase`, "fertig");
    }, KLASSEN);

    await faelle("12 Aeltere App", 1, async () => {
      await start();
      await ev(`auf("ohm", 1); details(); 1`);
      await gleich("blass, mit Grund", `zeilen()`, "CSV-Datei lesen …braucht die Typstage-App am Mac blass / Weiter lesen blass / alle 5 s blass an / alle 10 s blass / Beenden blass");
      await gleich("nichts gerufen", `DATEI.ruf.length`, 0);
    }, KLASSEN + `; DATEI.da = 0`);

    await faelle("12 Am iPad", 1, async () => {
      await w.b.ruf("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
      await w.neu("A");
      await start();
      await ev(`DATEI.dateien.ohm = "messung.csv"; 1`);
      await w.neu("S");
      await ev(`auf("ohm", 1); details(); 1`); await schlaf(450);
      await gleich("wählen nur am Mac", `zeilen()`, "CSV-Datei lesen …Datei am Mac wählen blass / Weiter lesen: messung.csv / alle 5 s blass an / alle 10 s blass / Beenden blass");
      await gleich("weiter geht", `drueck("csv:weiter")`, true);
      await gleich("liest", `DATEI.lauf !== ""`, true);
      await ev(`dateiText("I;U\\n1;1\\n"); 1`);
      await gleich("Werte", `werte("ohm", "A")`, "1|1"); await schlaf(450);
      await gleich("beenden geht", `drueck("csv:beende")`, true);
      await gleich("zu Ende", `DATEI.lauf`, "");
      await w.b.ruf("Emulation.setTouchEmulationEnabled", { enabled: false });
    }, KLASSEN);

    const Z = (n, rest) => `+${n === 1 ? "1 Zeile" : n + " Zeilen"}, zuletzt UHR.` + (rest || NOCH);
    await faelle("14 Gross und klein, Einheiten", 1, async () => {
      await start("temp");
      await probe("Feld T, Spalten t und T", "temp", "t;T\n1;20\n2;21\n", "20 21", Z(2));
      await probe("nur t: gelesen und gesagt", "temp", "t;x\n1;20\n", "1", Z(1, " „t“ gilt als „T“."));
      await probe("t in Sekunden ist nicht T in °C", "temp", "t (s);x\n1;20\n", "1", "! messung.csv: Keine Spalte passt. Gesucht: T (°C).");
      await lies("beide");
      await probe("andersherum", "beide", "T;t\n20;1\n", "20|1", Z(1));
      await probe("t fehlt", "beide", "Zeit;T\n1;20\n", "20", Z(1, " Es fehlt: t (s)."));
      await gleich("20 steht in T", `JSON.stringify(ein("beide")[0].roh)`, '{"T":"20"}');
      await lies("ohm");
      await probe("nach der Einheit", "ohm", "Voltage (V),Current (A)\n12,0.5\n", "0.5|12", Z(1, " Spalten nach der Einheit."));
      await probe("mA der Reihe nach", "ohm", "Current (mA);Voltage (V)\n12;0,5\n", "12|0,5", Z(1, " Achtung: „Current (mA)“, nicht in A."));
      // So schreibt es ein Messprogramm: Zeit davor, der Kanal im Namen.
      const kanal = (a, b, soll, s) => probe(a, "ohm", b, soll, s);
      await kanal("U_A/V gilt als U", "t/s,U_A/V,I_A/A\n0.0,1.5,0.1\n0.5,3,0.2\n", "0.1|1.5 0.2|3", Z(2, " „I_A/A, U_A/V“ gilt als „I, Spannung“."));
      const NEIN = "! messung.csv: Keine Spalte passt. Gesucht: I (A), Spannung (V).";
      await kanal("zwei Kanäle: nichts geraten", "t/s,U_A/V,U_B/V,I_A/A\n0.0,7,8,0.7\n", "0.1|1.5 0.2|3", NEIN);
      await kanal("Kanal in mV: nichts geraten", "t/s,U_A/mV,I_A/A\n0.0,7,0.7\n", "0.1|1.5 0.2|3", NEIN);
      await kanal("U_max ist kein Kanal", "t/s,U_max/V,I_A/A\n0.0,7,0.7\n", "0.1|1.5 0.2|3", NEIN);
      await kanal("fremde Namen, Punkt: kein Dezimalkomma", "t/s,P/W,Q/C\n0.0,1.5,0.1\n", "0.1|1.5 0.2|3", NEIN);
      await kanal("Punkt ohne Überschrift, eine Spalte zu viel", "0.0,1.5,0.1\n0.5,3,0.2\n", "0.1|1.5 0.2|3", NEIN);
      await kanal("genau geschrieben geht vor", "U_A/V,U/V,I/A\n9,1,0.1\n", "0.1|1", Z(1));
      await probe("mV und A", "ohm", "Voltage (mV);Current (A)\n12;0,5\n", "0,5|12", Z(1, " Achtung: „Voltage (mV)“, nicht in V."));
      await probe("andere Einheit, und Werte fehlen", "ohm", "I;U in mV\n1;500\n2;1000\n3;5\n", "1 2 3|5", Z(3, " „U in mV“, nicht in V. Es fehlen: 2."));
      await probe("Einheitenzeile", "ohm", "I;U\nmA;V\n12;0,5\n", "12|0,5", Z(1, " Achtung: „I (mA)“, nicht in A."));
    }, KLASSEN);

    await faelle("15 Tausender und Dezimalkomma", 1, async () => {
      await start("temp");
      await probe("Excel deutsch", "temp", "T\n999,5\n1.234\n1.234,50\n12.500\n", "999,5", Z(4, " Nicht lesbar: 3, zuerst in Zeile 3."));
      await probe("1.234,50 allein verrät es", "temp", "T\n1.234\n1.234,50\n7\n", "7", Z(3, " Nicht lesbar: 2, zuerst in Zeile 2."));
      await probe("Excel englisch", "temp", 'T\n999.5\n"1,234"\n"1,234.50"\n', "999.5", Z(3, " Nicht lesbar: 2, zuerst in Zeile 3."));
      await probe("Millionen", "temp", "T\n1.234.567\n1.234\n7\n", "7", Z(3, " Nicht lesbar: 2, zuerst in Zeile 2."));
      await probe("drei Nachkommastellen bleiben", "temp", "T\n1.234\n0.5\n12.500\n", "1.234 0.5 12.500", Z(3));
      await probe("gemischt geht weiter", "temp", "T\n1,5\n2.5\n0.125\n", "1,5 2.5 0.125", Z(3));
      await lies("ohm");
      const komma = "! messung.csv: Zu viele Spalten. Bei Dezimalkomma mit Semikolon trennen.";
      await probe("letzte Zelle leer", "ohm", "I,U\n1,5,\n2,5,\n", "", komma);
      await probe("mit Bemerkung", "ohm", "Zeit,I,U,Bemerkung\n1,0,5,2,\n", "", komma);
      await probe("Punkt, und ein Komma am Ende", "ohm", "I,U\n1.5,2,\n", "1.5|2", Z(1));
    }, KLASSEN);

    await faelle("16 Gruppen verrutschen nicht", 1, async () => {
      await start("grad");
      await probe("Leerzeile ist eine fehlende Messung", "grad", "T\n21\n\n20\n", "1=21 3=20", Z(2));
      await probe("auch gleich die erste", "grad", "T\n\n21\n", "2=21", Z(1));
      await probe("Einheitenzeile", "grad", "T\n°C\n21\n20\n", "1=21 2=20", Z(2));
      await probe("Leerzeilen am Ende", "grad", "T\r\r\n21\r\r\n20\r\r\n\r\r\n", "1=21 2=20", Z(2));
      await lies("wurf");
      await probe("zu lange Zeile", "wurf", "1;2;3\n1;1;1\n2;2;2;2\n3;3;3\n", "1=1|1|1 3=3|3|3", Z(2, " Zeile 3 hat zu viele Spalten."));
      await probe("Einheiten", "wurf", "1;2;3\n(V);(V);(V)\n1;1;1\n2;2;2\n", "1=1|1|1 2=2|2|2", Z(2));
      await probe("Überschrift mittendrin", "wurf", "1;2;3\n1;1;1\n1;2;3\n2;2;2\n", "1=1|1|1 2=2|2|2", Z(2));
      await probe("Nummer", "wurf", "Nr;1;2;3\n5;1;2;3\n2;4;5;6\n", "2=4|5|6 5=1|2|3", Z(2));
      await probe("Nummer, die es nicht gibt", "wurf", "Nr;1;2;3\n10;1;2;3\n2;4;5;6\n", "2=4|5|6", Z(2, " Zeile 2: Gruppe „10“ gibt es nicht."));
      await lies("tisch");
      await probe("Nummer bei Gruppen mit Namen", "tisch", "Nr;a;b\n2;1;2\n1;3;4\n", "Rot=3|4 Blau=1|2", Z(2));
    }, KLASSEN);

    await faelle("17 Vor den Ueberschriften", 1, async () => {
      await start("ohm");
      const o = (was, t, soll, s) => probe(was, "ohm", t, soll == null ? "1,5|2 2,5|3" : soll, s || Z(2));
      await o("Titel mit Komma", "Messung, 3. Mai\nI;U\n1,5;2\n2,5;3\n");
      await o("Kommentar", "# Logger 3\n# I, U\nI;U\n1,5;2\n2,5;3\n");
      await o("Angaben mit Zahlen", "MIN=\t0\t0\nMAX=\t1\t10\nSCALE=\t1\t1\nDEC=\t3\t3\nI / A\tU / V\n1,5\t2\n2,5\t3\n");
      await o("Zeilennummer zählt mit", "Titel\n\nI;U\n1;2\nx;3\n", "1|2 3", Z(2, " Nicht lesbar: 1, zuerst in Zeile 5."));
      await probe("nur Angaben: nichts geraten", "ohm", "MIN=\t0\nMAX=\t10\n0,1\t2\n", "1|2 3", "! messung.csv: Keine Spalte passt. Gesucht: I (A), Spannung (V).");
      await o("ohne Überschrift, erste Zelle leer", ";5\n1;6\n2;7\n", "5 1|6 2|7", Z(3, " Spalten der Reihe nach."));
      await lies("wurf");
      await probe("Titel vor Zahlen als Überschrift", "wurf", "Titel\n3;2;1\n30;20;10\n", "1=10|20|30", Z(1));
      await probe("eine Datenzeile wird kein Kopf", "wurf", "Uhr;a;b;c\n8:00;3;1;2\n8:01;4;4;4\n", "1=10|20|30", "! messung.csv: Keine Spalte passt. Gesucht: 1, 2, 3.");
    }, KLASSEN);

    await faelle("18 Neu begonnen", 1, async () => {
      await start("ohm");
      const reihe = (von, bis, d) => { let t = "I;U\n"; for (let i = von; i <= bis; i++) t += `${i};${d}\n`; return t; };
      await ev(`dateiText(${J(reihe(1, 30, 1))}); 1`);
      await gleich("30 Zeilen", `ein("ohm").length`, 30);
      await probe("neu, noch nie fest", "ohm", reihe(100, 102, 2), "100|2 101|2 102|2", Z(3), false);
      await probe("und wächst", "ohm", reihe(100, 104, 2), "100|2 101|2 102|2 103|2 104|2", Z(5), false);
      // Erst war nur die Überschrift da.
      await probe("nur die Überschrift: noch bleibt alles", "ohm", "I;U\n", "100|2 101|2 102|2 103|2 104|2", null, false);
      await probe("dann die neue Messung", "ohm", reihe(7, 8, 3), "7|3 8|3", Z(2), false);
      await probe("zweimal hintereinander kürzer", "ohm", reihe(7, 7, 3), "7|3 8|3", null, false);
      await probe("dann geht es doch", "ohm", reihe(7, 7, 3), "7|3", null, false);
      await probe("drei", "ohm", "I;U\n1;1\n2;2\n3;3\n", "1|1 2|2 3|3");
      await probe("Zeile 1 kurz unlesbar", "ohm", "I;U\nx;x\n2;2\n3;3\n", "2|2 3|3");
      await probe("sie steht wieder vorn", "ohm", "I;U\n1;1\n2;2\n3;3\n", "1|1 2|2 3|3");
      await ev(`frames.A.typstage.sammlung.ausblenden("ohm", ein("ohm")[2].id); 1`);
      await gleich("ausgeblendet", `werte("ohm")`, "1|1 2|2 3|3 aus");
      await probe("eine Zeile verbessert: sie bleibt es", "ohm", "I;U\n1;1\n2;5\n3;3\n", "1|1 2|5 3|3 aus");
      await probe("neue Messung: sie zählt", "ohm", "I;U\n7;7\n8;8\n9;9\n", "7|7 8|8 9|9");
    }, KLASSEN);

    await faelle("19 Eine andere Datei", 2, async () => {
      await start("ohm");
      await ev(`frames.A.typstage.sammlung.setze("ohm", { roh: { I: "50", U: "50" } }); 1`);
      await gleich("von Hand", `werte("ohm")`, "50|50");
      await probe("erste", "ohm", "I;U\n1;1\n2;2\n3;3\n", "50|50 1|1 2|2 3|3");
      await ev(`DATEI.ordner = "b"; auf("ohm", 1, "B"); 1`);
      await lies("ohm");
      await gleich("noch nichts gelesen, noch keine Frage", `gefragt()`, "");
      await probe("gleicher Name, anderer Ordner: nichts verschwindet", "ohm", "I;U\n9;9\n", "50|50 1|1 2|2 3|3 9|9");
      await gleich("fragt, wer wählte", `gefragt() + "/" + gefragt("B")`, "Die 3 Werte aus der vorigen Datei behalten?/"); await schlaf(450);
      await gleich("ersetzen", `antworte("ja")`, "Ersetzen");
      await gleich("von Hand bleibt", `werte("ohm")`, "50|50 9|9");
      await ev(`dateiText("I;U\\n9;9\\n8;8\\n"); 1`);
      await gleich("liest weiter", `werte("ohm")`, "50|50 9|9 8|8");
      await gleich("fragt nicht noch einmal", `gefragt()`, "");
      // Voll: Ersetzen macht Platz.
      await ev(`dateiText(zeilenBis(700)); 1`);
      await gleich("voll", `ein("ohm").length`, 500);
      await ev(`DATEI.name = "b.csv"; 1`); await lies("ohm");
      await ev(`dateiText("I;U\\n5;5\\n6;6\\n"); 1`);
      await gleich("fragt", `gefragt()`, "Die 499 Werte aus der vorigen Datei behalten?");
      await gleich("sagt es", `satz()`, "b.csv: 2 Zeilen, zuletzt UHR. Kein Platz mehr, höchstens 500 Werte."); await schlaf(450);
      await gleich("ersetzen", `antworte("ja")`, "Ersetzen");
      await gleich("jetzt ist Platz", `werte("ohm")`, "50|50 5|5 6|6");
      await gleich("am Pult", `werte("ohm", "B")`, "50|50 5|5 6|6");
      // Sieben volle Dateien, jedes Mal geleert.
      for (let i = 0; i < 4; i++) {
        await ev(`DATEI.name = "n${i}.csv"; frames.S.typstage.sammlung.leeren("ohm"); 1`); await lies("ohm");
        await ev(`dateiText(zeilenBis(500)); 1`); await gleich("gelesen " + i, `ein("ohm").length`, 500);
      }
      await ev(`frames.S.typstage.sammlung.leeren("ohm"); 1`);
      await gleich("Kennungen wachsen nicht", `alle("ohm") <= 1000`, true);
      // Die andere Sammlung
      await ev(`DATEI.name = "t.csv"; 1`); await lies("temp");
      await probe("temp", "temp", "T\n1\n", "1");
      await ev(`auf("ohm", 1); details(); 1`); await schlaf(450);
      await gleich("ohm wählen", `drueck("csv:waehle")`, true);
      await gleich("fragt", `gefragt()`, "Für „temp“ wird noch eine CSV-Datei gelesen. Beenden?");
      await gleich("temp liest noch", `frames.A.typstage.sammlung.lage().csv.id`, "temp"); await schlaf(450);
      await gleich("Beenden", `antworte("ja")`, "Beenden");
      await gleich("jetzt ohm", `frames.A.typstage.sammlung.lage().csv.id`, "ohm");
    }, KLASSEN);

    await faelle("20 Was man sieht", 1, async () => {
      await start("ohm");
      await probe("Anfang", "ohm", "I;U\n1;1\n2;2\n", "1|1 2|2");
      await gleich("Knopf", `werteKnopf()`, "2 pdf");
      await ev(`frames.A.typstage.pult.blatt(false); dateiStoer("weg"); 1`);
      await gleich("Störung bei geschlossenem Blatt", `werteKnopf()`, "2 warn");
      await ev(`geh("A", 9, 1); 1`);
      await gleich("auch auf einer Folie ohne Werte", `werteKnopf()`, "2 warn"); await schlaf(450);
      await gleich("und er führt hin", `drueck("werte")`, true);
      await gleich("Satz", `satz()`, "! messung.csv: Die Datei ist gerade nicht da. Die Werte bleiben.");
      await ev(`dateiStoer(""); 1`);
      await gleich("wieder gut", `werteKnopf()`, "2 pdf");
      await ev(`DATEI.zeit = new Date(2024, 4, 3, 9, 5).getTime() / 1000; dateiText("I;U\\n1;1\\n2;3\\n"); 1`);
      await gleich("alte Datei", `satz()`, "messung.csv: 2 Zeilen, zuletzt am 3. Mai." + NOCH);
      await ev(`DATEI.zeit = 0; auf("ohm", 1); 1`); await schlaf(300);
      // Wer unten steht, sieht auch die neue Zeile; wer weiter oben liest, bleibt dort.
      await ev(`L = function () { return D().querySelector("#ts-sp-blatt .ts-sp-wliste"); }; dateiText(zeilenBis(40)); 1`);
      await gleich("40", `ein("ohm", "A").length`, 40); await schlaf(200);
      await ev(`L().scrollTop = 1e6; dateiText(zeilenBis(45)); 1`);
      await gleich("45", `ein("ohm", "A").length`, 45); await schlaf(200);
      await gleich("rollt mit", `L().scrollHeight > L().clientHeight && L().scrollTop + L().clientHeight > L().scrollHeight - 4`, true);
      await ev(`L().scrollTop = 100; dateiText(zeilenBis(50)); 1`);
      await gleich("50", `ein("ohm", "A").length`, 50); await schlaf(200);
      await gleich("bleibt oben", `L().scrollTop`, 100);
      await ev(`details(); 1`); await schlaf(450);
      await gleich("Dateiname gut lesbar", `D().defaultView.getComputedStyle(knopf("csv:weiter")).opacity`, "1");
      await gleich("Beenden", `drueck("csv:beende")`, true);
      await gleich("Satz danach", `satz()`, "messung.csv: Wird nicht mehr gelesen. Die Werte bleiben.");
      await gleich("Knopf danach", `werteKnopf()`, "50 tab"); await schlaf(450);
      await ev(`drueck("ergebnis"); 1`);
      await gleich("bis zum nächsten Griff", `/gelesen/.test(satz())`, false);
    }, KLASSEN);

    await faelle("13 Groessen", 1, async () => {
      await start();
      // Zuletzt noch einmal das Handy mit der breiten Schrift von Linux; wo sie fehlt, ist es Verdana.
      for (const [b, h, breit] of [[390, 844], [844, 390], [1180, 820], [1440, 900], [390, 844, true]]) {
        const wo = b + "x" + h + (breit ? ", breite Schrift" : "");
        if (breit) await ev(`D().head.appendChild(Object.assign(D().createElement("style"), { textContent: '#ts-sp-blatt,#ts-sp-blatt *{font-family:"DejaVu Sans",Verdana!important}' })); 1`);
        await w.b.ruf("Emulation.setDeviceMetricsOverride", { width: b, height: h, deviceScaleFactor: 1, mobile: false });
        await ev(`D().defaultView.frameElement.style.cssText = "border:0;position:fixed;left:0;top:0;z-index:9;width:${b}px;height:${h}px"; DATEI.name = "Messreihe Kondensator Gruppe 4 (Kopie 2).csv"; 1`);
        await schlaf(400);
        await ev(`auf("ohm", 1); details(); 1`); await schlaf(450);
        const vorher = await ev(`plaetze()`);
        const klein = `[].filter.call(D().querySelectorAll("#ts-sp-blatt [data-t^=csv]"), function (e) { var r = e.getBoundingClientRect(); return r.width < 44 || r.height < 44 || e.scrollWidth > e.clientWidth + 1; }).length`;
        await gleich(wo + " wählen", `drueck("csv:waehle")`, true);
        await gleich(wo + " liest", `DATEI.lauf !== ""`, true);
        for (const t of [`dateiText("I;U\\n1;1\\n")`, `dateiText("I;U\\n1;1\\n-2;2\\n")`, `dateiText("I,U\\n1,1,1\\n")`, `DATEI.zeit = 1758000000; dateiText("I in mA;U\\n1;1000\\n"); DATEI.zeit = 0`, `dateiStoer("weg")`, `dateiStoer("")`]) {
          await ev(t + "; 1"); await schlaf(150);
          await gleich(wo + " nichts gerückt nach " + t, `plaetze()`, vorher);
          await gleich(wo + " Satz passt, " + t, `var p = D().querySelector(".ts-sp-wsatz"); p.scrollHeight <= p.clientHeight + 1 ? "" : p.textContent`, "");
          // Platz schafft nur der Dateiname: Das Ende sagt, was zu tun ist.
          if (/-2;2/.test(t)) await gleich(wo + " das Ende steht da", `/: 2 Zeilen, zuletzt .* I mindestens 0\\.$/.test(satz())`, true);
        }
        await gleich(wo + " Ziele", klein, 0);
        await schlaf(450);
        await gleich(wo + " beenden", `drueck("csv:beende")`, true);
        await gleich(wo + " zu Ende", `DATEI.lauf`, "");
        await gleich(wo + " nichts gerückt am Ende", `plaetze()`, vorher);
        await ev(`frames.S.typstage.sammlung.leeren("ohm"); 1`); await schlaf(200);
      }
    }, KLASSEN);
  } finally { await w.ende(); }
  urteil("Werte aus einer CSV-Datei", w.klagen, "gelesen, nachgelesen und beendet wie verlangt");
})().catch((e) => { console.error(e); process.exit(1); });
