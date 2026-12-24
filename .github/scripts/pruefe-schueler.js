// pruefe-schueler.js — Werte von Schülergeräten: Bühne und Pult, im Browser.
//
//   node .github/scripts/pruefe-schueler.js [--browser /pfad] [--nur "4 "]
//
// Bühne und Pult über die Weiche der App (`decklauf/weiche.js`), die Mac-App ist
// eine Attrappe, die schon vor dem Laden dasteht. Den echten Server und die Seite
// auf den iPads prüft `app/pruefe.sh`.
//
//    1 Ohne die App, in Safari also, steht im Werteblatt nichts davon; bei
//      Handzeichen auch mit ihr nicht
//    2 Öffnen vom Pult: Karte auf Bühne und Pult; der Plan nennt nur, was die
//      Klasse wissen darf, der Titel ist gekürzt, Lösung und Notiz fehlen
//    3 „Weiter“, `←`, Klick und Escape nehmen erst die Karte weg, gesammelt wird weiter
//    4 Wer gilt: frei, ersetzt, von früher, ausgeblendet, von Hand, ungültig
//    5 Dieselbe Abgabe dreimal, eine ältere danach: nichts ändert sich, alles quittiert
//    6 Verdeckt steht kein Wert im Saal; „Ergebnis zeigen“ beendet, danach „zu“
//    7 Weiter sammeln und Neu beginnen mit alten Werten, Zurückholen sperrt
//    8 „Gruppen heute: 6“: weder im Plan noch unter „fehlt“ steht die 7
//    9 Schwarz, eingefroren, Druck, Übersicht: keine Karte
//   10 Klassenwechsel, Leeren, Schließen, Ende: keine Gerätekennung im Dokument,
//      und keine Klasse bekommt etwas der anderen
//   11 Neuladen: derselbe Lauf geht weiter, die Karte bleibt zu, auch wenn erst das
//      Pult den Stand zurueckbringt
//   12 Kein Netz, spät antwortende App, von der App beendet: das Pult sagt es, und
//      Eintippen geht weiter
//   13 Noch kein iPad: nach 20 s „andere Adresse“, nach 30 s „Werte auf Zuruf?“
//   14 iPad lösen, neuer Code, Weitergeben
//   15 Viele Werte je iPad (`multiple`)
//   16 „Weiter“ bleibt unter dem Finger, während gesammelt wird; Tasten 44 px
//   18 Ein Doppeltipp auf „Ergebnis zeigen“ trifft nichts, was darunter erscheint
//   19 Ausgeblendetes steht in der Zeile und in der Eingabe; von Hand neu
//      Eingetragenes zaehlt wieder; am Knopf steht „!“, wenn etwas zu entscheiden ist
//   20 Beim Sammeln stehen die Gruppen vor dem Diagramm, „Werte“ oeffnet sie
//   21 Laden und Zeigen, waehrend gesammelt wird
//   22 Abgegebenes wird bald gesichert, Geleertes ausdruecklich gemeldet
//   23 Ein neuer Tag beendet die Sammlung
//   17 Ein Deck ohne Sammlung und eines vor dem Öffnen bekommt keinen Knoten
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };

const KOPF = `#import "@preview/typstage:0.6.0": *
#set text(lang: "de")
#show: presentation
`;
const LANG = "Wir werfen zusammen achtzig Mal und schreiben auf, was der Quader zeigt";
const DECK = KOPF + `
#let wurf = collection("wurf", fields: range(1, 4), groups: 7, total: 80)
#let ohm = collection("ohm", multiple: true, fields: (
  number-field("I", unit: [A], min: 0, axis: (0, 1)), number-field("U", unit: [V], min: 0, max: 99)))
#let team = collection("team", multiple: true, groups: ("Rot", "Blau"), fields: ("a",))
#let hand = collection("hand", fields: ("ja", "nein"))
== ${LANG}
#side-by-side(data-table(wurf, solution: [GEHEIMNIS]), bar-chart(wurf, percent: true))
#speaker-note[PRIVATNOTIZ]
== Ohm
#data-table(ohm, rows: 6)
== Team
#data-table(team, rows: 6)
== Hand
#data-table(hand)
== Ende
Schluss.
`;
const OHNE = KOPF + "\n== Eins\nNichts.\n";

