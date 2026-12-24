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
//   13 Noch kein iPad: nach 60 s „Werte auf Zuruf eintippen?“; andere Adresse
//   14 iPad freigeben, neuer Code, Weitergeben
//   15 Viele Werte je iPad (`multiple`)
//   16 „Weiter“ bleibt unter dem Finger, während gesammelt wird; Tasten 44 px
//   18 Ein Doppeltipp auf „Ergebnis zeigen“ trifft nichts, was darunter erscheint
//   19 Ausgeblendetes steht in der Zeile und in der Eingabe; von Hand neu
//      Eingetragenes zaehlt wieder; am Knopf steht „!“, wenn etwas zu entscheiden ist
//   20 Was ankommt, baut das Blatt nicht um; „Werte“ öffnet immer dasselbe
//   21 Laden und Zeigen, waehrend gesammelt wird
//   22 Abgegebenes wird bald gesichert, Geleertes ausdruecklich gemeldet
//   23 Ein neuer Tag beendet die Sammlung
//   17 Ein Deck ohne Sammlung und eines vor dem Öffnen bekommt keinen Knoten
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const { SAMMELAPP } = require("./decklauf/sammelapp.js");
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
== Zwei auf einmal
#side-by-side(data-table(collection("links", fields: ("a",), groups: 2)), data-table(collection("rechts", fields: ("a",), groups: 2)))
`;
const OHNE = KOPF + "\n== Eins\nNichts.\n";

const HELFER = `
function D(w) { return frames[w || "A"].document; }
function T(w) { return frames[w || "A"].typstage.sammlung; }
function K(w) { return frames[w || "S"].typstage.pruef.klasse(); }
function sml(n, w) { return K(w).dok.sammlungen[n] || { eintraege: {} }; }
function roh(e, n, w) { var x = sml(n || "wurf", w).eintraege[e]; return x && !x.weg ? Object.keys(x.roh).sort().map(function (f) { return x.roh[f]; }).join() : ""; }
function ein(e, n, w) { return sml(n || "wurf", w).eintraege[e] || {}; }
function phase(n, w) { return sml(n || "wurf", w).phase || ""; }
function geraete(w) { return (JSON.stringify(K(w).dok).match(/"(ger|ab)":/g) || []).length; }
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
function drueck(t, w) { var b = /^w-/.test(t) ? blatt(w) && blatt(w).querySelector("[data-k=" + t + "]") : knopf(t, w) || D(w).querySelector('.ts-sp-werte [data-t="' + t + '"]'); if (!b) return "kein " + t; if (b.disabled) return "aus " + t; b.click(); return true; }
function blatt(w) { var b = D(w).querySelector("#ts-sp-blatt:not([hidden]) .ts-sp-werte"); return b && !b.hidden ? b : null; }
function auf(w) { if (!blatt(w)) drueck("Werte", w); }
// Die beiden Knoepfe im Fuss: „iPads sammeln“ und „QR-Code“.
function fuss(w) { return blatt(w) ? ["w-ipads", "w-qr"].map(function (k) { k = blatt(w).querySelector("[data-k=" + k + "]");
  return k.disabled ? "blass" : k.hasAttribute("data-saal") ? "vorn" : k.getAttribute("aria-pressed") === "true" ? "an" : "aus"; }).join(" ") : "nichts"; }
function werteknopf(w) { var k = knopf("Werte", w), s = k.querySelector("svg");
  return wert(w) + (s ? " Zeichen " + k.dataset.zeichen : "") + (k.hasAttribute("data-ipads") ? ", iPads" : ""); }
