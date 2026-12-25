// pruefe-klasse-bedienung.js — die Klasse am Pult mit den Fingern bedient.
//
// `pruefe-klasse.js` prüft den Kern, hier geht es um das, was die Lehrkraft sieht:
// Schild, Karte, Blatt, die Stunde als PDF, ⇧K, die Fehlersätze. Gedrückt wird
// echt, mit Treffer an der Stelle des Knopfes. Dazu zwei Dinge der Anordnung:
// Stiftfarben je Folie und das Pult ohne Notiz.
//
//   node .github/scripts/pruefe-klasse-bedienung.js [--browser /pfad] [--nur weg]
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };

const KOPF = `#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
`;
const DECK = KOPF + `#show: presentation.with(title: [Steigung])

== Eins
#speaker-note[
  / 1: Zuerst: Murmelphase, zwei Minuten.
  / 2: Dann: Ergebnisse sammeln.
]
#anim[a] #anim[b]

== Zwei
#speaker-note[Einzelarbeit.]
Text

== Drei
Text
`;
const DECK_OHNE = KOPF + `#show: presentation

== Eins
#anim[a] #anim[b]

== Zwei
Text
`;
// Eine Folie, die umbenannt wird, mit Lücken zum Schreiben; dazu Werte.
const DECK_STUNDE = KOPF + `#show: presentation

== Eins
#speaker-note[Notiz]
#anim[a] #anim[b]

== Merksatz
Es gilt #gap(tap: "type")[neunzig] und #gap(tap: "type")[siebzehn].

== Werte
#data-table(collection("wurf", fields: range(1, 7), groups: 3))

== Ende
Text
`;
const DECK_NACHT = KOPF + `#show: presentation.with(theme: themes.night)

== Eins
#speaker-note[Notiz]
Text
`;

const HELFER = `
function D(w) { return frames[w || "A"].document; }
function q(s, w) { return D(w).querySelector(s); }
// Am Pult das eine Blatt, auf der Bühne ohne Pult ihr eigenes.
var BLATT = ':is(.ts-kl-saal,#ts-sp-blatt:is([data-name="klasse"],[data-name="pdf"]):not([hidden]))';
function da(b) { return !!b && b.getClientRects().length > 0; }
// Der sichtbare Knopf im Blatt, sonst irgendwo, der so anfängt.
function knopf(t, w) {
  var b = [].concat([].slice.call(D(w).querySelectorAll(BLATT + " button")), [].slice.call(D(w).querySelectorAll("button")));
  return b.filter(function (x) { return da(x) && x.textContent.trim().indexOf(t) === 0; })[0];
}
function kl(w) { return frames[w || "A"].typstage.klasse.stand(); }
function schild() { return q(".ts-kl-wort b").textContent + "|" + q(".ts-kl-wort small").textContent; }
function blatt(w) { return !!q(BLATT, w); }
function sagt(t, w) { var b = q(BLATT, w); return !!b && b.textContent.indexOf(t) >= 0; }
function farbig(t) { return "#" + frames.A.getComputedStyle(t.querySelector("i")).backgroundColor.match(/\\d+/g).slice(0, 3).map(function (z) { return (+z + 256).toString(16).slice(1); }).join(""); }
function karte() { return da(q(".ts-kl-karte")); }
function gemalt(w) { return D(w).querySelectorAll("#ts-ink polyline").length; }
function tag() { var d = new Date();
  return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
function merk(k) { sessionStorage.setItem("ts-klasse:/deck.html", JSON.stringify({ k: k, name: k, tag: tag(), ep: "aaaaaa" })); }
function klassen(l, jetzt) { ABLAGE.klassen = l.map(function (k) { return { id: k, name: k }; }); if (jetzt != null) merk(jetzt); }
function speicher(l, jetzt) { localStorage.setItem("typstage:klassen:v1", JSON.stringify(l.map(function (k) { return { id: k, name: k }; })));
  if (jetzt != null) merk(jetzt); }
function zug(w, h) {
  var b = q("#ts-stage", w), r = b.getBoundingClientRect();
  for (var j = 0; j < 12; j++) b.dispatchEvent(new (frames[w].PointerEvent)("pointer" + (!j ? "down" : j === 11 ? "up" : "move"),
    { pointerId: 1, pointerType: "mouse", button: j && j < 11 ? -1 : 0, buttons: j === 11 ? 0 : 1, bubbles: true, cancelable: true,
      clientX: r.left + r.width * (0.1 + j * 0.05), clientY: r.top + r.height * ((h || 0.5) + j % 2 * 0.05) }));
}
function tippeNeu(t) { frames.A.typstage.klasse.neu(t); }
function tippe(t, w) { var f = q(".ts-kl-neu input", w); f.focus(); f.value = t; f.dispatchEvent(new (frames[w || "A"].Event)("input", { bubbles: true })); }
// Knöpfe und Felder unter 44 mal 44, abgeschnitten oder verdeckt.
function zuKlein(wo) {
  var a = [];
  [].forEach.call(D().querySelectorAll(wo), function (b) {
    if (!da(b)) return;
    var r = b.getBoundingClientRect(), n = b.textContent.trim() || b.placeholder || b.className;
    if (r.width < 43.5 || r.height < 43.5) a.push(n + " " + Math.round(r.width) + "x" + Math.round(r.height));
    if (r.left < 0 || r.right > frames.A.innerWidth + 1) a.push(n + " ragt hinaus");
    if ([].some.call(b.querySelectorAll("span,small,b"), function (s) { return s.scrollWidth > s.clientWidth + 1 && s.clientWidth; })) a.push(n + " gekürzt");
  });
  return a.join("; ");
}
function lage(s) { var r = q(s).getBoundingClientRect(); return { l: r.left, t: r.top, r: r.right, b: r.bottom, w: r.width, h: r.height }; }
`;