const HELFER = `
var QR = @QR@;
var APPS = { ruf: [], adressen: ["192.168.178.123:8139", "10.0.0.7:8139"], warte: 10, nr: 0, lauf: "", offen: 0, fehler: "" };
var bruecke0 = bruecke;
bruecke = function (m) {
  if (m.tu !== "sammeln") return bruecke0(m);
  m = JSON.parse(JSON.stringify(m));
  APPS.ruf.push(m);
  var a = { ok: m.lauf === APPS.lauf && APPS.offen > 0 }, neu = m.was === "oeffne";
  if (neu && APPS.fehler) a = { fehler: APPS.fehler };
  else if (neu || m.was === "neuercode" && a.ok) {
    if (!neu || m.seit !== APPS.seit || !APPS.offen) APPS.lauf = "lauf" + ++APPS.nr;
    if (neu) APPS.seit = m.seit;
    APPS.offen = 1;
    a = { ok: true, lauf: APPS.lauf, code: "K7M4QX", adressen: APPS.adressen, qr: QR, i: 0, warnung: "" };
  } else if (m.was === "beende" && a.ok) APPS.offen = 0;
  else if (m.was === "adresse" && a.ok) a = { ok: true, qr: QR, i: m.i };
  return new Promise(function (r) { setTimeout(function () { r(a); }, APPS.warte); });
};
function rufe(was) { return APPS.ruf.filter(function (m) { return m.was === was; }); }
function letzter(was) { return rufe(was).pop() || {}; }
function nimm(art, d) { return frames.S.typstage.app.nimm(art, Object.assign({ lauf: APPS.lauf }, d)); }
// Eine Abgabe, zurueck kommt der Grund aus der Quittung.
function gib(g, n, werte, ger, mehr) {
  var roh = {}; werte.forEach(function (w, i) { roh[i + 1] = w; });
  ger = ger || "geraet0" + g;
  var war = rufe("quittung").length;
  nimm("abgabe", Object.assign({ id: ger + "-1", n: n, ger: ger, g: g, roh: roh }, mehr));
  var q = rufe("quittung").slice(war);
  return q.length !== 1 ? q.length + " Quittungen" : q[0].grund || "da";
}
function lage(o) { nimm("lage", Object.assign({ adressen: APPS.adressen, qr: QR, i: 0, da: 0, belegt: [], warnung: "" }, o)); }
function D(w) { return frames[w || "A"].document; }
function T(w) { return frames[w || "A"].typstage.sammlung; }
function K(w) { return frames[w || "S"].typstage.pruef.klasse(); }
function sml(n, w) { return K(w).dok.sammlungen[n] || { eintraege: {} }; }
function roh(e, n, w) { var x = sml(n || "wurf", w).eintraege[e]; return x && !x.weg ? Object.keys(x.roh).sort().map(function (f) { return x.roh[f]; }).join() : ""; }
function ein(e, n, w) { return sml(n || "wurf", w).eintraege[e] || {}; }
function phase(n, w) { return sml(n || "wurf", w).phase || ""; }
function geraete(w) { return (JSON.stringify(K(w).dok).match(/"(ger|ab)":/g) || []).length; }
function knopf(t, w) { return [].filter.call(D(w).querySelectorAll("#ts-speaker button"), function (b) {
  return b.getClientRects().length && b.textContent.trim().indexOf(t) === 0; })[0]; }
function drueck(t, w) { var b = knopf(t, w) || D(w).querySelector('.ts-sp-werte [data-t="' + t + '"]'); if (!b) return "kein " + t; if (b.disabled) return "aus " + t; b.click(); return true; }
function blatt(w) { var b = D(w).querySelector(".ts-sp-werte"); return b && !b.hidden ? b : null; }
function auf(w) { if (!blatt(w)) drueck("Werte", w); drueck("b:uebersicht", w); }
function zeile(w) { var z = blatt(w) && blatt(w).querySelector(".ts-sl-zeile"); return z ? [].map.call(z.children, function (x) { return x.textContent; }).join(" | ") : "nichts"; }
function werteknopf(w) { var k = knopf("Werte", w), s = k.querySelector("svg");
  return k.textContent + (s ? " Zeichen" : "") + (/iPads/.test(k.getAttribute("aria-label")) ? ", iPads" : ""); }
function stand(w) { var z = blatt(w) && blatt(w).querySelector(".ts-sl-stand"); return z ? z.textContent : ""; }
function saetze(w) { return [].map.call(blatt(w).querySelectorAll(".ts-sp-wliste > .ts-sp-wsatz"), function (x) { return x.textContent; }).join(" | "); }
function reihe(t, w) { var l = [].filter.call(blatt(w).querySelectorAll(".ts-sp-wzeile"), function (z) { return z.textContent.indexOf(t) === 0; })[0]; return l ? l.textContent : ""; }
// Zu sehen, und nicht nur im Baum: getroffen in der Mitte der Buehne.
function karte(w) {
  var k = D(w).getElementById("ts-einladung"), b = D(w).getElementById("ts-stage").getBoundingClientRect();
  if (!k || !k.getClientRects().length) return false;
  if (frames[w].getComputedStyle(k).visibility === "hidden" || +frames[w].getComputedStyle(k).opacity === 0) return false;
  var z = D(w).elementsFromPoint(b.left + b.width / 2, b.top + b.height / 2);
  return z.length > 0 && k.contains(z[0]);
}
function karten() { return [karte("S"), karte("A")].join(); }
function lesbar(h) { var t = [];
  h.querySelectorAll("*").forEach(function (x) {
    if (/^(script|style|template)$/i.test(x.tagName)) return;
    [].forEach.call(x.attributes, function (a) { if (/^(aria-|title|alt|data-|value|placeholder)/.test(a.name) && !/^data-da-(geo|def)$/.test(a.name)) t.push(a.value); });
    [].forEach.call(x.childNodes, function (n) { if (n.nodeType === 3) t.push(n.data); }); });
  return t.join("|"); }
function steht(z) { return lesbar(D("S").documentElement).indexOf(z) >= 0; }
function tippe(l) { l.split(" ").forEach(function (k) { D().activeElement.dispatchEvent(new frames.A.KeyboardEvent("keydown", { key: k, bubbles: true, cancelable: true })); }); }
// Die Uhr der Buehne laeuft schneller: Fristen ab zehn Sekunden kommen gleich.
function schnell(w) { var s = frames[w].setTimeout; frames[w].setTimeout = function (f, t) { return s.call(frames[w], f, t >= 10000 ? t / 40 : t); }; }
`;
// Ein echter Code aus `qrBits` der App, mit seinem einen Modul Rand.
const CODE = { n: 27, bits: (`
000000000000000000000000000
011111110101000010011111110
010000010110111000010000010
010111010111100111010111010
010111010001001010010111010
010111010101111010010111010
010000010001010000010000010
011111110101010101011111110
000000000000100110000000000
010011111101011000100101110
010101000000000110111111100
000001010001110100000010010
001000000100101001001011110
011001111100011010101100010
010111101010001101101100100
011010010001111011011111110
010000001010001110110101010
010101010101011011111111100
000000000101010001000101100
011111110111101111010111010
010000010101001111000111010
010111010100010001111100110
010111010111001000001011010
010111010001000101011001110
010000010001001000111110110
011111110110100101010110010
000000000000000000000000000
`).replace(/\s/g, "") };