function leiste() { return [].map.call(D().querySelectorAll(".ts-sp-leiste button"), function (b) { var r = b.getBoundingClientRect(); return [r.left, r.top, r.width, r.height].map(Math.round).join(); }).join(" "); }
function satz(w) { var p = blatt(w) && D(w).querySelector("#ts-sp-blatt .ts-sp-wsatz"); return p ? p.textContent : ""; }
function kopf(w) { return D(w).querySelector(".ts-sp-wstand").textContent; }
function reihe(id, w) { return blatt(w).querySelector('.ts-sp-wzeile[data-id="' + id + '"]'); }
// Rechts in der Zeile: Zeichen oder Wort, und was ein Vorleser dazu sagt.
function zustand(id, w) { var z = reihe(id, w); z = z && z.lastChild; return z ? (z.dataset.zeichen || z.textContent) + "|" + (z.getAttribute("aria-label") || "") : "keine Zeile"; }
function details(an) { if (!an === blatt().hasAttribute("data-det")) drueck("w-details"); }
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
function kleiner(b, h) { D().defaultView.frameElement.style.cssText = "border:0;position:fixed;left:0;top:0;width:" + b + "px;height:" + h + "px"; }
function schnell(w) { var s = frames[w].setTimeout; frames[w].setTimeout = function (f, t) { return s.call(frames[w], f, t >= 10000 ? t / 40 : t); }; }
`;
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
  const w = await weiche({ name: "schueler", deck: DECK, helfer: SAMMELAPP + HELFER, ablage: true, browser: arg("--browser"), nur: meins });
  const { ev, gleich, bleibt, faelle } = w;
  const KLASSEN = `ABLAGE.klassen = [{ id: "7a", name: "7a" }, { id: "7b", name: "7b" }]`;
  const waehle = async (k) => { await ev(`frames.A.typstage.klasse.waehle("${k}")`); await gleich("Klasse", `K("A").k`, k); await schlaf(200); };
  // So groß, dass das Blatt neben der Folie steht: Am Handy läge es auf ihr.
  const gross = () => ev(`D().defaultView.frameElement.style.cssText = "border:0;position:fixed;left:0;top:0;width:1180px;height:820px"`);
  const oeffne = async () => { await gross(); await ev(`auf(); drueck("w-ipads")`); await gleich("sammelt", `phase()`, "offen"); };
  const ort = (soll) => gleich("Folie", `ort("S") + " " + ort("A")`, soll + " " + soll);
  try {
    await faelle("1 nur, wo es geht", 1, async () => {
      await ev(`auf()`);
      await gleich("mit der App", `fuss() + satz()`, "aus blassNoch keine Werte. Ein Feld antippen, oder „iPads sammeln“ zeigt vorn den QR-Code.");
      await ev(`geh("S", 4, 1)`); await schlaf(400);
      await ev(`auf()`);
      await gleich("Handzeichen", `!!blatt() + fuss()`, "trueblass blass");
      const mit = w.dateien["/deck.html"][1];
      w.dateien["/deck.html"][1] = mit.replace("window.webkit = {", "window.keines = {");
      await w.neu("S"); await w.neu("A");
      await ev(`geh("S", 1, 1)`); await schlaf(400);
      await ev(`auf()`);
      await gleich("ohne die App", `fuss() + satz()`, "blass blassEin Feld antippen und eintippen. iPads gehen nur mit der Typstage-App am Mac.");
      await gleich("und von aussen", `T().oeffne("wurf") && "" + APPS.ruf.length`, "0");
      w.dateien["/deck.html"][1] = mit;
    });

    await faelle("2 oeffnen", 1, async () => {
      await gleich("vorher kein Knoten", `!!D("S").getElementById("ts-einladung") + "" + !!D("A").getElementById("ts-einladung")`, "falsefalse");
      await oeffne();
      await gleich("Karte auf beiden", `karten()`, "true,true");
      await gleich("sie sagt", `D("S").getElementById("ts-einladung").getAttribute("aria-label")`, "Scannen und Zahlen eintragen. oder im Browser: 192.168.178.123:8139, Code K7M 4QX");
      await gleich("zu lesen", `[].map.call(D("S").querySelectorAll("#ts-einladung .ts-sl-text > *"), function (x) { return x.textContent; }).slice(1).join(" | ")`, "Scannen und Zahlen eintragen | oder im Browser: | 192.168.178.123:8139 | Code | K7M 4QX | 0 von 7 Gruppen da");
      await gleich("QR-Code groß, daneben der Titel", `(function () { var k = D("S").getElementById("ts-einladung"), b = k.getBoundingClientRect(), q = k.querySelector("svg").getBoundingClientRect();
        return (q.width >= Math.min(b.width * .38, b.height * .6)) + "" + (${JSON.stringify(LANG)}.indexOf(k.querySelector(".ts-sl-text > *").textContent.slice(0, 30)) === 0); })()`, "truetrue");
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
      await gleich("der Knopf sagt es", `werteknopf()`, "0/7 Zeichen tablet, iPads");
      await ev(`lage({ da: 6, belegt: [1, 3, 4, 5, 7] })`);
      await ev(`gib(1, 1, ["20", "30", "30"])`);
      await gleich("die Karte zaehlt mit", `D("S").querySelector(".ts-sl-da").textContent`, "1 von 7 Gruppen da");
      await ev(`gib(3, 1, ["20", "30", "30"]); gib(4, 1, ["20", "30", "30"]); gib(5, 1, ["20", "30", "30"]); gib(7, 1, ["20", "30", "30"])`);
      await gleich("Satz, Kopf und Fuss", `satz() + " | " + kopf() + " | " + fuss()`, "6 iPads da. Es fehlen die Gruppen 2, 6. | 5 von 7 · K7M 4QX | an vorn");
      await ev(`drueck("w-qr")`);
      await gleich("Karte weg", `karten()`, "false,false");
      await gleich("danach", `fuss()`, "an aus");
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
      await gleich("Fuss", `fuss()`, "aus blass");
      await ev(`drueck("w-ipads")`); await gleich("offen", `phase()`, "offen");
      await gleich("voll", `rufe("oeffne")[0].voll.join()`, "7");
      await ev(`T().setze("wurf", { g: "2", roh: { 1: "21", 2: "22", 3: "37" } })`); await schlaf(200);
      await gleich("frei", `gib(1, 1, ["11", "12", "57"])`, "da");
      await gleich("steht", `roh("g:1") + ein("g:1").q`, "11,12,57app");
      await gleich("ersetzt, als Ganzes", `gib(1, 2, ["12", "12", "56"]) + roh("g:1")`, "da12,12,56");
      await gleich("anderes Geraet, dieselbe Gruppe", `gib(1, 1, ["13", "12", "55"], "geraetxx") + roh("g:1")`, "da13,12,55");
      await gleich("von Hand davor", `gib(7, 1, ["1", "1", "78"]) + roh("g:7")`, "gesperrt70,1,9");
      await gleich("von Hand waehrenddessen", `gib(2, 1, ["1", "2", "77"]) + roh("g:2")`, "gesperrt21,22,37");
      await gleich("am Pult ein Zeichen, ohne Zahlen", `zustand("g:2")`, "!|iPad meldet");
      await ev(`drueck("f:g:2:0")`);
      await gleich("Zahlen beim Antippen", `satz()`, "! Gruppe 2: iPad meldet 1 · 2 · 77");
      // Geaendert von Hand.
      await gleich("Gruppe 4", `gib(4, 1, ["40", "20", "20"])`, "da");
      await ev(`T().setze("wurf", { g: "4", roh: { 1: "41" } })`); await gleich("von Hand", `ein("g:4").q`, "hand");
      await gleich("dann gilt die Hand", `gib(4, 2, ["44", "20", "20"]) + roh("g:4")`, "gesperrt41,20,20");
      await gleich("ohne Zahlen, bis man es antippt", `zustand("g:4")`, "!|iPad meldet");
      // Ein Tipp auf das Zeichen fragt; abgelehnt bleibt es stehen, uebernommen gilt es.
      const zeichen = `(function () { reihe("g:4").lastChild.click(); return gefragt(); })()`;
      await gleich("das Zeichen fragt", zeichen, "Gruppe 4: iPad meldet 44 · 20 · 20");
      await ev(`D().querySelector(".ts-sp-nachfrage button").click()`);
      await gleich("Abbrechen laesst alles", `gefragt() + roh("g:4") + zustand("g:4")`, "41,20,20!|iPad meldet");
      await ev(zeichen); await gleich("Uebernehmen", `ja()`, true);
      await gleich("gilt, und die Frage ist weg", `roh("g:4") + zustand("g:4")`, "44,20,2084 !|84 von 80, 4 zu viel");
      await gleich("das Zeichen fragt nicht mehr", `(function () { reihe("g:4").lastChild.click(); return gefragt(); })()`, "");
      // Ausgeblendet.
      await ev(`T().ausblenden("wurf", "g:1", true)`); await gleich("aus", `ein("g:1").st`, "aus");
      await gleich("nimmt an, bleibt aus", `gib(1, 2, ["14", "12", "54"], "geraetxx") + roh("g:1") + ein("g:1").st`, "da14,12,54aus");
      await gleich("und steht da", `zustand("g:1")`, "–|neu, zählt nicht mit");
      await ev(`T().ausblenden("wurf", "g:1", false)`); await gleich("wieder da", `zustand("g:1")`, "haken|gültig");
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
      await ev(`drueck("w-ipads"); ja()`); await gleich("fertig", `phase()`, "fertig");
      await ev(`drueck("w-ipads")`); await gleich("offen", `phase()`, "offen");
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
      await gleich("zeigen fragt, weil welche fehlen", `drueck("Ergebnis zeigen") + gefragt()`, "trueEs fehlen noch 5 Gruppen. Sammeln beenden und Ergebnis zeigen?");
      await gleich("solange bleibt alles", `phase() + sml("wurf").gezeigt`, "offenfalse");
      await gleich("ja", `ja()`, true);
      await gleich("gezeigt, beendet, Karte weg", `sml("wurf").gezeigt + phase() + karten() + APPS.offen`, "truefertigfalse,false0");
      await gleich("zu", `gib(1, 2, ["10", "56", "14"]) + roh("g:1") + gib(6, 1, ["40", "20", "20"]) + roh("g:6")`, "zu7,59,14zu");
      await gleich("keine Kennung", `geraete("S") + geraete("A")`, 0);
      await gleich("ohne App-Lauf keine offene Phase", `(frames.A.typstage.kanal.sende("eintrag", { b: "sammlungen", id: "wurf", w: { phase: "offen" }, n: 900 }), phase())`, "fertig");
      await bleibt("auch spaeter nicht", `phase()`, "fertig", 300);
    });

    await faelle("7 weiter oder neu", 1, async () => {
      await oeffne();
      await ev(`gib(1, 1, ["20", "30", "30"]); gib(2, 1, ["21", "30", "29"]); drueck("w-ipads"); ja()`); await gleich("fertig", `phase()`, "fertig");
      await ev(`["3", "4", "5", "6", "7"].forEach(function (g) { T().setze("wurf", { g: g, roh: { 1: "80", 2: "0", 3: "0" } }); })`); await gleich("alle voll", `satz()`, "Alle Gruppen sind da. „Ergebnis“ zeigt es der Klasse.");
      await gleich("dann fragt es", `drueck("w-ipads") + gefragt() + roh("g:1") + phase()`, "trueAlle Gruppen haben schon Werte. Alle leeren und neu sammeln?20,30,30fertig");
      await gleich("Rueckfrage", `ja()`, true);
      await gleich("leer und offen", `phase() + roh("g:1") + roh("g:2") + letzter("oeffne").bekannt.length + letzter("oeffne").voll.length`, "offen00");
      await gleich("neue Werte", `gib(1, 1, ["1", "1", "78"], "neugeraet".slice(0, 8))`, "da");
      await gleich("Zurueckholen ist da", `(details(true), drueck("zurueck"))`, true);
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
      await ev(`["3", "4", "5", "6", "7"].forEach(function (g) { T().setze("wurf", { g: g, roh: { 1: "80", 2: "0", 3: "0" } }); }); drueck("w-ipads"); ja()`);
      await gleich("alle voll: nur noch neu", `drueck("w-ipads") + gefragt()`, "trueAlle Gruppen haben schon Werte. Alle leeren und neu sammeln?");
    });

    await faelle("8 Gruppen heute", 1, async () => {
      await ev(`T().heute("wurf", 6)`); await schlaf(200);
      await oeffne();
      await gleich("Plan", `rufe("oeffne")[0].plan.gruppen.join("")`, "123456");
      await ev(`lage({ da: 1, belegt: [1] }); gib(1, 1, ["20", "30", "30"]); gib(3, 1, ["20", "30", "30"])`);
      await gleich("fehlt", `satz()`, "1 iPad da. Es fehlen die Gruppen 2, 4, 5, 6.");
      await gleich("die 7 nicht", `gib(7, 1, ["1", "1", "1"]) + roh("g:7")`, "form");
      await ev(`T().heute("wurf", 5)`);
      await gleich("weniger erfaehrt die App", `JSON.stringify(letzter("plan").heute)`, `["1","2","3","4","5"]`);
      await gleich("fehlt nun", `satz()`, "1 iPad da. Es fehlen die Gruppen 2, 4, 5.");
      await ev(`T().heute("wurf", 7); drueck("w-ipads"); ja()`); await gleich("fertig", `phase()`, "fertig");
      await ev(`T().leeren("wurf")`); await schlaf(200);
      await ev(`drueck("w-ipads")`);
      await gleich("noch nichts", `satz()`, "Der QR-Code steht vorn. Noch kein iPad da.");
    });

    await faelle("9 nicht zu sehen", 1, async () => {
      await oeffne();
      await gleich("da", `karten()`, "true,true");
      await ev(`taste("A", "b")`);
      await gleich("schwarz", `karte("S")`, false);
      await gleich("das Pult sagt es", `satz()`, "Der Beamer ist schwarz, der QR-Code verdeckt.");
      await ev(`taste("A", "b")`); await gleich("wieder hell", `karte("S")`, true);
      await ev(`taste("S", "o")`); await gleich("Uebersicht", `karte("S") + "" + D("S").querySelectorAll("#ts-overview .ts-sl-text").length`, "false0");
      await ev(`taste("S", "o")`); await gleich("Uebersicht zu", `karte("S")`, true);
      await ev(`T().karte(false)`); await gleich("aus", `karten()`, "false,false");
      await ev(`taste("A", "e")`); await schlaf(300);
      await ev(`T().karte(true)`);
      await gleich("eingefroren nur am Pult", `karten()`, "false,true");
      await bleibt("bleibt so", `karten()`, "false,true", 1300);
      await gleich("das Pult sagt es", `satz()`, "Der Beamer ist eingefroren. Der QR-Code kommt beim Lösen.");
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
      await ev(`auf()`); await gleich("7b beginnt leer", `fuss() + kopf()`, "aus blass0 von 7");
      await ev(`drueck("w-ipads")`); await gleich("offen", `phase()`, "offen");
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
      await gleich("es geht weiter", `gib(2, 1, ["20", "30", "30"]) + satz()`, "da2 iPads da. 5 Gruppen fehlen noch.");
      await w.neu("A");
      await ev(`auf()`);
      await gleich("ein frisches Pult weiss es", `satz()`, "2 iPads da. 5 Gruppen fehlen noch.");
      // Ohne die App gilt es als beendet, und nichts wird geschrieben.
      await ev(`APPS.warte = 10`);
      const mit = w.dateien["/deck.html"][1], text = await ev(`JSON.stringify(K().dok)`);
      w.dateien["/deck.html"][1] = mit.replace("window.webkit = {", "window.keines = {");
      await w.neu("S");
      await ev(`frames.S.typstage.klasse.laden(${JSON.stringify(text)}, { titel: 1, ersetzen: 1 })`); await schlaf(400);
      // Geladenes ist seit der Nachbesserung schon beim Laden beendet, darum „fertig“.
      await gleich("offen gespeichert, ohne die App", `phase() + JSON.stringify(T("S").lage().id) + (auf(), fuss())`, "fertignullblass blass");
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
      await ev(`APPS.fehler = "netz"; auf(); drueck("w-ipads")`);
      await gleich("kein Netz", `fuss() + satz()`, "aus blass! Kein Netz. Werte von Hand eintippen.");
      await gleich("nichts offen", `phase() + karten()`, "false,false");
      await ev(`drueck("w-tippen"); drueck("z:2"); drueck("z:0"); drueck("z:ok")`);
      await gleich("von Hand geht", `roh("g:1")`, "20");
      await ev(`APPS.fehler = ""; drueck("w-ipads")`); await gleich("offen", `phase()`, "offen");
      await ev(`lage({ warnung: "netz", adressen: [], qr: null })`);
      await gleich("im Lauf", `satz()`, "! Kein Netz. Werte von Hand eintippen.");
      await gleich("ohne Code keine Karte", `karten()`, "false,false");
      await ev(`lage({ warnung: "umzug", adressen: ["10.1.1.1:8140"], da: 2 })`);
      await gleich("umgezogen", `satz()`, "! Die Adresse ist neu. QR-Code noch einmal zeigen.");
      await ev(`T().karte(true)`);
      await gleich("neue Adresse", `D("S").querySelector(".ts-sl-adresse") && D("S").querySelector(".ts-sl-adresse").textContent`, "10.1.1.1:8140");
      await ev(`lage({ zu: "zeit" })`);
      await gleich("von der App beendet", `phase() + satz() + karten()`, "fertigSammeln ist beendet. 7 Gruppen fehlen noch.false,false");
      // Die Buehne ist zu: Am Netz liegt es dann nicht.
      await ev(`APPS.fehler = "zu"; drueck("w-ipads")`); await schlaf(200);
      await gleich("ohne Buehne", `phase() + satz()`, "fertigSammeln ist beendet. 7 Gruppen fehlen noch.");
      await ev(`APPS.fehler = ""`);
      // Die App antwortet nie rechtzeitig: spaeter Geoeffnetes geht wieder zu.
      await ev(`schnell("S"); APPS.warte = 900; drueck("w-ipads")`);
      await gleich("solange kein zweiter Druck", `drueck("w-ipads") + " " + rufe("oeffne").length`, "true "  + (await ev(`rufe("oeffne").length`)), 0);
      await gleich("aufgegeben", `satz() + phase()`, "! Kein Netz. Werte von Hand eintippen.fertig");
      await gleich("und wieder geschlossen", `APPS.offen`, 0);
    });

    await faelle("13 noch keines da", 1, async () => {
      await ev(`schnell("S")`);
      await oeffne();
      await gleich("sofort", `satz()`, "Der QR-Code steht vorn. Noch kein iPad da.", 100);
      await gleich("nach einer Minute der Zuruf", `satz()`, "Noch kein iPad da. Werte auf Zuruf eintippen?", 2500);
      await ev(`details(true)`);
      await gleich("eine andere Adresse steht in den Einzelheiten", `drueck("sl:adresse")`, true);
      await gleich("gewechselt", `letzter("adresse").i + D("S").querySelector(".ts-sl-adresse").textContent`, "110.0.0.7:8139");
      await gleich("die Frist beginnt neu", `satz()`, "Der QR-Code steht vorn. Noch kein iPad da.", 400);
      await gleich("und laeuft wieder ab", `satz()`, "Noch kein iPad da. Werte auf Zuruf eintippen?", 2500);
      await ev(`lage({ i: 1, da: 1, belegt: [1] })`);
      await gleich("eines da", `satz()`, "Der QR-Code steht vorn. 1 iPad da.");
    });

    await faelle("14 loesen und neuer Code", 1, async () => {
      await oeffne();
      await ev(`gib(3, 1, ["20", "30", "30"]); lage({ da: 2, belegt: [3, 6] })`);
      await gleich("iPad-Zeichen auch bei leeren Gruppen", `[3, 6, 7].map(function (g) { return zustand("g:" + g); }).join()`, "haken|gültig,tablet|iPad,|");
      await ev(`drueck("f:g:6:0")`);
      await gleich("eine leere Gruppe: freigeben ja, zaehlt nicht", `["frei", "zaehlt"].map(function (t) { return blatt().querySelector("[data-t=" + t + "]").disabled; }).join()`, "false,true");
      await ev(`drueck("f:g:3:0"); drueck("frei")`);
      await gleich("freigegeben", `letzter("loese").g + roh("g:3") + JSON.stringify(ein("g:3").ger) + drueck("frei")`, "320,30,30undefinedaus frei");
      await gleich("ein anderes darf", `gib(3, 1, ["10", "40", "30"], "anderes1") + roh("g:3")`, "da10,40,30");
      const lauf = await ev(`APPS.lauf`);
      await ev(`details(true); drueck("sl:code")`); await gleich("fragt", `rufe("neuercode").length`, 0, 200);
      await ev(`ja()`);
      await gleich("neuer Lauf", `APPS.lauf !== "${lauf}" && T().lage().lauf === APPS.lauf && karten()`, "true,true");
      await gleich("Werte bleiben", `roh("g:3") + JSON.stringify(ein("g:3").ger)`, "10,40,30undefined");
      await gleich("der alte Code nicht", `gib(3, 2, ["1", "1", "78"], "anderes1", { lauf: "${lauf}" })`, "zu");
      await gleich("neu gewaehlt gilt", `gib(3, 1, ["11", "39", "30"], "drittes1") + roh("g:3")`, "da11,39,30");
      await ev(`details(true); drueck("sl:weiter")`);
      await gleich("weitergeben", `letzter("plan").weitergeben + drueckt()`.replace("drueckt()", `blatt().querySelector('[data-t="sl:weiter"]').getAttribute("aria-pressed")`), "truetrue");
    });

    await faelle("15 viele Werte je iPad", 1, async () => {
      await ev(`T().setze("ohm", { roh: { I: "0,1", U: "1" } }); geh("S", 2, 1)`); await schlaf(400);
      await ev(`auf(); drueck("w-ipads")`); await gleich("offen", `phase("ohm")`, "offen");
      await gleich("Plan", `(function () { var o = letzter("oeffne"); return o.plan.gruppen + " " + o.plan.mehrfach + o.voll.length + JSON.stringify(o.plan.felder[0].achse); })()`, "null true0[0,1]");
      await ev(`function messe(id, n, I, U) { return gib(null, n, [], "messgera", { id: "messgera-" + id, g: undefined, roh: { I: I, U: U } }); }`);
      await gleich("drei", `messe(1, 1, "0,2", "2") + messe(2, 1, "0,3", "3") + messe(1, 2, "0,25", "2")`, "dadada");
      await ev(`lage({ da: 1 })`);
      await gleich("Zeile", `satz()`, "1 iPad da. 3 Werte. Die Klasse sieht noch nichts.");
      await gleich("ersetzt nur seinen", `roh("messgera-1", "ohm") + " " + roh("messgera-2", "ohm")`, "0,25,2 0,3,3");
      await gleich("zu gross", `messe(3, 1, "0,2", "100")`, "gross");
      await ev(`geh("S", 3, 1)`); await schlaf(400);
      await ev(`auf(); drueck("w-ipads")`); await gleich("es laeuft immer nur eine: fragt", `gefragt()`, "Sammeln beenden? Wer noch nicht abgegeben hat, muss danach neu scannen."); await ev(`ja()`); await gleich("die zweite", `phase("ohm") + phase("team")`, "fertigoffen");
      await gleich("mit Namen", `gib(2, 1, [], "teamgera", { roh: { a: "5" } }) + ein("teamgera-1", "team").g + roh("teamgera-1", "team")`, "daBlau5");
      await ev(`lage({ da: 1, belegt: [2] })`); await schlaf(200);
      await gleich("freigeben", `"" + drueck("f:teamgera-1:0") + drueck("frei")`, "truetrue");
    });

    await faelle("16 nichts rueckt", 1, async () => {
      for (const [b, h] of [[1180, 820], [1180, 728], [820, 1180], [1440, 900]]) {
        await ev(`(function () { var f = D().defaultView.frameElement; f.style.cssText = "border:0;position:fixed;left:0;top:0;width:${b}px;height:${h}px"; })()`);
        await schlaf(400);
        const ort = `(function () { var r = D().querySelector(".ts-sp-weiter") || knopf("Weiter"); r = r.getBoundingClientRect(); return [r.left, r.top, r.width, r.height].map(Math.round).join(); })()`;
        await ev(`auf()`); await schlaf(200);
        const vor = await ev(ort), zeilen = await ev(`leiste()`);
        await ev(`drueck("w-ipads")`); await gleich("offen", `phase()`, "offen"); await schlaf(200);
        await gleich("Weiter bei " + b, ort, vor);
        await ev(`lage({ da: 7, belegt: [1, 2, 3, 4, 5, 6, 7] }); [1, 2, 3, 4, 5].forEach(function (g) { gib(g, 1, ["20", "30", g === 3 ? "29" : "30"]); }); drueck("w-qr")`); await schlaf(300);
        await gleich("mit Werten", ort, vor);
        await gleich("alle Tasten 44", `[].filter.call(blatt().querySelectorAll("button"), function (x) { var r = x.getBoundingClientRect(); return r.width && (r.width < 44 || r.height < 44); }).map(function (x) { return x.textContent; }).join()`, "");
        await gleich("nichts ragt hinaus", `(function () { var b = blatt().getBoundingClientRect(); return [].filter.call(blatt().querySelectorAll(".ts-sp-wliste button"), function (x) { var r = x.getBoundingClientRect(); return r.right > b.right + 1 || r.left < b.left - 1; }).map(function (x) { return x.textContent; }).join(); })()`, "");
        await gleich("kein Knopf der Leiste rückt", `leiste()`, zeilen);
        const bar = await ev(`knopf("Werte").getBoundingClientRect().width`);
        await ev(`T().setze("wurf", { g: "3", roh: { 3: "30" } })`); await schlaf(300);
        await gleich("der Knopf bleibt so breit", `knopf("Werte").getBoundingClientRect().width`, bar);
        await ev(`drueck("w-ipads"); ja()`); await gleich("fertig", `phase()`, "fertig");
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
      await gleich("die Zeile nennt sie", `zustand("g:1") + " " + satz()`, "–|zählt nicht mit Noch kein iPad da. 5 Gruppen fehlen noch.");
      await gleich("eine Abgabe blendet nicht ein", `gib(1, 2, ["20", "30", "30"]) + ein("g:1").st`, "daaus");
      await gleich("aber der Knopf ruft", `/!/.test(wert())`, true);
      await ev(`T().ausblenden("wurf", "g:1", false)`);
      await gleich("dann nicht mehr", `/!/.test(wert())`, false);
      await ev(`T().ausblenden("wurf", "g:1", true)`); await gleich("wieder aus", `ein("g:1").st`, "aus");
      await ev(`drueck("f:g:1:0")`);
      await gleich("in der Eingabe steht es", `blatt().querySelector("[data-t=zaehlt]").getAttribute("aria-pressed")`, "false");
      await ev(`T().setze("wurf", { g: "1", roh: { 1: "21", 2: "29", 3: "30" } })`);
      await gleich("von Hand Eingetragenes zaehlt", `roh("g:1") + ein("g:1").st`, "21,29,30ok");
      // Ein iPad wollte aendern, was von Hand steht: auch das ruft.
      await gleich("wollte aendern", `gib(1, 3, ["1", "1", "78"]) + /!/.test(wert())`, "gesperrttrue");
    });

    await faelle("24 zwei Sammlungen, zwei Pulte", 2, async () => {
      const wahl = (p) => `D("${p}").querySelector(".ts-sp-wkopf [aria-pressed=true]").textContent`;
      await gross(); await ev(`geh("S", 6, 1)`); await schlaf(400);
      await ev(`auf(); D().querySelector('#ts-sp-blatt [data-t="s:rechts"]').click()`); await gleich("gewaehlt", wahl("A"), "rechts");
      await ev(`drueck("w-ipads")`); await gleich("sammelt", `phase("rechts") + phase("links")`, "offen");
      await ev(`auf("B")`); await gleich("das andere Pult oeffnet die laufende", wahl("B"), "rechts");
      await w.neu("B"); await ev(`auf("B")`); await gleich("auch neu geladen", wahl("B"), "rechts");
      await ev(`D("B").querySelector('#ts-sp-blatt [data-t="s:links"]').click()`); await gleich("wer waehlt, bleibt dort", wahl("B"), "links");
    });

    await faelle("20 das Blatt bleibt, wie es ist", 1, async () => {
      // Kein Umschalten mehr: Werte, die ankommen, bauen nichts um, und wer rollt, bleibt da.
      await oeffne();
      const lage = `[".ts-sp-wliste", ".ts-sp-wfuss", '[data-id="g:1"]', ".ts-sp-wbild", "[data-k=w-ipads]", "[data-k=w-details]"].map(function (x) { var r = blatt().querySelector(x).getBoundingClientRect(); return [r.left, r.top, r.width].map(Math.round).join(); }).join(" ")`;
      await ev(`gib(1, 1, ["20", "30", "30"])`); await schlaf(300);
      const vor = await ev(lage);
      await ev(`T().karte(false); lage({ da: 7, belegt: [1, 2, 3, 4, 5, 6, 7] }); [2, 3, 4, 5].forEach(function (g) { gib(g, 1, ["20", "30", g === 4 ? "29" : "30"]); })`); await schlaf(300);
      await gleich("nichts rueckt", lage, vor);
      const zeilen = `(function () { var l = blatt().querySelector(".ts-sp-wliste").getBoundingClientRect(); return [].filter.call(blatt().querySelectorAll(".ts-sp-wzeile"), function (z) { return z.getBoundingClientRect().bottom <= l.bottom + 1; }).length; })()`;
      await gleich("alle Gruppen zugleich", zeilen, 7);
      // Hochkant steht das Diagramm daneben. Quer ist dafuer kein Platz, dort liegt es unter „Details“.
      await ev(`kleiner(820, 1180)`); await schlaf(400);
      await gleich("hochkant dazu das Bild", `(function () { var b = blatt().querySelector(".ts-sp-wbild"), r = b.getBoundingClientRect();
        return ${zeilen} + "" + (r.width > 100 && r.height > 60 && frames.A.getComputedStyle(b).visibility === "visible" && b.querySelectorAll("svg rect").length >= 3); })()`, "7true");
      await gross(); await schlaf(400);
      await ev(`kleiner(844, 390)`); await schlaf(500);
      await ev(`blatt().querySelector(".ts-sp-wliste").scrollTop = 90; gib(6, 1, ["20", "30", "30"])`); await schlaf(300);
      await gleich("gerollt bleibt gerollt", `blatt().querySelector(".ts-sp-wliste").scrollTop`, 90);
      await gross(); await schlaf(300);
      await ev(`taste("A", "Escape")`); await gleich("zu", `!!blatt()`, false);
      await ev(`drueck("Werte")`);
      await gleich("„Werte“ oeffnet dasselbe Blatt, ohne Zahlenfeld", `fuss() + !!blatt().querySelector(".ts-sp-wpad[hidden]") + reihe("g:1").textContent`, "an austrue1203030");
      await ev(`taste("A", "Escape"); T().zeige("wurf")`); await gleich("fertig", `phase()`, "fertig"); await schlaf(600);
      await ev(`drueck("Werte")`);
      await gleich("auch, wenn es gezeigt ist", `fuss() + !!blatt().querySelector(".ts-sp-wpad[hidden]") + satz()`, "aus blasstrueDie Klasse sieht das Ergebnis. „iPads sammeln“ verdeckt es wieder.");
    });

    await faelle("21 laden und zeigen, waehrend gesammelt wird", 1, async () => {
      await waehle("7a"); await oeffne();
      await ev(`gib(1, 1, ["20", "30", "30"])`);
      const text = await ev(`JSON.stringify(K().dok)`);
      await gleich("nur gefragt, nichts beendet", `frames.S.typstage.klasse.laden(${JSON.stringify(text)}, { titel: 1 }).then(function () { return phase() + APPS.offen; })`, "offen1");
      await ev(`drueck("Ergebnis zeigen"); ja()`); await gleich("fertig", `phase()`, "fertig");
      const n = await ev(`rufe("oeffne").length`);
      await ev(`frames.S.typstage.klasse.laden(${JSON.stringify(text)}, { titel: 1, ersetzen: 1 })`);
      await gleich("Geladenes geht nicht von selbst auf", `phase() + (rufe("oeffne").length - ${n}) + APPS.offen + geraete()`, "fertig000", 1200);
      await ev(`auf(); APPS.warte = 900; drueck("w-ipads")`); await schlaf(200);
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
      const o = await weiche({ name: "schueler-ohne", deck: OHNE, helfer: SAMMELAPP + HELFER, ablage: true, browser: arg("--browser") });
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