const NUR = arg("--nur", ""), klagen = [], BROWSER = arg("--browser", "");
const FORMATE = [[1180, 820], [1180, 728], [820, 1180], [1440, 900]];

/// Eine Reihe von Fällen mit eigenem Browser. `tun(h)` bekommt die Handgriffe.
async function reihe(name, opt, tun) {
  const w = await weiche({ name: "klbed-" + name, helfer: HELFER, nur: NUR, browser: BROWSER || undefined, ...opt });
  const { ev } = w;
  const h = {
    ...w,
    stelle: async (b, hoch) => {
      await w.b.ruf("Emulation.setDeviceMetricsOverride", { width: b, height: hoch, deviceScaleFactor: 1, mobile: false });
      await ev(`frames.A.frameElement.style.cssText = "position:fixed;left:0;top:0;border:0;z-index:9;width:${b}px;height:${hoch}px"`);
      await schlaf(350);
    },
    // Ein echter Druck auf die Mitte: Liegt etwas darüber, trifft er das andere.
    druck: async (js, was) => {
      await schlaf(420);  // Direkt nach einem Blattwechsel nimmt das Blatt keinen Druck an.
      const p = await ev(`(function () { var b = ${js}; if (!b || !da(b)) return ""; b.scrollIntoView({ block: "nearest" });
        var r = b.getBoundingClientRect(), f = b.ownerDocument.defaultView.frameElement.getBoundingClientRect();
        return JSON.stringify([f.left + r.left + r.width / 2, f.top + r.top + r.height / 2]); })()`);
      if (!p) { w.klage("kein Knopf: " + (was || js)); return; }
      const [x, y] = JSON.parse(p);
      for (const type of ["mousePressed", "mouseReleased"])
        await w.b.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", buttons: type === "mousePressed" ? 1 : 0, clickCount: 1 });
      await schlaf(120);
    },
    ist: (was, js, soll) => w.gleich(was, js, soll, 0),
  };
  h.knopf = (t) => h.druck(`knopf(${JSON.stringify(t)})`, t);
  h.pdf = async () => { await ev(`taste("A", ",")`); await h.knopf("Stunde als PDF"); };
  h.umK = (win, mehr) => ev(`taste("${win || "A"}", "K", ${JSON.stringify({ shiftKey: true, ...mehr })})`);
  try { await tun(h); } finally { await w.ende(); klagen.push(...w.klagen); }
}