const NUR = arg("--nur", ""), TEIL = arg("--teil", ""), TEILE = 4;
if (!NUR && !TEIL) {
  let offen = TEILE;
  for (let t = 1; t <= TEILE; t++) {
    require("child_process").spawn(process.execPath, [__filename, "--teil", String(t), ...process.argv.slice(2)], { stdio: "inherit" })
      .on("exit", (code) => {
        if (code) process.exitCode = 1;
        if (!--offen) console.log("Werte von Schülergeräten: " + (process.exitCode ? "Beanstandungen, siehe oben" : "angenommen, abgelehnt und beendet wie verlangt"));
      });
  }
} else (async () => {
  const meins = (name) => TEIL ? parseInt(name, 10) % TEILE === TEIL % TEILE : name.indexOf(NUR) === 0;
  const w = await weiche({ name: "schueler", deck: DECK, helfer: HELFER.replace("@QR@", JSON.stringify(CODE)), ablage: true, browser: arg("--browser"), nur: meins });
  const { ev, gleich, bleibt, faelle } = w;
  const KLASSEN = `ABLAGE.klassen = [{ id: "7a", name: "7a" }, { id: "7b", name: "7b" }]`;
  const waehle = async (k) => { await ev(`frames.A.typstage.klasse.waehle("${k}")`); await gleich("Klasse", `K("A").k`, k); await schlaf(200); };
  const oeffne = async () => { await ev(`auf(); drueck("iPads sammeln")`); await gleich("sammelt", `phase()`, "offen"); };
  const ort = (soll) => gleich("Folie", `ort("S") + " " + ort("A")`, soll + " " + soll);
  try {
    await faelle("1 nur, wo es geht", 1, async () => {
      await ev(`auf()`);
      await gleich("mit der App", `zeile()`, "iPads sammeln");
      await ev(`geh("S", 4, 1)`); await schlaf(400);
      await ev(`auf()`);
      await gleich("Handzeichen", `!!blatt() + zeile()`, "truenichts");
      const mit = w.dateien["/deck.html"][1];
      w.dateien["/deck.html"][1] = mit.replace("window.webkit = {", "window.keines = {");
      await w.neu("S"); await w.neu("A");
      await ev(`geh("S", 1, 1)`); await schlaf(400);
      await ev(`auf()`);
      await gleich("ohne die App", `!!blatt() + zeile()`, "truenichts");
      await gleich("und von aussen", `T().oeffne("wurf") && "" + APPS.ruf.length`, "0");
      w.dateien["/deck.html"][1] = mit;
    });

    await faelle("2 oeffnen", 1, async () => {
      await gleich("vorher kein Knoten", `!!D("S").getElementById("ts-einladung") + "" + !!D("A").getElementById("ts-einladung")`, "falsefalse");
      await oeffne();
      await gleich("Karte auf beiden", `karten()`, "true,true");
      await gleich("sie sagt", `D("S").getElementById("ts-einladung").getAttribute("aria-label")`, "Scannen. oder im Browser: 192.168.178.123:8139, Code K7M 4QX");
      await gleich("ein Pfad", `D("S").querySelectorAll("#ts-einladung path").length`, 1);
      await gleich("vor der Uhr, auf ihrer Stufe", `(function () { var k = D("S").getElementById("ts-einladung");
        return frames.S.getComputedStyle(k).zIndex + (k.compareDocumentPosition(D("S").getElementById("ts-clock")) & 4 ? " davor" : " dahinter"); })()`, "7 davor");
      await gleich("Nachricht", `Object.keys(rufe("oeffne")[0]).sort().join()`, "bekannt,geleert,id,k,plan,seit,tu,voll,was");
      await gleich("Plan", `Object.keys(rufe("oeffne")[0].plan).sort().join()`, "felder,gesamt,gruppen,komma,mehrfach,sprache,titel");
      await gleich("Felder", `Object.keys(rufe("oeffne")[0].plan.felder[0]).sort().join()`, "achse,e,ganz,l,max,min,n");
      await gleich("Inhalt", `(function () { var p = rufe("oeffne")[0].plan; return [p.gruppen.join(""), p.gesamt, p.komma, p.sprache, p.mehrfach, p.felder.length].join(" "); })()`, "1234567 80 , de false 3");
      await gleich("Titel gekürzt", `(function () { var t = rufe("oeffne")[0].plan.titel; return Array.from(t).length <= 60 && ${JSON.stringify(LANG)}.indexOf(t.slice(0, 40)) === 0; })()`, true);
      await gleich("nichts Privates", `/GEHEIMNIS|PRIVATNOTIZ/.test(JSON.stringify(APPS.ruf))`, false);
      // Ein Zeichen statt „· iPads“: Mit dem Wort brach die Leiste in zwei Zeilen.
      await gleich("der Knopf sagt es", `werteknopf()`, "Werte 0/7 Zeichen, iPads");
      await ev(`lage({ da: 6, belegt: [1, 3, 4, 5, 7] })`);
      await ev(`gib(1, 1, ["20", "30", "30"]); gib(3, 1, ["20", "30", "30"]); gib(4, 1, ["20", "30", "30"]); gib(5, 1, ["20", "30", "30"]); gib(7, 1, ["20", "30", "30"])`);
      await gleich("Zeile", `zeile()`, "6 iPads · fehlt: 2, 6 | QR-Code aus | Sammeln beenden");
      await ev(`drueck("QR-Code aus")`);
      await gleich("Karte weg", `karten()`, "false,false");
      await gleich("Zeile danach", `zeile()`, "6 iPads · fehlt: 2, 6 | QR-Code an | Sammeln beenden");
      await ev(`frames.A.typstage.board && 0; taste("A", "B", { shiftKey: true })`); await schlaf(400);
      await ev(`T().karte(true)`);
      await gleich("der Code schliesst die Tafel", `frames.S.typstage.pruef.klasse().dok && !D("S").querySelector("#ts-tafel[data-on]") && karten()`, "true,true");
    });

    await faelle("3 weiter nimmt erst die Karte", 1, async () => {
      await oeffne();
      for (const [was, tun] of [["Pfeil am Pult", `taste("A", "ArrowRight")`], ["zurueck", `taste("A", "ArrowLeft")`], ["Pfeil an der Buehne", `taste("S", "ArrowRight")`],
        ["Klick in den Saal", `D("S").getElementById("ts-einladung").click()`], ["Escape am Pult", `taste("A", "Escape")`], ["Escape an der Buehne", `taste("S", "Escape")`]]) {
        await ev(`T().karte(true)`);
        await gleich(was + ": Karte da", `karten()`, "true,true");
        await ev(tun);
        await gleich(was + ": weg", `karten()`, "false,false");
        await gleich(was + ": gesammelt wird weiter", `phase() + APPS.offen + !!blatt() + ort("S") + ort("A")`, "offen1true1.11.1");
      }
      await ev(`T().karte(true)`); await gleich("Karte da", `karten()`, "true,true");
      await ev(`geh("S", 3, 1)`);
      await gleich("ein Sprung schliesst sie", `karten() + ort("S") + phase()`, "false,false3.1offen");
      await ev(`geh("S", 1, 1)`); await ort("1.1");
      await ev(`T().karte(true)`); await gleich("Karte da", `karten()`, "true,true");
      await ev(`leitung("A", false)`); await schlaf(200);
      await ev(`taste("A", "ArrowRight")`); await schlaf(200);
      await gleich("ohne Leitung haengt nichts", `karte("A")`, false);
      await ev(`taste("A", "ArrowRight")`);
      await gleich("und es blaettert", `ort("A")`, "2.1");
    });

    await faelle("4 wer gilt", 1, async () => {
      // Von frueher: 5 vom iPad, 7 von Hand.
      await ev(`T().setze("wurf", { g: "7", roh: { 1: "70", 2: "1", 3: "9" } })`); await schlaf(200);
      await ev(`auf()`);
      await gleich("Knoepfe", `zeile()`, "Weiter sammeln | Neu beginnen");
      await ev(`drueck("Weiter sammeln")`); await gleich("offen", `phase()`, "offen");
      await gleich("voll", `rufe("oeffne")[0].voll.join()`, "7");
      await ev(`T().setze("wurf", { g: "2", roh: { 1: "21", 2: "22", 3: "37" } })`); await schlaf(200);
      await gleich("frei", `gib(1, 1, ["11", "12", "57"])`, "da");
      await gleich("steht", `roh("g:1") + ein("g:1").q`, "11,12,57app");
      await gleich("ersetzt, als Ganzes", `gib(1, 2, ["12", "12", "56"]) + roh("g:1")`, "da12,12,56");
      await gleich("anderes Geraet, dieselbe Gruppe", `gib(1, 1, ["13", "12", "55"], "geraetxx") + roh("g:1")`, "da13,12,55");
      await gleich("von Hand davor", `gib(7, 1, ["1", "1", "78"]) + roh("g:7")`, "gesperrt70,1,9");
      await gleich("von Hand waehrenddessen", `gib(2, 1, ["1", "2", "77"]) + roh("g:2")`, "gesperrt21,22,37");
      await gleich("am Pult ein Zeichen, ohne Zahlen", `/wollte ändern/.test(reihe("Gruppe 2")) && !/77/.test(reihe("Gruppe 2"))`, true);
      await ev(`drueck("x:g:2")`);
      await gleich("Zahlen beim Antippen", `blatt().querySelector(".ts-sp-wsatz").textContent`, "wollte ändern: 1 · 2 · 77");
      await ev(`drueck("b:uebersicht")`);
      // Geaendert von Hand.
      await gleich("Gruppe 4", `gib(4, 1, ["40", "20", "20"])`, "da");
      await ev(`T().setze("wurf", { g: "4", roh: { 1: "41" } })`); await gleich("von Hand", `ein("g:4").q`, "hand");
      await gleich("dann gilt die Hand", `gib(4, 2, ["44", "20", "20"]) + roh("g:4")`, "gesperrt41,20,20");
      await gleich("ausschreiben", `/Hand/.test(reihe("Gruppe 4")) && /iPad/.test(reihe("Gruppe 1"))`, true);
      // Ausgeblendet.
      await ev(`T().ausblenden("wurf", "g:1", true)`); await gleich("aus", `ein("g:1").st`, "aus");
      await gleich("nimmt an, bleibt aus", `gib(1, 2, ["14", "12", "54"], "geraetxx") + roh("g:1") + ein("g:1").st`, "da14,12,54aus");
      await gleich("steht oben", `blatt().querySelector(".ts-sp-wzeile").textContent.indexOf("neu, ausgeblendet") > 0`, true);
      await ev(`T().ausblenden("wurf", "g:1", false)`); await gleich("wieder da", `/neu, ausgeblendet/.test(blatt().textContent)`, false);
      // Von Hand geleert: frei.
      await ev(`T().setze("wurf", { g: "2", roh: { 1: null, 2: null, 3: null } })`); await gleich("leer", `roh("g:2")`, "");
      await gleich("geleert ist frei", `gib(2, 2, ["1", "2", "77"]) + roh("g:2")`, "da1,2,77");
      // Ungueltig.
      for (const [was, r, soll] of [["Text", `["x", "1", "1"]`, "zahl"], ["halb", `["1,5", "1", "1"]`, "ganz"], ["negativ", `["-1", "1", "1"]`, "klein"],
        ["zu gross", `["81", "1", "1"]`, "gross"], ["fehlt", `["1", "1"]`, "form"], ["Formel", `["=1+1", "1", "1"]`, "zahl"]])
        await gleich(was, `gib(3, 1, ${r}) + roh("g:3")`, soll);
      await gleich("Gruppe 8", `gib(8, 1, ["1", "1", "1"])`, "form");
      await gleich("alter Lauf", `gib(3, 1, ["1", "1", "1"], "", { lauf: "alt" }) + roh("g:3")`, "zu");
    });
    await faelle("4 von frueher", 1, async () => {
      await oeffne();
      await gleich("vom iPad", `gib(5, 1, ["50", "10", "20"])`, "da");
      await ev(`drueck("Sammeln beenden")`); await gleich("fertig", `phase()`, "fertig");
      await ev(`drueck("Weiter sammeln")`); await gleich("offen", `phase()`, "offen");
      await gleich("voll", `letzter("oeffne").voll.join()`, "5");
      await gleich("wird nicht ersetzt", `gib(5, 2, ["1", "1", "78"]) + roh("g:5")`, "belegt50,10,20");
    });

    await faelle("5 doppelt", 1, async () => {
      await oeffne();
      await ev(`gib(3, 2, ["20", "30", "30"])`);
      const r = await ev(`ein("g:3").r + " " + K().dok.rev`);
      await gleich("noch zweimal", `gib(3, 2, ["20", "30", "30"]) + gib(3, 2, ["20", "30", "30"])`, "dada");
      await gleich("aelter", `gib(3, 1, ["1", "30", "49"]) + roh("g:3")`, "da20,30,30");
      await gleich("nichts geschrieben", `ein("g:3").r + " " + K().dok.rev`, r);
      await gleich("alles quittiert", `rufe("quittung").map(function (q) { return q.id + q.n; }).join()`, "geraet03-12,geraet03-12,geraet03-12,geraet03-11");
      await gleich("ein Eintrag", `Object.keys(sml("wurf").eintraege).join()`, "g:3");
      await gleich("das Pult hat ihn", `roh("g:3", "wurf", "A")`, "20,30,30");
    });

    await faelle("6 verdeckt und zu", 1, async () => {
      await ev(`T().zeige("wurf")`); await schlaf(200);
      await ev(`T().oeffne("wurf")`); await gleich("verdeckt wieder", `phase() + sml("wurf").gezeigt`, "offenfalse");
      await ev(`gib(1, 1, ["7", "59", "14"]); gib(2, 1, ["7", "59", "14"])`);
      await ev(`T().karte(false)`); await schlaf(300);
      for (const z of ["59", "geraet"]) await gleich("im Saal steht " + z, `steht("${z}")`, false);
      await gleich("auch nicht im Quelltext", `/geraet0/.test(D("S").getElementById("ts-stage").innerHTML)`, false);
      await gleich("der Stand schon", `steht("2 von 7")`, true);
      await ev(`T().karte(true)`); await schlaf(200);
      await gleich("zeigen", `drueck("Ergebnis zeigen")`, true);
      await gleich("gezeigt, beendet, Karte weg", `sml("wurf").gezeigt + phase() + karten() + APPS.offen`, "truefertigfalse,false0");
      await gleich("zu", `gib(1, 2, ["10", "56", "14"]) + roh("g:1") + gib(6, 1, ["40", "20", "20"]) + roh("g:6")`, "zu7,59,14zu");
      await gleich("keine Kennung", `geraete("S") + geraete("A")`, 0);
      await gleich("ohne App-Lauf keine offene Phase", `(frames.A.typstage.kanal.sende("eintrag", { b: "sammlungen", id: "wurf", w: { phase: "offen" }, n: 900 }), phase())`, "fertig");
      await bleibt("auch spaeter nicht", `phase()`, "fertig", 300);
    });

    await faelle("7 weiter oder neu", 1, async () => {
      await oeffne();
      await ev(`gib(1, 1, ["20", "30", "30"]); gib(2, 1, ["21", "30", "29"]); drueck("Sammeln beenden")`); await gleich("fertig", `phase()`, "fertig");
      await ev(`auf()`);
      await gleich("Neu fragt", `drueck("Neu beginnen") && roh("g:1") + phase()`, "20,30,30fertig");
      await gleich("Rueckfrage", `drueck("Wirklich leeren?")`, true);
      await gleich("leer und offen", `phase() + roh("g:1") + roh("g:2") + letzter("oeffne").bekannt.length + letzter("oeffne").voll.length`, "offen00");
      await gleich("neue Werte", `gib(1, 1, ["1", "1", "78"], "neugeraet".slice(0, 8))`, "da");
      await gleich("Zurueckholen ist da", `drueck("Zurückholen")`, true);
      await gleich("Neues bleibt, Altes fuellt", `roh("g:1") + " " + roh("g:2")`, "1,1,78 21,30,29");
      await gleich("Zurueckgeholtes ist gesperrt", `gib(2, 1, ["2", "2", "76"], "neugera2") + roh("g:2")`, "gesperrt21,30,29");
      await gleich("das Neue nicht", `gib(1, 2, ["2", "1", "77"], "neugerae") + roh("g:1")`, "da2,1,77");
      // Waehrend des Sammelns geleert und zurueckgeholt.
      const vor = await ev(`rufe("plan").length`);
      await ev(`T().leeren("wurf")`); await gleich("leer", `roh("g:1")`, "");
      await gleich("die App erfaehrt es", `(rufe("plan").length > ${vor}) + "" + letzter("plan").bekannt.length + " " + letzter("plan").geleert.map(function (x) { return x.id + x.n; }).sort().join()`, "true0 neugerae-12");
      await ev(`T().zurueck("wurf")`);
      await gleich("zurueck", `roh("g:1") + ein("g:1").q`, "2,1,77hand");
      await gleich("gesperrt", `gib(1, 3, ["3", "1", "76"], "neugerae") + roh("g:1")`, "gesperrt2,1,77");
      await gleich("nie als aeltere Fassung gemeldet", `letzter("plan").bekannt.every(function (b) { return b.n >= 2; })`, true);
      await ev(`["3", "4", "5", "6", "7"].forEach(function (g) { T().setze("wurf", { g: g, roh: { 1: "80", 2: "0", 3: "0" } }); }); drueck("Sammeln beenden")`);
      await gleich("alle voll: nur noch neu", `zeile()`, "Neu beginnen");
    });

    await faelle("8 Gruppen heute", 1, async () => {
      await ev(`T().heute("wurf", 6)`); await schlaf(200);
      await oeffne();
      await gleich("Plan", `rufe("oeffne")[0].plan.gruppen.join("")`, "123456");
      await ev(`lage({ da: 1, belegt: [1] }); gib(1, 1, ["20", "30", "30"]); gib(3, 1, ["20", "30", "30"])`);
      await gleich("fehlt", `stand()`, "1 iPad · fehlt: 2, 4, 5, 6");
      await gleich("die 7 nicht", `gib(7, 1, ["1", "1", "1"]) + roh("g:7")`, "form");
      await ev(`T().heute("wurf", 5)`);
      await gleich("weniger erfaehrt die App", `JSON.stringify(letzter("plan").heute)`, `["1","2","3","4","5"]`);
      await gleich("fehlt nun", `stand()`, "1 iPad · fehlt: 2, 4, 5");
      await ev(`T().heute("wurf", 7); drueck("Sammeln beenden")`); await gleich("fertig", `phase()`, "fertig");
      await ev(`T().leeren("wurf")`); await schlaf(200);
      await ev(`drueck("iPads sammeln")`);
      await gleich("viele", `stand()`, "0 iPads · fehlen: 7");
    });

    await faelle("9 nicht zu sehen", 1, async () => {
      await oeffne();
      await gleich("da", `karten()`, "true,true");
      await ev(`taste("A", "b")`);
      await gleich("schwarz", `karte("S")`, false);
      await gleich("das Pult sagt es", `saetze()`, "Beamer ist schwarz");
      await ev(`taste("A", "b")`); await gleich("wieder hell", `karte("S")`, true);
      await ev(`taste("S", "o")`); await gleich("Uebersicht", `karte("S") + "" + D("S").querySelectorAll("#ts-overview .ts-sl-text").length`, "false0");
      await ev(`taste("S", "o")`); await gleich("Uebersicht zu", `karte("S")`, true);
      await ev(`T().karte(false)`); await gleich("aus", `karten()`, "false,false");
      await ev(`taste("A", "e")`); await schlaf(300);
      await ev(`T().karte(true)`);
      await gleich("eingefroren nur am Pult", `karten()`, "false,true");
      await bleibt("bleibt so", `karten()`, "false,true", 1300);
      await gleich("das Pult sagt es", `saetze()`, "eingefroren: Code erscheint beim Auftauen");
      await ev(`taste("A", "e")`); await gleich("aufgetaut", `karten()`, "true,true");
      await w.b.ruf("Emulation.setEmulatedMedia", { media: "print" });
      await gleich("gedruckt", `karten()`, "false,false");
      await w.b.ruf("Emulation.setEmulatedMedia", { media: "" });
      await gleich("wieder da", `karten()`, "true,true");
      await ev(`taste("A", "5")`);
      await ev(`frames.A.typstage.sammlung.karte(false)`);
    });

    await faelle("10 am Ende bleibt keine Kennung", 1, async () => {
      await waehle("7a"); await oeffne();
      await ev(`gib(1, 1, ["20", "30", "30"]); gib(2, 1, ["20", "30", "30"]); T().ausblenden("wurf", "g:2", true)`);
      await gleich("solange schon", `geraete() > 0 && ein("g:1").ger`, "geraet01");
      const lauf = await ev(`APPS.lauf`);
      await waehle("7b");
      await gleich("beendet", `letzter("beende").lauf + APPS.offen + karten()`, lauf + "0false,false");
      await gleich("7a in der Datei", `(function () { var d = dok("7a"); return d.sammlungen.wurf.phase + /"(ger|ab)":/.test(JSON.stringify(d)) + Object.keys(d.sammlungen.wurf.eintraege).length; })()`, "fertigfalse2");
      await schlaf(200);
      await gleich("unterwegs", `gib(3, 1, ["1", "1", "78"], "", { lauf: "${lauf}" }) + JSON.stringify(sml("wurf").eintraege)`, "zu{}");
      await ev(`auf()`); await gleich("7b beginnt leer", `zeile()`, "iPads sammeln");
      await ev(`drueck("iPads sammeln")`); await gleich("offen", `phase()`, "offen");
      await gleich("k", `letzter("oeffne").k`, "7b");
      await ev(`gib(4, 1, ["20", "30", "30"]); frames.A.typstage.klasse.leeren()`);
      await gleich("Klasse geleert", `APPS.offen + roh("g:4") + geraete()`, "00");
      await waehle("7a");
      await gleich("7a wie vorher", `roh("g:1") + roh("g:4") + ein("g:1").q + phase()`, "20,30,30appfertig");
      await ev(`T().oeffne("wurf")`); await gleich("offen", `phase()`, "offen");
      await ev(`gib(5, 1, ["20", "30", "30"])`);
      // Vor dem Neuladen eines neuen Exports sichert die App auch: Das beendet nichts.
      await gleich("nur gesichert", `(async function () { await frames.S.typstage.klasse.sichernJetzt(); return phase() + APPS.offen + dok("7a").sammlungen.wurf.phase; })()`, "offen1offen");
      await gleich("die App schliesst das Deck", `(async function () { lage({ zu: "app" }); await frames.S.typstage.klasse.sichernJetzt(); var d = dok("7a"); return d.sammlungen.wurf.phase + /"(ger|ab)":/.test(JSON.stringify(d)) + d.sammlungen.wurf.eintraege["g:5"].roh[1]; })()`, "fertigfalse20");
    }, KLASSEN);

    for (const klasse of ["", "7a"]) await faelle("11 neu geladen" + (klasse && ", mit Klasse"), 1, async () => {
      if (klasse) await waehle(klasse);
      await oeffne();
      await ev(`gib(1, 3, ["20", "30", "30"]); lage({ da: 1, belegt: [1] }); APPS.warte = 900`); await schlaf(900);
      const lauf = await ev(`APPS.lauf`);
      await w.laden("S");
      await gleich("solange keine Quittung", `(function () { var f = frames.S; if (!f.typstage || !f.typstage.sammlung) return ""; return f.typstage.app.nimm("abgabe", { lauf: "${lauf}", id: "geraet02-1", n: 1, ger: "geraet02", g: 2, roh: { 1: "20", 2: "30", 3: "30" } }) + rufe("quittung").length; })()`, "warte1", 8000);
      await w.bereit("S"); await schlaf(2200);
      await gleich("derselbe Lauf", `rufe("oeffne").length + APPS.lauf + (rufe("oeffne")[0].seit === rufe("oeffne")[1].seit)`, "2" + lauf + "true");
      await gleich("bekannt", `JSON.stringify(rufe("oeffne")[1].bekannt)`, `[{"id":"geraet01-1","n":3,"ger":"geraet01","g":1}]`);
      await gleich("nie beendet", `rufe("beende").length`, 0);
      await gleich("Karte bleibt zu", `karten()`, "false,false");
      await ev(`auf(); lage({ da: 2, belegt: [1, 2] })`);
      await gleich("es geht weiter", `gib(2, 1, ["20", "30", "30"]) + stand()`, "da2 iPads · fehlt: 3, 4, 5, 6, 7");
      await w.neu("A");
      await ev(`auf()`);
      await gleich("ein frisches Pult weiss es", `stand()`, "2 iPads · fehlt: 3, 4, 5, 6, 7");
      // Ohne die App gilt es als beendet, und nichts wird geschrieben.
      await ev(`APPS.warte = 10`);
      const mit = w.dateien["/deck.html"][1], text = await ev(`JSON.stringify(K().dok)`);
      w.dateien["/deck.html"][1] = mit.replace("window.webkit = {", "window.keines = {");
      await w.neu("S");
      await ev(`frames.S.typstage.klasse.laden(${JSON.stringify(text)}, { titel: 1, ersetzen: 1 })`); await schlaf(400);
      // Geladenes ist seit der Nachbesserung schon beim Laden beendet, darum „fertig“.
      await gleich("offen gespeichert, ohne die App", `phase() + JSON.stringify(T("S").lage().id) + zeile()`, "fertignullnichts");
      const rev = await ev(`K().dok.rev`);
      await bleibt("nichts geschrieben", `K().dok.rev`, rev, 900);
      await gleich("Zeigen geht", `T().zeige("wurf") && phase() + sml("wurf").gezeigt + geraete()`, "fertigtrue0");
      w.dateien["/deck.html"][1] = mit;
    }, klasse ? KLASSEN : "");

    await faelle("11 der Stand kommt erst vom Pult", 1, async () => {
      await oeffne();
      await ev(`gib(1, 1, ["20", "30", "30"])`);
      // Die Buehne kommt leer wieder, und solange klopft ein iPad an.
      await ev(`["schreib:?", "schreib:", "schreib:null", "schreib:undefined"].forEach(function (x) { ABLAGE.fehler[x] = "platz"; });
        ABLAGE.dok = {}; frames.S.localStorage.clear(); frames.S.sessionStorage.clear(); frames.S.Storage.prototype.setItem = function () {};
        window.GRUND = []; window.LAUF0 = APPS.lauf; leitung("A", false)`);
      await w.laden("S");
      await ev(`window.KLOPF = setInterval(function () { try {
          var g = frames.S.typstage.app.nimm("abgabe", { lauf: LAUF0, id: "geraet02-1", n: 1, ger: "geraet02", g: 2, roh: { 1: "20", 2: "30", 3: "30" } });
          if (GRUND[GRUND.length - 1] !== g) GRUND.push(g);
        } catch (x) {} }, 50)`);
      await schlaf(1200);
      await gleich("sie ist wirklich leer", `Object.keys(K().dok.sammlungen).length`, 0);
      await ev(`leitung("A", true)`);
      await gleich("nie ein Nein, dann ist es da", `GRUND.join()`, "warte,", 8000);
      await ev(`clearInterval(KLOPF)`);
      await gleich("beide Werte", `roh("g:1") + " " + roh("g:2") + phase() + rufe("beende").length`, "20,30,30 20,30,30offen0");
    });

    await faelle("12 wenn es nicht geht", 1, async () => {
      await ev(`APPS.fehler = "netz"; auf(); drueck("iPads sammeln")`);
      await gleich("kein Netz", `zeile() + " / " + saetze()`, "iPads sammeln / ! Kein Netz: Werte von Hand eintragen");
      await gleich("nichts offen", `phase() + karten()`, "false,false");
      await ev(`drueck("b:eingabe"); drueck("z:2"); drueck("z:0"); drueck("z:ok")`);
      await gleich("von Hand geht", `roh("g:1")`, "20");
      await ev(`APPS.fehler = ""; drueck("b:uebersicht"); drueck("Weiter sammeln")`); await gleich("offen", `phase()`, "offen");
      await ev(`lage({ warnung: "netz", adressen: [], qr: null })`);
      await gleich("im Lauf", `saetze()`, "! Kein Netz: Werte von Hand eintragen");
      await gleich("ohne Code keine Karte", `karten()`, "false,false");
      await ev(`lage({ warnung: "umzug", adressen: ["10.1.1.1:8140"], da: 2 })`);
      await gleich("umgezogen", `saetze()`, "! Adresse hat sich geändert: Code noch einmal zeigen");
      await ev(`T().karte(true)`);
      await gleich("neue Adresse", `D("S").querySelector(".ts-sl-adresse") && D("S").querySelector(".ts-sl-adresse").textContent`, "10.1.1.1:8140");
      await ev(`lage({ zu: "zeit" })`);
      await gleich("von der App beendet", `phase() + saetze() + karten()`, "fertigSammlung beendetfalse,false");
      // Die Buehne ist zu: Am Netz liegt es dann nicht.
      await ev(`APPS.fehler = "zu"; drueck("Weiter sammeln")`); await schlaf(200);
      await gleich("ohne Buehne", `phase() + saetze()`, "fertigSammlung beendet");
      await ev(`APPS.fehler = ""`);
      // Die App antwortet nie rechtzeitig: spaeter Geoeffnetes geht wieder zu.
      await ev(`schnell("S"); APPS.warte = 900; drueck("Weiter sammeln")`);
      await gleich("solange kein zweiter Druck", `[].every.call(blatt().querySelectorAll(".ts-sl-zeile button"), function (b) { return b.disabled; })`, true, 200);
      await gleich("aufgegeben", `saetze() + phase()`, "! Kein Netz: Werte von Hand eintragenfertig");
      await gleich("und wieder geschlossen", `APPS.offen`, 0);
    });

    await faelle("13 noch keines da", 1, async () => {
      await ev(`schnell("S")`);
      await oeffne();
      await gleich("sofort nichts", `saetze() + !!knopf("andere Adresse")`, "false", 100);
      await gleich("dann eine andere Adresse", `saetze() + !!knopf("andere Adresse")`, "true", 900);
      await gleich("dann der Zuruf", `saetze()`, "Noch kein iPad da. Werte auf Zuruf?");
      await ev(`drueck("andere Adresse")`);
      await gleich("gewechselt", `letzter("adresse").i + D("S").querySelector(".ts-sl-adresse").textContent`, "110.0.0.7:8139");
      await gleich("die Frist beginnt neu", `saetze() + !!knopf("andere Adresse")`, "false", 400);
      await gleich("und laeuft wieder ab", `saetze()`, "Noch kein iPad da. Werte auf Zuruf?");
      await ev(`lage({ i: 1, da: 1, belegt: [1] })`);
      await gleich("eines da", `saetze() + !!knopf("andere Adresse")`, "false");
    });

    await faelle("14 loesen und neuer Code", 1, async () => {
      await oeffne();
      await ev(`gib(3, 1, ["20", "30", "30"]); lage({ da: 2, belegt: [3, 6] })`);
      await gleich("auch leere Gruppen", `/iPad lösen/.test(reihe("Gruppe 6")) && !/ausblenden/.test(reihe("Gruppe 6"))`, true);
      await ev(`drueck("b:eingabe")`);
      await gleich("iPad-Zeichen", `[].map.call(blatt().querySelectorAll('.ts-sp-wreihe [data-t^="e:"]'), function (b) { return b.querySelector("svg") ? 1 : 0; }).join("")`, "0010010");
      await ev(`drueck("b:uebersicht"); drueck("sl:l3")`);
      await gleich("geloest", `letzter("loese").g + roh("g:3") + JSON.stringify(ein("g:3").ger) + /iPad lösen/.test(reihe("Gruppe 3"))`, "320,30,30undefinedfalse");
      await gleich("ein anderes darf", `gib(3, 1, ["10", "40", "30"], "anderes1") + roh("g:3")`, "da10,40,30");
      const lauf = await ev(`APPS.lauf`);
      await ev(`drueck("Neuer Code")`); await gleich("fragt", `rufe("neuercode").length`, 0, 200);
      await ev(`drueck("sl:code")`);
      await gleich("neuer Lauf", `APPS.lauf !== "${lauf}" && T().lage().lauf === APPS.lauf && karten()`, "true,true");
      await gleich("Werte bleiben", `roh("g:3") + JSON.stringify(ein("g:3").ger)`, "10,40,30undefined");
      await gleich("der alte Code nicht", `gib(3, 2, ["1", "1", "78"], "anderes1", { lauf: "${lauf}" })`, "zu");
      await gleich("neu gewaehlt gilt", `gib(3, 1, ["11", "39", "30"], "drittes1") + roh("g:3")`, "da11,39,30");
      await ev(`drueck("Weitergeben erlauben")`);
      await gleich("weitergeben", `letzter("plan").weitergeben + drueckt()`.replace("drueckt()", `blatt().querySelector('[data-t="sl:weiter"]').getAttribute("aria-pressed")`), "truetrue");
    });

    await faelle("15 viele Werte je iPad", 1, async () => {
      await ev(`T().setze("ohm", { roh: { I: "0,1", U: "1" } }); geh("S", 2, 1)`); await schlaf(400);
      await ev(`auf(); drueck("Weiter sammeln")`); await gleich("offen", `phase("ohm")`, "offen");
      await gleich("Plan", `(function () { var o = letzter("oeffne"); return o.plan.gruppen + " " + o.plan.mehrfach + o.voll.length + JSON.stringify(o.plan.felder[0].achse); })()`, "null true0[0,1]");
      await ev(`function messe(id, n, I, U) { return gib(null, n, [], "messgera", { id: "messgera-" + id, g: undefined, roh: { I: I, U: U } }); }`);
      await gleich("drei", `messe(1, 1, "0,2", "2") + messe(2, 1, "0,3", "3") + messe(1, 2, "0,25", "2")`, "dadada");
      await ev(`lage({ da: 1 })`);
      await gleich("Zeile", `stand()`, "1 iPad · 3 Werte");
      await gleich("ersetzt nur seinen", `roh("messgera-1", "ohm") + " " + roh("messgera-2", "ohm")`, "0,25,2 0,3,3");
      await gleich("zu gross", `messe(3, 1, "0,2", "100")`, "gross");
      await ev(`geh("S", 3, 1)`); await schlaf(400);
      await ev(`auf(); drueck("iPads sammeln")`); await gleich("die zweite", `phase("ohm") + phase("team")`, "fertigoffen");
      await gleich("mit Namen", `gib(2, 1, [], "teamgera", { roh: { a: "5" } }) + ein("teamgera-1", "team").g + roh("teamgera-1", "team")`, "daBlau5");
      await ev(`lage({ da: 1, belegt: [2] })`);
      await gleich("loesen", `/iPad lösen/.test(blatt().textContent)`, true);
    });

    await faelle("16 nichts rueckt", 1, async () => {
      for (const [b, h] of [[1180, 820], [1180, 728], [820, 1180], [1440, 900]]) {
        await ev(`(function () { var f = D().defaultView.frameElement; f.style.cssText = "border:0;position:fixed;left:0;top:0;width:${b}px;height:${h}px"; })()`);
        await schlaf(400);
        const ort = `(function () { var r = D().querySelector(".ts-sp-weiter") || knopf("Weiter"); r = r.getBoundingClientRect(); return [r.left, r.top, r.width, r.height].map(Math.round).join(); })()`;
        await ev(`auf()`); await schlaf(200);
        const vor = await ev(ort), zeilen = await ev(`D().querySelector(".ts-sp-zusatzzeile").hidden`);
        await ev(`drueck("iPads sammeln")`); await gleich("offen", `phase()`, "offen"); await schlaf(200);
        await gleich("Weiter bei " + b, ort, vor);
        await ev(`lage({ da: 7, belegt: [1, 2, 3, 4, 5, 6, 7] }); [1, 2, 3, 4, 5].forEach(function (g) { gib(g, 1, ["20", "30", g === 3 ? "29" : "30"]); }); drueck("QR-Code aus")`); await schlaf(300);
        await gleich("mit Werten", ort, vor);
        await gleich("alle Tasten 44", `[].filter.call(blatt().querySelectorAll("button"), function (x) { var r = x.getBoundingClientRect(); return r.width && (r.width < 44 || r.height < 44); }).map(function (x) { return x.textContent; }).join()`, "");
        await gleich("nichts ragt hinaus", `(function () { var b = blatt().getBoundingClientRect(); return [].filter.call(blatt().querySelectorAll(".ts-sp-wliste button"), function (x) { var r = x.getBoundingClientRect(); return r.right > b.right + 1 || r.left < b.left - 1; }).map(function (x) { return x.textContent; }).join(); })()`, "");
        await gleich("eine Zeile wie zuvor", `D().querySelector(".ts-sp-zusatzzeile").hidden`, zeilen);
        const bar = await ev(`knopf("Werte").getBoundingClientRect().width`);
        await ev(`T().setze("wurf", { g: "3", roh: { 3: "30" } })`); await schlaf(300);
        await gleich("der Knopf bleibt so breit", `knopf("Werte").getBoundingClientRect().width`, bar);
        await ev(`drueck("Sammeln beenden")`); await gleich("fertig", `phase()`, "fertig");
        await ev(`T().leeren("wurf")`); await schlaf(300);
        await gleich("danach", ort, vor);
        await ev(`taste("A", "Escape")`); await schlaf(200);
      }
    });

    await faelle("18 Doppeltipp auf Ergebnis zeigen", 1, async () => {
      await w.b.ruf("Emulation.setDeviceMetricsOverride", { width: 1600, height: 1300, deviceScaleFactor: 1, mobile: false });
      for (const [b, h] of [[1180, 820], [820, 1180]]) {
        await ev(`(function () { var f = D().defaultView.frameElement; f.style.cssText = "border:0;position:fixed;left:0;top:0;width:${b}px;height:${h}px;z-index:9"; })()`);
        await ev(`[1, 2, 3, 4, 5].forEach(function (g) { T().setze("wurf", { g: "" + g, roh: { 1: "20", 2: "30", 3: "30" } }); })`); await schlaf(300);
        await ev(`auf()`); await schlaf(300);
        // Der Knopf in der Leiste und, wo er dort nicht steht, der im Blatt.
        const p = await ev(`(function () { var r = knopf("Ergebnis zeigen").getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; })()`);
        const klick = async (n) => { for (const type of ["mousePressed", "mouseReleased"]) await w.b.ruf("Input.dispatchMouseEvent", { type, x: p[0], y: p[1], button: "left", clickCount: n }); };
        await klick(1); await schlaf(150); await klick(2);
        await gleich("gezeigt, und nichts sonst bei " + b, `sml("wurf").gezeigt + [1, 2, 3, 4, 5].map(function (g) { return ein("g:" + g).st || "ok"; }).join()`, "trueok,ok,ok,ok,ok", 400);
        await schlaf(600);
        await ev(`blatt() || auf()`);
        await ev(`drueck("Ergebnis verbergen")`); await gleich("danach geht jeder Knopf wieder", `sml("wurf").gezeigt`, false);
        await ev(`T().leeren("wurf")`); await schlaf(300);
        await ev(`taste("A", "Escape")`); await schlaf(200);
      }
    });

    await faelle("19 ausgeblendet", 1, async () => {
      await oeffne();
      await ev(`gib(1, 1, ["20", "30", "29"]); gib(2, 1, ["20", "30", "30"]); T().ausblenden("wurf", "g:1", true)`); await schlaf(200);
      await gleich("die Zeile nennt sie", `stand()`, "0 iPads · fehlt: 3, 4, 5, 6, 7 · ausgeblendet: 1");
      await gleich("eine Abgabe blendet nicht ein", `gib(1, 2, ["20", "30", "30"]) + ein("g:1").st`, "daaus");
      await gleich("aber der Knopf ruft", `/!/.test(knopf("Werte").textContent)`, true);
      await ev(`T().ausblenden("wurf", "g:1", false)`);
      await gleich("dann nicht mehr", `/!/.test(knopf("Werte").textContent)`, false);
      await ev(`T().ausblenden("wurf", "g:1", true)`); await gleich("wieder aus", `ein("g:1").st`, "aus");
      await ev(`drueck("x:g:1")`);
      await gleich("in der Eingabe steht es", `/ausgeblendet/.test(blatt().querySelector(".ts-sp-wsatz").textContent)`, true);
      await ev(`T().setze("wurf", { g: "1", roh: { 1: "21", 2: "29", 3: "30" } })`);
      await gleich("von Hand Eingetragenes zaehlt", `roh("g:1") + ein("g:1").st`, "21,29,30ok");
      // Ein iPad wollte aendern, was von Hand steht: auch das ruft.
      await gleich("wollte aendern", `gib(1, 3, ["1", "1", "78"]) + /!/.test(knopf("Werte").textContent)`, "gesperrttrue");
    });

    await faelle("20 beim Sammeln zuerst die Gruppen", 1, async () => {
      await ev(`(function () { var f = D().defaultView.frameElement; f.style.cssText = "border:0;position:fixed;left:0;top:0;width:1180px;height:820px"; })()`);
      await ev(`T().karte(false); auf()`); await oeffne();
      await ev(`T().karte(false); lage({ da: 7, belegt: [1, 2, 3, 4, 5, 6, 7] }); [1, 2, 3, 4, 5].forEach(function (g) { gib(g, 1, ["20", "30", "30"]); })`); await schlaf(300);
      await gleich("vor dem Diagramm", `(function () { var z = blatt().querySelector(".ts-sp-wzeile"), d = blatt().querySelector(".ts-sp-wbild"); return !!d && !!(z.compareDocumentPosition(d) & 4); })()`, true);
      await gleich("die ersten vier im Bild", `(function () { var l = blatt().querySelector(".ts-sp-wliste").getBoundingClientRect(); return [].filter.call(blatt().querySelectorAll(".ts-sp-wzeile"), function (z) { return z.getBoundingClientRect().bottom <= l.bottom; }).length >= 4; })()`, true);
      await ev(`blatt().querySelector(".ts-sp-wliste").scrollTop = 200`); await schlaf(100);
      await gleich("die Zeile mit den iPads bleibt oben", `(function () { var l = blatt().querySelector(".ts-sp-wliste").getBoundingClientRect(), z = blatt().querySelector(".ts-sl-zeile").getBoundingClientRect(); return Math.abs(z.top - l.top) <= 1; })()`, true);
      await ev(`taste("A", "Escape")`); await gleich("zu", `!!blatt()`, false);
      await ev(`drueck("Werte")`);
      await gleich("„Werte“ öffnet die Übersicht", `!!blatt().querySelector(".ts-sl-zeile")`, true);
      await ev(`taste("A", "Escape"); T().zeige("wurf")`); await gleich("fertig", `phase()`, "fertig"); await schlaf(600);
      await ev(`drueck("Werte")`);
      await gleich("sonst die Eingabe", `!!blatt().querySelector(".ts-sp-wzahlen")`, true);
    });

    await faelle("21 laden und zeigen, waehrend gesammelt wird", 1, async () => {
      await waehle("7a"); await oeffne();
      await ev(`gib(1, 1, ["20", "30", "30"])`);
      const text = await ev(`JSON.stringify(K().dok)`);
      await gleich("nur gefragt, nichts beendet", `frames.S.typstage.klasse.laden(${JSON.stringify(text)}, { titel: 1 }).then(function () { return phase() + APPS.offen; })`, "offen1");
      await ev(`drueck("Ergebnis zeigen")`); await gleich("fertig", `phase()`, "fertig");
      const n = await ev(`rufe("oeffne").length`);
      await ev(`frames.S.typstage.klasse.laden(${JSON.stringify(text)}, { titel: 1, ersetzen: 1 })`);
      await gleich("Geladenes geht nicht von selbst auf", `phase() + (rufe("oeffne").length - ${n}) + APPS.offen + geraete()`, "fertig000", 1200);
      await ev(`auf(); APPS.warte = 900; drueck("Weiter sammeln")`); await schlaf(200);
      await ev(`T().zeige("wurf")`); await gleich("gezeigt", `sml("wurf").gezeigt`, true);
      await schlaf(1100);
      await gleich("das spaete Oeffnen verdeckt nichts mehr", `sml("wurf").gezeigt + phase() + APPS.offen`, "truefertig0");
    }, KLASSEN);

    await faelle("22 was die Buehne beim Absturz verlor", 1, async () => {
      await waehle("7a"); await oeffne();
      await schlaf(700);
      const t = Date.now();
      await ev(`window.TROPF = setInterval(function () { TN = (window.TN || 0) + 1; gib(TN % 7 + 1, TN, ["20", "30", "30"]); }, 300)`);
      await gleich("Abgegebenes steht bald in der Datei", `Object.keys((dok("7a").sammlungen.wurf || { eintraege: {} }).eintraege).length > 0`, true, 2000);
      const ms = Date.now() - t; await ev(`clearInterval(TROPF)`);
      if (ms > 1900) w.klagen.push("22: erst nach " + ms + " ms gesichert");
      await schlaf(300);
      // Was gerade von einem iPad kam, meldet die Buehne nicht als neu.
      const p = await ev(`rufe("plan").length`);
      await ev(`gib(1, 900, ["21", "30", "29"])`); await schlaf(200);
      await gleich("eine Abgabe schickt keinen Plan", `rufe("plan").length`, p);
      await gleich("Geleertes nennt sie ausdruecklich", `(T().setze("wurf", { g: "1", roh: { 1: null, 2: null, 3: null } }), (letzter("plan").geleert || []).length)`, 1, 1500);
      await gleich("und es bleibt weg", `JSON.stringify(letzter("plan").geleert[0])`, `{"id":"geraet01-1","n":900}`);
      await gleich("wieder eingetragen: nicht mehr geleert", `(T().setze("wurf", { g: "1", roh: { 1: "5", 2: "5", 3: "5" } }), roh("g:1") + ("ab" in ein("g:1")))`, "5,5,5false");
    }, KLASSEN);

    await faelle("23 ein neuer Tag beendet", 1, async () => {
      await waehle("7a"); await oeffne();
      await ev(`gib(1, 1, ["20", "30", "30"])`);
      await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + 86400000)`);
      await gleich("beendet, auch in der App", `APPS.offen + karten()`, "0false,false", 4000);
      await gleich("in der Datei ohne Kennung", `(function () { var d = dok("7a"); return d.sammlungen.wurf.phase + /"(ger|ab)":/.test(JSON.stringify(d)) + d.sammlungen.wurf.eintraege["g:1"].roh[1]; })()`, "fertigfalse20", 4000);
    }, KLASSEN);

    w.dateien["/deck.html"] && await (async () => {
      if (!meins("17 ")) return;
      const o = await weiche({ name: "schueler-ohne", deck: OHNE, helfer: HELFER.replace("@QR@", "null"), ablage: true, browser: arg("--browser") });
      try {
        await o.faelle("17 Deck ohne Sammlung", 1, async () => {
          await o.gleich("kein Knoten", `["S", "A"].map(function (f) { return D(f).querySelectorAll('#ts-einladung,[class*="ts-sl-"]').length; }).join() + APPS.ruf.length`, "0,00");
          await o.gleich("wirft nicht", `(nimm("abgabe", { id: "x" }), nimm("lage", {}), nimm("lage"), T().oeffne("x"))`, false);
        });
      } finally { w.klagen.push(...o.klagen); await o.ende(); }
    })();
  } finally { await w.ende(); }
  urteil("Werte von Schülergeräten, Teil " + (TEIL || NUR), w.klagen, "gut");
})();