const mitApp = async (h) => {
  const { ev, gleich, bleibt, faelle, stelle, druck, knopf, umK, pdf, ist } = h;

  await faelle("weg: anlegen, schreiben, wechseln, verwechselt, leeren", 1, async () => {
    await stelle(1180, 820);
    await gleich("Schild ohne Klasse", "schild()", "Klasse|");
    await ist("Karte ohne Frage", "karte()", false);
    await umK();
    await gleich("⇧K öffnet", "blatt()", true);
    await ist("der Fokus geht hinein", `q(BLATT).contains(D().activeElement)`, true);
    await ev(`tippe("7/a")`); await knopf("Anlegen");
    await gleich("ein unmöglicher Name wird erklärt", `sagt("Nur Buchstaben")`, true);
    await ev(`tippe("7a")`); await knopf("Anlegen");
    await gleich("angelegt", "schild()", "7a|");
    await gleich("und das Blatt ist zu", "blatt()", false);
    await ev(`zug("A")`);
    await gleich("ein Strich in 7a", `(dok("7a") || { striche: [] }).striche.length`, 1, 6000);

    await druck(`q(".ts-kl-schild")`); await ev(`tippe("7b")`);
    await w_enter();
    await gleich("vor dem Wechsel gefragt", `sagt("Seit der Wahl von 7a kam etwas dazu.")`, true);
    await ist("noch in 7a", `kl().k`, "7a");
    await ist("der Fokus steht auf der Antwort", `D().activeElement.textContent`, "Neues nach 7b mitnehmen");
    await knopf("Nur wechseln");
    await gleich("jetzt 7b", "schild()", "7b|");
    await gleich("7b ist leer", `gemalt("S") + "/" + gemalt("A")`, "0/0");

    // Zurück: Niemand schrieb, also ohne Frage.
    await druck(`q(".ts-kl-schild")`); await knopf("7a");
    await gleich("zurück in 7a", "schild()", "7a|");
    await gleich("der Strich ist wieder da", `gemalt("S") + "/" + gemalt("A")`, "1/1");

    // Falsche Klasse: Das Neue kommt mit, das Alte bleibt.
    await ev(`zug("A", 0.7)`);
    await gleich("zwei Striche", `gemalt("S")`, 2);
    await druck(`q(".ts-kl-schild")`); await knopf("7b");
    await knopf("Neues nach 7b mitnehmen");
    await gleich("mitgenommen", `kl().k + gemalt("S")`, "7b1");
    await gleich("in den Dateien", `dok("7a").striche.length + "/" + (dok("7b") || { striche: [] }).striche.length`, "1/1", 6000);

    await druck(`q(".ts-kl-schild")`); await knopf("7b leeren");
    await bleibt("ein Druck leert nicht", `gemalt("S")`, 1, 500);
    await gleich("sondern fragt mit Namen", `sagt("7b wirklich leeren?")`, true);
    await druck(`q("#ts-sp-blatt [data-t=ja]")`);
    await gleich("geleert", `gemalt("S") + "/" + gemalt("A")`, "0/0");
    await knopf("Zurückholen");
    await gleich("zurückgeholt", `gemalt("S") + "/" + gemalt("A")`, "1/1");
    await ev(`taste("A", "Escape")`);
    await gleich("Escape schließt", "blatt()", false);
    await ist("7a blieb unberührt", `dok("7a").striche.length`, 1);
  }, `klassen([], null)`);
  async function w_enter() { await ev(`q(".ts-kl-neu input").dispatchEvent(new frames.A.KeyboardEvent("keydown", { key: "Enter", bubbles: true, cancelable: true }))`); await schlaf(100); }

  await faelle("karte: fragt, stört nicht, geht beim Blättern", 1, async () => {
    await gleich("gefragt", "karte() + schild()", "trueKlasse?|", 8000);
    await ist("der Fokus bleibt, wo er war", `q(".ts-kl-karte").contains(D().activeElement)`, false);
    for (const [b, hh] of FORMATE) {
      await stelle(b, hh);
      await ist(`Treffer ${b}x${hh}`, `zuKlein(".ts-kl-karte button, .ts-kl-schild")`, "");
      await ist(`Karte frei von Folie und Notizteil ${b}x${hh}`, `(function () { var k = lage(".ts-kl-karte");
        return [".ts-nz-jetzt", ".ts-sp-buehne"].filter(function (s) { var n = q(s) && lage(s);
          return n && k.l < n.r - 1 && n.l < k.r - 1 && k.t < n.b - 1 && n.t < k.b - 1; }).join(); })()`, "");
    }
    await stelle(1180, 820);
    await ist("„Ohne Klasse“ und „Andere“ gleich groß", `["Ohne", "Andere"].map(function (t) { return frames.A.getComputedStyle([].filter.call(D().querySelectorAll(".ts-kl-karte button"), function (b) { return b.textContent.indexOf(t) === 0; })[0]).fontSize; }).filter(function (g, i, l) { return l.indexOf(g) === i; }).length`, 1);
    await ist("höchstens sechs Klassen", `D().querySelectorAll(".ts-kl-karte .ts-kl-raster button").length`, 8);
    await schlaf(1500);
    await ev(`taste("A", "ArrowRight")`);
    await gleich("nach dem Blättern weg", "karte()", false);
    await ist("und trotzdem noch Frage", "schild()", "Klasse?|");
    await ev(`zug("A")`);
    await pdf(); await knopf("PDF erstellen");
    await gleich("PDF fragt zuerst", `sagt("für welche Klasse?")`, true);
    await ist("noch keins bestellt", `!!ABLAGE.pdf`, false);
    await knopf("7a");
    await gleich("und setzt dann", `ABLAGE.pdf && ABLAGE.pdf.k`, "7a", 6000);
    await gleich("das vorher Geschriebene ist dabei", `JSON.parse(ABLAGE.dok["7a"]).striche.length`, 1);
    await gleich("fertig, samt Warnung", `sagt("Fertig: 7a.pdf") && sagt("Hinweis")`, true);
    await knopf("Im Finder zeigen");
    await gleich("gezeigt", `ABLAGE.ruf.some(function (r) { return r.indexOf("zeige") === 0; })`, true);
    await ist("kein toter Weg zur Datei daneben", `!!knopf("Datei im Finder zeigen")`, false);
  }, `klassen(["7a", "7b", "8c", "9d", "10e", "Physik LK 12", "zu viel"], "?")`);

  await faelle("tasten: ⇧K, Feststelltaste, Bühne", 1, async () => {
    await stelle(1180, 820);
    await ev(`taste("A", "K")`);
    await bleibt("Feststelltaste und k ist die Medienpause", "blatt()", false, 300);
    await umK("A", { metaKey: true });
    await bleibt("mit Befehlstaste gehört es dem Browser", "blatt()", false, 300);
    await umK("S");
    await bleibt("auf der Bühne mit Pult nichts", `blatt("S")`, false, 300);
    await umK();
    await gleich("⇧K", "blatt()", true);
    await ev(`taste("A", "ArrowRight")`);
    await gleich("Blättern geht weiter", `ort("S")`, "2.1");
    await ev(`tippe("9")`);
    await ev(`q(".ts-kl-neu input").dispatchEvent(new frames.A.KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true, cancelable: true }))`);
    await bleibt("im Feld nicht", `ort("S")`, "2.1", 400);
    await umK();
    await gleich("⇧K schließt", "blatt()", false);
    // Alle schwebenden Teile schließen einander.
    await umK(); await ev(`taste("A", ",")`);
    await gleich("Mehr löst es ab", `blatt() + "/" + (q("#ts-sp-blatt").dataset.name === "mehr")`, "false/true");
    await ev(`knopf("Klasse").focus()`);
    for (const type of ["keyDown", "keyUp"]) await h.b.ruf("Input.dispatchKeyEvent", { type, key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, text: type === "keyDown" ? "\r" : undefined });
    await gleich("und zurück", `blatt()`, true);
    await ist("mit dem Fokus darin", `q(BLATT).contains(D().activeElement)`, true);
  }, `klassen(["7a", "7b"], "7a")`);

  await faelle("fehler: ungesichert, zwei Stände, kaputt, neuer", 1, async () => {
    await stelle(1180, 820);
    await ev(`ABLAGE.fehler["schreib:7a"] = "voll"; zug("A")`);
    await gleich("voll", "schild()", "7a|nicht gesichert", 8000);
    await ist("ungekürzt", `zuKlein(".ts-kl-schild")`, "");
    await ist("und deutlich", `q(".ts-kl-schild").hasAttribute("data-warn") && getComputedStyle(q(".ts-kl-wort small")).fontWeight`, "600");
    await ist("angesagt", `q(".ts-kl-sag").textContent`, "nicht gesichert");
    await bleibt("es bleibt stehen", "schild()", "7a|nicht gesichert", 1500);
    await druck(`q(".ts-kl-schild")`);
    await gleich("der Satz dazu", `sagt("Kein Platz auf dem Mac.")`, true);
    await ev(`delete ABLAGE.fehler["schreib:7a"]`);
    await gleich("mit Platz geht es weg", "schild()", "7a|", 9000);
    await ev(`ABLAGE.fehler["lies:7b"] = "kaputt"; ABLAGE.fehler["lies:8c"] = "neuer"`);
    // Nach dem Neuladen gilt der Strich als neu, also wird erst danach gefragt.
    await knopf("7b"); await knopf("Nur wechseln");
    await gleich("kaputt", `sagt("Die Datei von 7b lässt sich nicht lesen.")`, true);
    await knopf("Abbrechen");
    await gleich("abgebrochen", `sagt("lässt sich nicht lesen")`, false);
    await knopf("8c");
    await gleich("neuer", `sagt("Die Datei von 8c stammt aus einer neueren Fassung.")`, true);
    await ev(`ABLAGE.fehler = {}`);
    await knopf("Neu beginnen");
    await gleich("neu begonnen", "schild()", "8c|");
    // Ein anderes Gerät schrieb in dieselbe Datei.
    await ev(`ABLAGE.fremd["8c"] = JSON.stringify({ v: 1, art: "typstage-klasse", klasse: { id: "8c", name: "8c" }, ep: "cccccc", von: "dddddd", rev: 9,
      format: dok("7a").format, striche: [], texte: {} }); zug("A", 0.3)`);
    await gleich("zwei Stände", "schild()", "8c|zwei Stände", 9000);
    if (!await ev("blatt()")) await druck(`q(".ts-kl-schild")`);
    await gleich("beide gesichert", `sagt("Beide Stände sind gesichert.")`, true);
    await knopf("Verstanden");
    await gleich("dann ist es gut", "schild()", "8c|");
  }, `klassen(["7a", "7b", "8c"], "7a")`);

  await faelle("blatt: Treffer in allen Größen, Feld über der Tastatur", 1, async () => {
    for (const [b, hh] of FORMATE) {
      await stelle(b, hh);
      await umK();
      await gleich("offen", "blatt()", true);
      await ist(`Treffer ${b}x${hh}`, `zuKlein("#ts-sp-blatt button, #ts-sp-blatt input")`, "");
      await ist(`Blatt neben der Folie ${b}x${hh}`, `(function () { var k = lage("#ts-sp-blatt"), n = lage(".ts-sp-buehne");
        return (k.l >= n.r - 1 || k.t >= n.b - 1) && k.b <= frames.A.innerHeight; })()`, true);
      await umK();
    }
    // Eine Tastatur, die 380 px verdeckt.
    await stelle(1180, 820); await umK();
    await ev(`Object.defineProperty(frames.A.visualViewport, "height", { value: 440, configurable: true });
      q(".ts-kl-neu input").focus(); frames.A.visualViewport.dispatchEvent(new frames.A.Event("resize"))`);
    const strich = (t) => `(function () { var b = knopf("${t}"), s = [b].concat([].slice.call(b.querySelectorAll("*")));
      return s.some(function (x) { var c = frames.A.getComputedStyle(x);
        // Er muss auch zu sehen sein: Der Kasten schnitte ihn sonst ab.
        if (c.textDecorationLine === "underline") return true;
        var n = frames.A.getComputedStyle(x, "::after"); return n.content === '""' && parseFloat(n.height) >= 2 && parseFloat(n.bottom) >= 0; }); })()`;
    await ist("die gewählte ist unterstrichen, die andere nicht", `${strich("7a")} + "" + ${strich("7b")}`, "truefalse");
    await gleich("das Feld steht über der Tastatur", `(function () { var r = lage(".ts-kl-neu input"), k = lage("#ts-sp-blatt"); return r.t >= k.t && r.b <= 440 && k.b <= 440; })()`, true);
  }, `klassen(["7a", "7b"], "7a")`);
};

const imBrowser = async (h) => {
  const { ev, gleich, bleibt, faelle, stelle, druck, knopf, umK, pdf, ist } = h;
  await faelle("browser: sichern, laden, drucken, voll", 1, async () => {
    await stelle(1180, 820);
    await ev(`zug("A"); frames.A.print = function () { window.GEDRUCKT = (window.GEDRUCKT || 0) + 1; };
      frames.A.HTMLAnchorElement.prototype.click = function () { window.DATEI = this.download;
        fetch(this.href).then(function (r) { return r.text(); }).then(function (t) { window.INHALT = t; }); };
      frames.A.HTMLInputElement.prototype.click = function () { window.WAHL = this; };
      Object.defineProperty(frames.A.navigator, "clipboard", { value: { writeText: function (t) { window.KOPIE = t; return Promise.resolve(); } } })`);
    await gleich("gezeichnet", `gemalt("S")`, 1);
    await umK();
    await ist("der Hinweis, was hält", `sagt("Dauerhaft nur mit „Datei sichern“")`, true);
    await pdf(); await knopf("Drucken / als PDF sichern");
    await gleich("gedruckt", "window.GEDRUCKT", 1);
    await knopf("Datei sichern und Befehl kopieren");
    await gleich("gesagt", `sagt("Gesichert und kopiert.")`, true);
    await ist("der Befehl", `window.KOPIE.indexOf("typst compile 'deck.typ' '7a – Steigung") === 0
      && window.KOPIE.indexOf("$(cat ~/Downloads/'" + window.DATEI + "')") > 0`, true);
    await umK(); await knopf("7a leeren"); await druck(`q("#ts-sp-blatt [data-t=ja]")`);
    await gleich("geleert", `gemalt("S")`, 0);
    const lade = (t) => ev(`(function () { var d = new frames.A.DataTransfer(); d.items.add(new frames.A.File([${t}], "x.json"));
      window.WAHL.files = d.files; window.WAHL.dispatchEvent(new frames.A.Event("change")); })()`);
    await knopf("Datei laden"); await lade("window.INHALT");
    await gleich("wieder da", `gemalt("S")`, 1);
    await gleich("gesagt", `sagt("Geladen.")`, true);
    await knopf("Datei laden"); await lade(`JSON.stringify(Object.assign(JSON.parse(window.INHALT), { titel: "Ableitungen" }))`);
    await gleich("ein fremdes Deck wird gefragt", `sagt("Diese Datei gehört zu „Ableitungen“.")`, true);
    await knopf("Abbrechen");
    await ev(`(function () { var S = frames.S.Storage.prototype; S.setItem = function () { throw new frames.S.DOMException("voll", "QuotaExceededError"); }; })(); zug("A", 0.7)`);
    await gleich("voll", "schild()", "7a|nicht gesichert", 8000);
    await gleich("der Satz", `sagt("Speicher voll.")`, true);
    await ist("mit dem Ausweg", `da(knopf("Datei sichern"))`, true);
  }, `speicher(["7a", "7b"], "7a")`);

  // Das Deck allein im Fenster: niemand, der fragen könnte, außer der Bühne selbst.
  await faelle("noch 7a? öffnet das Blatt", 1, async () => {
    for (let i = 1; i <= 4; i++) { await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + ${i} * 9 * 60000)`); await schlaf(1100); }
    await gleich("gefragt", `schild().split("|")[0]`, "noch 7a?");
    await druck(`q(".ts-kl-schild")`);
    // Hier will jemand vielleicht gerade die Klasse wechseln.
    await gleich("das Blatt ist da, bestätigt ist nichts", "blatt() + '' + kl().still", "truetrue");
    await knopf("7a");
    await gleich("ein Druck auf 7a bestätigt", "kl().still + '' + blatt() + schild()", "falsefalse7a|");
  }, `speicher(["7a", "7b"], "7a")`);

  await faelle("bühne ohne Pult und ohne Speicher: erst mit Inhalt", 1, async () => {
    const vorher = h.dateien["/deck.html"][1];
    h.dateien["/deck.html"][1] = vorher.replace(/<head[^>]*>/, (m) => m + `<script>["localStorage", "sessionStorage"].forEach(function (n) { Object.defineProperty(window, n, { get: function () { throw new DOMException("zu", "SecurityError"); } }); });</script>`);
    try {
      await h.b.navigiere(await ev(`location.origin + "/deck.html"`));
      const hinweis = `(document.getElementById("ts-hint") || {}).textContent || ""`;
      await bleibt("wer nur ansieht, liest nichts davon", hinweis, "", 4500);
      await ev(`typstage.klasse.setze("luecken", "x", { t: "neun" })`);
      await gleich("wer schreibt, schon", `(${hinweis}) !== ""`, true, 9000);
    } finally { h.dateien["/deck.html"][1] = vorher; }
  });

  await faelle("bühne ohne Pult: nur die Wahl", 1, async () => {
    await h.b.navigiere(await ev(`location.origin + "/deck.html"`));
    const s = "typstage.klasse.stand()", b = `document.querySelector(".ts-kl-saal")`;
    await gleich("ohne Pult", `!!window.typstage && typstage.klasse.stand().z + typstage.kanal.verbunden()`, "fragtfalse", 8000);
    await gleich("der Hinweis", `document.getElementById("ts-hint").textContent`, "Welche Klasse?  ⇧K", 6000);
    const ort = `typstage.pruef.stand().folie + "." + typstage.pruef.stand().aufFolie`, vorher = await ev(ort);
    await ev(`document.dispatchEvent(new KeyboardEvent("keydown", { key: "K", shiftKey: true, bubbles: true, cancelable: true }))`);
    await gleich("⇧K öffnet", `!!${b}`, true);
    await ist("ohne PDF und Mehr", `!!${b}.querySelector(".ts-kl-pdf, .ts-kl-mehr, .ts-kl-oben")`, false);
    const klick = async (js) => {
      const [x, y] = JSON.parse(await ev(`(function () { var r = ${js}.getBoundingClientRect(); return JSON.stringify([r.left + r.width / 2, r.top + r.height / 2]); })()`));
      for (const type of ["mousePressed", "mouseReleased"])
        await h.b.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", buttons: type === "mousePressed" ? 1 : 0, clickCount: 1 });
    };
    await klick(`${b}.querySelector(".ts-sp-blattkopf b")`);
    await bleibt("ein Klick darauf blättert nicht", ort, vorher, 400);
    await klick(`[].filter.call(${b}.querySelectorAll("button"), function (x) { return x.textContent === "7b"; })[0]`);
    await gleich("gewählt", `${s}.k + !!${b}`, "7bfalse");
    await ist("und nicht geblättert", ort, vorher);
  }, `speicher(["7a", "7b"], "?")`);
};

// Stunde auf Stunde mit demselben offenen Deck.
const stunden = async (h) => {
  const { ev, gleich, bleibt, faelle, stelle, druck, knopf, umK, pdf, ist } = h;
  const SCHILD = `q(".ts-kl-schild")`, zahlen = `["7a", "7b"].map(function (k) { return (dok(k) || { striche: [] }).striche.length; }).join("/")`;
  const pause = async () => { for (let i = 1; i <= 5; i++) { await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + ${i} * 9 * 60000)`); await schlaf(1100); } };

  await faelle("zweite: nicht gewechselt, das Neue zieht um", 1, async () => {
    await stelle(1180, 820); await ev(`zug("A")`);
    await pause();
    await gleich("nach der Pause", "schild()", "noch 7a?|");
    await ev(`zug("A", 0.7)`);
    await bleibt("der erste Strich ist keine Antwort", "schild()", "noch 7a?|", 1500);
    await druck(SCHILD); await knopf("7b"); await knopf("Neues nach 7b mitnehmen");
    await gleich("jeder hat seines", zahlen, "1/1", 6000);
  }, `klassen(["7a", "7b"], "7a")`);

  await faelle("zweite: auch nach einem Neuladen der Bühne", 1, async () => {
    await stelle(1180, 820); await ev(`zug("A")`); await gleich("gesichert", zahlen, "1/0", 6000);
    await pause(); await gleich("nach der Pause", "schild()", "noch 7a?|");
    await h.neu("S");
    await ist("auch dann", "schild()", "noch 7a?|");
    await ev(`zug("A", 0.7)`); await schlaf(600);
    await druck(SCHILD); await knopf("7b"); await knopf("Neues nach 7b mitnehmen");
    await gleich("jeder hat seines", zahlen, "1/1", 6000);
  }, `klassen(["7a", "7b"], "7a")`);

  await faelle("zweite: dieselbe Klasse bestätigt, dann gewechselt", 1, async () => {
    await stelle(1180, 820); await pause(); await gleich("nach der Pause", "schild()", "noch 7a?|");
    await ev(`zug("A")`); await druck(SCHILD); await knopf("7a");
    await gleich("bestätigt", "schild()", "7a|");
    await druck(SCHILD); await knopf("7b");
    await gleich("ohne Frage in 7b", "schild()", "7b|");
    await gleich("7a behält alles", zahlen, "1/0", 6000);
  }, `klassen(["7a", "7b"], "7a")`);

  await faelle("umbenannt: gesagt, benannt, zugeordnet", 1, async () => {
    await stelle(1180, 820);
    await ev(`geh("A", 2, 1); zug("A"); frames.A.typstage.klasse.setze("luecken", "f:Merksatz/l2", { t: "alpha" })`);
    await ev(`taste("A", "B", { shiftKey: true })`); await schlaf(300); await ev(`zug("A", 0.3); taste("A", "B", { shiftKey: true })`);
    await gleich("gesichert", `var d = dok("7a"); d ? d.striche.length + (d.luecken["f:Merksatz/l2"] || {}).t : ""`, "2alpha", 6000);
    const seite = h.dateien["/deck.html"], alt = seite[1];
    seite[1] = alt.replace(/f:Merksatz/g, "f:Satz");
    await h.laden("A"); await h.neu("S"); await h.bereit("A"); await stelle(1180, 820);
    await gleich("das Schild sagt es", "schild()", "7a|2 ohne Folie");
    await ev(`geh("A", 1, 1)`); await druck(SCHILD);
    await gleich("Folie und Tafel in einem", `sagt("Folie „Merksatz“ (2): 1 Strich + 1 Tafel")`, true);
    await ist("die Lücke mit Namen", `sagt("Folie „Merksatz, Lücke 2“ (2): „alpha“") && !sagt("f:")`, true);
    await ist("kein Knopf, der nichts kann", `[].filter.call(q(".ts-kl-mehr").querySelectorAll("button"), function (b) { return b.textContent === "Zur aktuellen Folie"; }).length`, 1);
    await knopf("Ansehen (2)"); await gleich("an der alten Stelle", `ort("A")`, "2.1");
    await knopf("Zur aktuellen Folie");
    await gleich("alles ist da", `frames.S.typstage.klasse.offen().length + schild()`, "07a|");
    await gleich("auch Tafel und Lücke", `var d = JSON.parse(JSON.stringify(frames.S.typstage.pruef.klasse().dok));
      Object.keys(d.tafeln).map(function (t) { return d.tafeln[t].nach; }).join() + d.luecken["f:Satz/l2"].t`, "f:Satzalpha");
    seite[1] = alt;
  }, `klassen(["7a"], "7a")`);

  await faelle("lücke: der Text einer Lücke in die erste freie", 1, async () => {
    await stelle(1180, 820); await ev(`geh("A", 2, 1)`); await schlaf(300);
    await ist("zu tun", `frames.S.typstage.klasse.offen().map(function (o) { return o.id; }).join()`, "luecke:weg");
    await druck(SCHILD); await knopf("Zur aktuellen Folie");
    await gleich("steht in Lücke 1", `(frames.S.typstage.klasse.eintrag("luecken", "f:Merksatz/l1") || {}).t + frames.S.typstage.klasse.offen().length`, "gamma0");
  }, `klassen(["7a"], "7a"); ABLAGE.dok["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", klasse: { id: "7a", name: "7a" }, ep: "aaaaaa", rev: 1,
    striche: [], texte: {}, luecken: { weg: { r: 1, von: "bbbbbb", t: "gamma" } } })`);

  await faelle("weiter: wo es letztes Mal war", 1, async () => {
    await stelle(1180, 820); await gleich("gefragt", "karte()", true, 8000);
    await knopf("7a"); await gleich("angeboten", `karte() && q(".ts-kl-karte").textContent`, "Weiter bei Folie 4");
    await ist("und nicht gesprungen", `ort("S")`, "1.1");
    await druck(`q(".ts-kl-karte button")`); await gleich("ein Tipp", `ort("S") + karte()`, "4.1false");
    await druck(SCHILD); await knopf("7b"); await gleich("7b", "schild()", "7b|"); await ev(`geh("A", 1, 1)`); await schlaf(300); await druck(SCHILD); await knopf("7a");
    await gleich("wieder", "karte()", true); await ev(`taste("A", "ArrowRight")`); await gleich("Blättern nimmt es weg", "karte()", false);
  }, `klassen(["7a", "7b"], "?"); ABLAGE.dok["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", klasse: { id: "7a", name: "7a" }, ep: "aaaaaa", rev: 1,
    striche: [], texte: {}, zuletzt: { f: "f:Ende", s: 1 } })`);

  await faelle("tafel: bleibt offen, wenn sie mitkommt", 1, async () => {
    const auf = `["S", "A"].map(function (w) { return D(w).getElementById("ts-tafel").hasAttribute("data-on") + "" + gemalt(w); }).join()`;
    await stelle(1180, 820); await ev(`taste("A", "B", { shiftKey: true })`); await schlaf(300); await ev(`zug("A")`);
    await gleich("offen", auf, "true1,true1");
    await druck(SCHILD); await knopf("7a"); if (await ev(`!!knopf("Mit dem, was dasteht")`)) await knopf("Mit dem, was dasteht");
    await gleich("gewählt", "kl().k", "7a"); await bleibt("noch offen", auf, "true1,true1", 1500);
    await gleich("der Kopf sagt es", `q(".ts-sp-saal").textContent`, "Beamer: Tafel 1");
    await druck(SCHILD); await knopf("7b"); await knopf("Nur wechseln");
    await gleich("beim echten Wechsel zu", `D("S").getElementById("ts-tafel").hasAttribute("data-on")`, false);
  }, `klassen(["7a", "7b"], "?")`);

  await faelle("tippen: ein Name stellt keine Uhr", 1, async () => {
    const uhr = `frames.S.document.documentElement.dataset.tsClock || "aus"`;
    await stelle(1180, 820); await umK();
    await gleich("ohne Klasse steht der Cursor im Feld", `D().activeElement === q(".ts-kl-neu input")`, true);
    await ev(`taste("A", "Escape"); tippeNeu("7a")`); await gleich("angelegt", "schild()", "7a|"); await umK();
    await ist("sonst auf den Klassen", `D().activeElement.textContent`, "7a");
    await ev(`taste("A", "7")`); await bleibt("keine Uhr", uhr, "aus", 600);
    await ev(`taste("A", "Escape"); taste("A", "5")`); await gleich("die Uhr läuft", uhr, "1");
    await druck(SCHILD); await ev(`tippe("7b")`); await knopf("Anlegen"); await gleich("7b", "schild()", "7b|");
    await gleich("sie gehörte der vorigen Klasse", uhr, "aus"); await gleich("auch am Pult", `q("[data-k=uhr]").textContent`, "Uhr", 4000); await bleibt("und bleibt weg", uhr, "aus", 1500);
  }, `klassen([], null)`);

  await faelle("pdf: nicht Gezeigtes wird genannt", 1, async () => {
    await stelle(1180, 820);
    await ev(`frames.A.typstage.sammlung.setze("wurf", { g: "1", roh: { 1: "3" } }); frames.A.typstage.klasse.bis("f:Werte")`); await schlaf(300);
    await pdf(); await gleich("gesagt", `sagt("wurf: Werte nicht gezeigt, im PDF leer")`, true);
    await ev(`frames.A.typstage.sammlung.zeige("wurf")`); await gleich("gezeigt", `sagt("wurf: Werte")`, false);
  }, `klassen(["7a"], "7a")`);
};
const ohneNotiz = async (h) => {
  const { ev, gleich, faelle, stelle, ist } = h;
  await faelle("ohne Notiz: neue Anordnung, helle Folie", 1, async () => {
    for (const [b, hh] of FORMATE) {
      await stelle(b, hh);
      await ist(`dieselbe Anordnung ${b}x${hh}`, `q("#ts-speaker").dataset.form`, hh > b ? "hoch" : "lang");
      await ist(`Folie groß, Vorschau frei ${b}x${hh}`, `(function () { var f = lage("#ts-stage"), v = lage(".ts-sp-vorbild"), k = lage(".ts-sp-kopf"), l = lage(".ts-sp-leiste");
        var hoch = frames.A.innerHeight > frames.A.innerWidth;
        return [f.w >= frames.A.innerWidth * (hoch ? 0.95 : 0.56), f.t >= k.b - 1, v.t >= f.b - 1, v.b <= l.t + 1, da(q(".ts-sp-notiz"))].join(); })()`,
        "true,true,true,true,false");
    }
    await ev(`taste("A", ",")`);
    await ist("kein Knopf für eine Notiz, die es nicht gibt", `["kleiner", "groesser", "auge", "gross"].filter(function (k) { return da(q("[data-k=" + k + "]")); }).join()`, "");
    await ist("Farben auf Hell", `[].map.call(D().querySelectorAll(".ts-sp-tupf"), function (t) { return farbig(t); }).join()`,
      "#1c1d20,#e5482d,#1b63c4,#1f8a4c");
  });
};
const nacht = async (h) => {
  const { ev, gleich, faelle, ist } = h;
  await faelle("farben: dunkle Folie, alte Striche bleiben", 1, async () => {
    await ist("Farben auf Dunkel", `[].map.call(D().querySelectorAll(".ts-sp-tupf"), function (t) { return farbig(t); })[0]`, "#ffffff");
    await gleich("der alte Strich behält sein Orange", `(q("#ts-ink polyline", "S") || { getAttribute: function () {} }).getAttribute("stroke")`, "#eb5e28");
    await ev(`zug("A")`);
    await gleich("der neue ist weiß", `[].map.call(D("S").querySelectorAll("#ts-ink polyline"), function (p) { return p.getAttribute("stroke"); }).join()`, "#eb5e28,#ffffff");
  }, `klassen(["7a"], "7a"); ABLAGE.dok["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", klasse: { id: "7a", name: "7a" }, ep: "aaaaaa", rev: 1,
    format: [841.89, 473.56], striche: [{ i: "bbbbbb-1", an: "folie:f:Eins", f: "#eb5e28", w: 3, p: [1000, 1000, 500, 0, 500, 300] }], texte: {} })`);
};

(async () => {
  await Promise.all([
    reihe("app", { deck: DECK, ablage: true }, mitApp),
    reihe("browser", { deck: DECK }, imBrowser),
    reihe("ohne", { deck: DECK_OHNE }, ohneNotiz),
    reihe("stunde", { deck: DECK_STUNDE, ablage: true }, stunden),
    reihe("nacht", { deck: DECK_NACHT, ablage: true }, nacht),
  ]);
  urteil("Klasse am Pult", klagen, "jeder Griff tut, was dasteht, und jeder Fehler wird gesagt");
})();
