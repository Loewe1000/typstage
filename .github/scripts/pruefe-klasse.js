// pruefe-klasse.js — dasselbe Deck in zwei Klassen, und keine sieht die andere.
//
// Eine Bühne, ein Mac-Pult (A) und ein iPad (B, mit Laufzeit), verbunden wie in
// der App. Gezeichnet und getippt wird, während eine Klasse wechselt, ein
// Fenster neu lädt, die Leitung reißt oder die Ablage auf sich warten lässt.
// Danach müssen alle drei Fenster und die Datei dasselbe zeigen.
//
//   node .github/scripts/pruefe-klasse.js [--browser /pfad] [--nur wechsel]
//
// Die Zahlen in den Namen sind die der Prüfliste im Bauplan.
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };

const DECK = `#import "@preview/typstage:0.7.0": *
#show: presentation

== Eins
#textbox("feld", width: 60%, height: 100pt)
#embed(html: "<body><p>Rahmen</p></body>", width: 200pt, height: 60pt)

== Zwei
#anim[a] #anim[b]

== Drei
Text
`;

const HELFER = `
var TAG = 86400000;
function tag(plus) { var d = new Date(Date.now() + (plus || 0) * TAG);
  return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
// Klassen in der Ablage, und womit die Bühne heute schon gearbeitet hat.
function klassen(liste, jetzt) {
  ABLAGE.klassen = liste.map(function (k) { return { id: k, name: k }; });
  if (jetzt != null) merk(jetzt);
}
function merk(k) { sessionStorage.setItem("ts-klasse:/deck.html",
  JSON.stringify({ k: k, name: k, tag: tag(), ep: "aaaaa" + (k ? k.slice(-1) : "0") })); }
// Ein Zug mit der Maus, n Punkte im Zickzack: davon fällt beim Verdichten keiner.
var ZUEGE = 0;
function zeig(w, art, x, y) {
  var b = frames[w].document.getElementById("ts-stage"), r = b.getBoundingClientRect();
  b.dispatchEvent(new (frames[w].PointerEvent)("pointer" + art, { pointerId: 1, pointerType: "mouse",
    button: art === "move" ? -1 : 0, buttons: art === "up" ? 0 : 1, bubbles: true, cancelable: true,
    clientX: r.left + x * r.width, clientY: r.top + y * r.height }));
}
// Ein Zickzack aus \`n\` Punkten, so spitz, dass jeder eine Ecke bleibt: Rund wird ein
// Zug erst unter 60 Grad, und dann hätte er mehr.
function zug(w, n, dt, hoehe) {
  ZUEGE++;
  var j = 0, ort = function () { return [0.05 + 0.9 * j / n, (hoehe || 0.3) + (j % 2 ? (hoehe > 0.5 ? -0.35 : 0.35) : 0)]; };
  zeig(w, "down", ort()[0], ort()[1]);
  (function weiter() {
    if (++j < n) { zeig(w, "move", ort()[0], ort()[1]); dt ? setTimeout(weiter, dt) : weiter(); return; }
    zeig(w, "up", ort()[0], ort()[1]); ZUEGE--;
  })();
}
// Ein gerader Zug: Von ihm bleiben nach dem Verdichten zwei Punkte, ein halber hat mehr.
function gerade(w, n, dt, hoehe) {
  ZUEGE++;
  var j = 0;
  zeig(w, "down", 0.05, hoehe || 0.5);
  (function weiter() {
    if (++j < n) { zeig(w, "move", 0.05 + 0.9 * j / (n - 1), hoehe || 0.5); setTimeout(weiter, dt); return; }
    zeig(w, "up", 0.95, hoehe || 0.5); ZUEGE--;
  })();
}
// Wie weit nach rechts ein Strich reicht, in Hundertsteln der Folie, der Größe nach.
function weite(d) { return d.striche.map(function (s) {
  var x = 0, r = 0; for (var i = 0; i < s.p.length; i += 2) r = Math.max(r, x += s.p[i]);
  return Math.round(r / 10 / d.format[0] * 100); }).sort(function (a, b) { return a - b; }).join(); }
function dokVon(w) { return frames[w].typstage.pruef.klasse().dok; }
// Punkte je Strich, der Größe nach. Die Entwürfe sind eine Liste, der neueste zuerst.
function bild(d) { if (Array.isArray(d)) d = d.length ? d[0].doc : { striche: [] };
  return d ? d.striche.map(function (s) { return s.p.length / 2; })
  .sort(function (a, b) { return a - b; }).join() : "nichts"; }
function gemalt(w) { return frames[w].document.querySelectorAll("#ts-ink polyline").length; }
function alle(fn) { return ["S"].concat(PULTE).map(fn).join(" | "); }
function bilder() { return alle(function (w) { return bild(dokVon(w)); }); }
function kl(w) { return frames[w].typstage.klasse.stand(); }
function klassenJetzt() { return alle(function (w) { return kl(w).z + ":" + frames[w].typstage.pruef.klasse().k; }); }
function feld(w) { return frames[w].typstage.slides[0].querySelector(".ts-textbox"); }
function text(w) { return feld(w).querySelector(".ts-tb-ansicht").textContent; }
function schreib(w, s) {
  if (!feld(w).querySelector("textarea")) feld(w).click();
  var f = feld(w).querySelector("textarea"); f.value = s;
  f.dispatchEvent(new (frames[w].Event)("input", { bubbles: true }));
  return f;
}
function zu(w) { var f = feld(w).querySelector("textarea");
  if (f) f.dispatchEvent(new (frames[w].KeyboardEvent)("keydown", { key: "Escape", bubbles: true, cancelable: true })); }
`;

// Ohne App: dieselben Fenster, aber der Speicher des Browsers als Ablage.
const DECK_SPEICHER = DECK + `
== Aufgabe
#textbox("mein feld", width: 60%, height: 100pt)

== Aufgabe
Noch eine
`;
const HELFER_SPEICHER = `
var P = "/deck.html";
function lager(k) { return JSON.parse(localStorage.getItem("typstage:klasse:v1:" + P + ":" + k)); }
function entwuerfe() { return JSON.parse(localStorage.getItem("typstage:entwurf:v1:" + P)) || []; }
function speicher(liste, jetzt) {
  localStorage.setItem("typstage:klassen:v1", JSON.stringify(liste.map(function (k) { return { id: k, name: k }; })));
  if (jetzt != null) merk(jetzt);
}
function eigene() { return Object.keys(localStorage).filter(function (k) {
  return /^typstage:(klasse|entwurf)/.test(k); }).sort().join(); }
// Was in dem Fenster geschrieben wird, scheitert: alles oder nur, was \`wo\` nennt.
function voll(w, wo) {
  var S = frames[w].Storage.prototype, echt = S.setItem;
  S.setItem = function (k, v) {
    if (!wo || k.indexOf(wo) >= 0) throw new (frames[w].DOMException)("voll", "QuotaExceededError");
    return echt.call(this, k, v);
  };
  return function () { S.setItem = echt; };
}
function texte(d) { return Object.keys(d.texte).sort().map(function (n) { return n + "=" + d.texte[n].t; }).join(";"); }
function ruf(w, was) { var a = [].slice.call(arguments, 2), k = frames[w].typstage.klasse;
  return k[was].apply(k, a).then(function (o) { return JSON.stringify(o); }); }
`;

// Fast alles hier ist Warten. Ohne `--nur` laufen darum vier Browser nebeneinander,
// jeder mit jedem vierten Fall.
const TEILE = 4, TEIL = arg("--teil", ""), NUR = arg("--nur", "");
if (!TEIL && !NUR) {
  const { spawn } = require("child_process");
  let offen = TEILE;
  for (let t = 0; t < TEILE; t++) {
    spawn(process.execPath, [__filename, "--teil", String(t), ...process.argv.slice(2)], { stdio: "inherit" })
      .on("exit", (code) => {
        if (code) process.exitCode = 1;
        if (!--offen) console.log(process.exitCode ? "Klasse: Beanstandungen, siehe oben"
          : "Klasse: jede sieht nur ihres, und nichts geht verloren, was jemand schrieb");
      });
  }
} else (async () => {
  const klagen = [];
  let nummer = 0;
  let w;
  try {
    w = await weiche({ name: "klasse", deck: DECK, helfer: HELFER, ablage: true,
                       nur: NUR || (() => nummer++ % TEILE === +TEIL), browser: arg("--browser") });
    const { ev, gleich, bleibt, neu, klage } = w;
    const IN7A = `klassen(["7a", "7b"], "7a")`;
    const LAHM = `; ZEIT.A = 2; ZEIT.B = 25`;
    const drei = (x) => [x, x, x].join(" | ");
    const fertig = () => gleich("die Züge sind zu Ende", "ZUEGE", 0, 8000);

    await w.faelle("ohne: nie eine Klasse, keine Frage", 1, async () => {
      await gleich("der Zustand", "klassenJetzt()", "ohne: | ohne:");
      await ev(`zug("A", 6)`);
      await gleich("der Strich", "bilder()", "6 | 6");
      await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + TAG)`);
      await bleibt("am nächsten Tag", "klassenJetzt() + ' ' + bilder()", "ohne: | ohne: 6 | 6", 2500);
    });

    await w.faelle("7 zwei Pulte zeichnen verschränkt", 2, async () => {
      await ev(`zug("A", 40, 8); zug("B", 40, 8, 0.6)`);
      await fertig();
      await gleich("zwei ganze Striche überall", "bilder()", drei("40,40"));
      await gleich("und gemalt", "alle(gemalt)", drei("2"));
      await ev(`frames.S.typstage.klasse.sichernJetzt()`);
      await gleich("und in der Ablage", `bild(dok("7a"))`, "40,40");
    }, IN7A + LAHM);

    await w.faelle("3 wechsel, während das andere Pult zeichnet", 2, async () => {
      await ev(`frames.A.typstage.klasse.liste().length`);
      await ev(`MIT = []; zug("B", 60, 10); setTimeout(function () { frames.A.typstage.klasse.waehle("7b"); }, 250)`);
      await gleich("alle bei 7b", "klassenJetzt()", drei("fest:7b"));
      await fertig();
      await schlaf(900);
      await gleich("nichts davon in 7b", "bilder()", drei(""), 0);
      await gleich("nichts gemalt", "alle(gemalt)", drei("0"), 0);
      // So viele Punkte hatte B bis zum Wechsel gesetzt.
      const gesetzt = await ev(`MIT.filter(function (m) { return m[0] === "B" && m[1].kanal === "tinte"; })
        .reduce(function (n, m) { return n + m[1].punkte.filter(function (p) { return !p.b; }).length; }, 0)`);
      if (!(gesetzt > 8 && gesetzt < 60)) klage("der Wechsel fiel nicht mitten in den Strich: " + gesetzt + " Punkte");
      await gleich("der ganze Strich steht in 7a", `bild(dok("7a"))`, String(gesetzt));
      await gleich("verworfen wurde nichts", `kl("S").spaet`, 0, 0);
      await ev(`frames.B.typstage.klasse.waehle("7a")`);
      await gleich("zurück in 7a ist er da", "bilder()", drei(String(gesetzt)));
    }, IN7A + LAHM);

    await w.faelle("4 das Tor", 2, async () => {
      await ev(`zug("A", 5)`);
      await gleich("der eigene Strich", "bilder()", drei("5"));
      // Erst sichern lassen: Die Meldung danach zählte sonst als Antwort mit.
      await ev(`frames.S.typstage.klasse.sichernJetzt()`);
      await schlaf(900);
      const wirf = (k) => `weiche("B", JSON.stringify({ typstage: 1, kanal: "tinte", wer: "fremd1",
        deck: frames.B.typstage.pruef.deck, ${k} punkte: [{ i: "fremd1-1", an: "folie:f:Eins", x: .5, y: .5,
        f: "#ff0000", w: 3 }] }))`;
      for (const k of [`k: "7b",`, `k: "",`, ``]) {
        await ev(`MIT = []; ` + wirf(k));
        await bleibt("Strich mit " + (k || "ohne k"), "bilder()", drei("5"), 1100);
        await gleich("Antwort an den Absender", `MIT.filter(function (m) { return m[0] === "S"
          && (m[1].kanal === "klassenstand" || m[1].kanal === "stand" && m[1].fuer === "fremd1"); }).length`, 2);
      }
      await ev(`MIT = []; for (var i = 0; i < 20; i++) ${wirf(`k: "7b",`)}`);
      await bleibt("Antworten auf zwanzig in einer Sekunde", `MIT.filter(function (m) {
        return m[1].kanal === "stand"; }).length`, 1, 500);
      // Und mit der richtigen Klasse kommt derselbe Strich durch.
      await ev(wirf(`k: "7a",`));
      await gleich("derselbe Strich mit k", `bild(dokVon("S"))`, "1,5");
    }, IN7A);

    await w.faelle("5 neu laden, neuer Tag, Schlaf, Ruhe", 1, async () => {
      await ev(`zug("A", 7); zu("A"); schreib("A", "nur 7a"); zu("A")`);
      await gleich("Text im Saal", `text("S")`, "nur 7a");
      await neu("S");
      await gleich("nach dem Neuladen ohne Frage", "klassenJetzt() + ' ' + bilder()", "fest:7a | fest:7a 7 | 7");
      // Blosse Ruhe: 36 Minuten, in Schritten, wie sie ein wacher Rechner macht.
      for (let i = 1; i <= 4; i++) {
        await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + ${i} * 9 * 60000)`);
        await schlaf(1100);
      }
      await gleich("nach langer Ruhe steht alles da", "klassenJetzt() + ' ' + bilder() + text('S')", "fest:7a | fest:7a 7 | 7nur 7a", 0);
      await gleich("aber es wird nachgefragt", `kl("A").still`, true);
      await ev(`frames.A.typstage.klasse.bestaetige()`);
      await gleich("bis zur Bestätigung", `kl("A").still`, false);
      for (const [was, sprung] of [["elf Minuten Schlaf", "47 * 60000"], ["ein neuer Tag", "TAG"]]) {
        await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + ${sprung})`);
        await gleich(was + ": Frage", "klassenJetzt()", "fragt:? | fragt:?");
        await gleich("die Bühne ohne Ergänzungen", "bilder() + text('S') + text('A') + alle(gemalt)", " | 0 | 0");
        await ev(`geh("A", 2, 2)`);
        await gleich("Blättern geht", `ort("S")`, "2.2");
        await ev(`geh("A", 1, 1); frames.A.typstage.klasse.waehle("7a")`);
        await gleich("nach der Wahl alles zurück", "klassenJetzt() + ' ' + bilder() + text('S')", "fest:7a | fest:7a 7 | 7nur 7a");
      }
      // Nie mitten im Strich.
      await ev(`zug("A", 30, 100, .6)`);
      await schlaf(300);
      await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + 2 * TAG)`);
      await bleibt("während des Strichs", `kl("S").z`, "fest", 1800);
      await fertig();
      await gleich("danach", `kl("S").z`, "fragt", 5000);
      await gleich("der Strich ist ganz gesichert", `bild(dok("7a"))`, "7,30");
    }, IN7A);

    await w.faelle("5 während der Frage gezeichnet", 1, async () => {
      await gleich("neues Deck fragt", "klassenJetzt()", "fragt:? | fragt:?");
      await ev(`zug("A", 9); schreib("A", "Entwurf"); zu("A")`);
      await gleich("der Entwurf liegt gleich in der Ablage", `bild(dok("?"))`, "9");
      await neu("S");
      await gleich("und übersteht ein Neuladen", "klassenJetzt() + ' ' + bilder() + text('S')", "fragt:? | fragt:? 9 | 9Entwurf");
      await ev(`frames.A.typstage.klasse.waehle("7b")`);
      await gleich("er kommt zur gewählten Klasse", "klassenJetzt() + ' ' + bilder() + text('S')", "fest:7b | fest:7b 9 | 9Entwurf");
      await gleich("und liegt nicht mehr herum", `bild(dok("?"))`, "");
      await gleich("sondern dort", `bild(dok("7b"))`, "9");
    }, `klassen(["7a", "7b"])`);

    await w.faelle("6 Pult aus 7a, Bühne für 7b, langsame Ablage", 2, async () => {
      await ev(`geh("A", 3, 1); zug("A", 8)`);
      await gleich("7a steht da", "bilder()", drei("8"));
      await gleich("auf Folie 3", "alle(ort)", drei("3.1"));
      await ev(`frames.S.typstage.klasse.sichernJetzt()`);
      // Eine frische Bühne, am Anfang des Decks und in einer anderen Klasse.
      await ev(`ABLAGE.warte = 1500; merk("7b"); MIT = []; frames.S.typstage = null; frames.S.location.replace("deck.html")`);
      await schlaf(1500);
      await bleibt("solange sie liest", `ort("S") + " " + kl("S").z`, "1.1 laedt", 200);
      await gleich("alle bei 7b", "klassenJetzt()", drei("fest:7b"), 8000);
      await schlaf(1500);
      await gleich("mit ihrem Inhalt", "bilder()", drei(""), 0);
      await gleich("und auf ihrer Folie", "alle(ort)", drei("1.1"), 0);
      if (await ev(`MIT.some(function (m) { return m[0] !== "S" && m[1].kanal === "gehe"; })`)) klage("ein Pult schob die Bühne");
      await gleich("7a ist unversehrt", `bild(dok("7a"))`, "8");
    }, IN7A);

    await w.faelle("6 ohne Ablage: das Pult bringt den Inhalt zurück", 1, async () => {
      await ev(`zug("A", 8); schreib("A", "Text"); zu("A")`);
      await gleich("steht da", "bilder()", "8 | 8");
      // Erst gesichert, dann weg: sonst schriebe das Neuladen selbst noch einmal.
      await ev(`frames.S.typstage.klasse.sichernJetzt()`);
      await gleich("gesichert", `bild(dok("7a"))`, "8");
      await ev(`ABLAGE.dok = {}; frames.S.typstage = null; frames.S.location.reload()`);
      await w.bereit("S");
      await gleich("nach dem Neuladen", "bilder() + text('S')", "8 | 8Text", 4000);
    }, IN7A);

    await w.faelle("6 ohne Klasse: eine ganz neue Bühne, heute und morgen", 1, async () => {
      const vonVorn = async () => {
        await ev(`frames.S.typstage.klasse.sichernJetzt()`);
        await schlaf(200);
        // Langsam, damit das Pult sich meldet, während sie noch liest: dann kommt
        // ihr leerer Stand vor ihrem ersten Gruß.
        await ev(`ABLAGE.dok = {}; ABLAGE.warte = 900; sessionStorage.clear(); localStorage.clear();
          frames.S.typstage = null; frames.S.location.reload()`);
        await w.bereit("S");
        await schlaf(3500);
      };
      await ev(`zug("A", 8)`);
      await gleich("steht da", "bilder()", "8 | 8");
      await vonVorn();
      await gleich("heute hilft das Pult aus", "bilder()", "8 | 8");
      // Die Bühne ist einen Tag weiter, das Pult mit ihr; dann beginnt sie an
      // einem anderen Tag von vorn. Da sitzt vielleicht jemand anderes davor.
      await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + TAG)`);
      await schlaf(2300);
      await vonVorn();
      await gleich("an einem anderen Tag nicht", "bilder()", " | ");
    });

    await w.faelle("8 ein Pult lädt neu, während das andere schreibt", 2, async () => {
      await ev(`zug("A", 60, 25)`);
      await schlaf(100);
      await w.laden("B");
      await fertig();
      await w.bereit("B");
      await gleich("der Strich ist überall ganz", "bilder()", drei("60"));
      await ev(`var F = schreib("A", "ein langer Text"); F.setSelectionRange(4, 4)`);
      await w.laden("B");
      await w.bereit("B");
      await schlaf(1300);
      await gleich("die Schreibmarke bleibt", `F.selectionStart + F.value + F.isConnected`, "4ein langer Texttrue", 0);
      await gleich("der Text kommt drüben an", `text("B") + text("S")`, "ein langer Textein langer Text");
    }, IN7A + LAHM);

    await w.faelle("9 Bühne neu, das iPad war weg", 2, async () => {
      await ev(`zug("A", 5); zug("A", 6, 0, .6)`);
      await gleich("zu Beginn", "bilder()", drei("5,6"));
      await ev(`leitung("B", false); zug("B", 12, 0, .8); schreib("B", "vom iPad"); zu("B")`);
      const weg = await ev(`(function () { var s = frames.A.typstage.sprecher.striche(0)[0];
        frames.A.typstage.sprecher.malen({ b: "radier", i: s.i }); return s.i; })()`);
      await gleich("am Mac radiert", "bild(dokVon('S'))", "6");
      await w.laden("S");
      await w.bereit("S");
      await ev(`leitung("B", true)`);
      await gleich("beides vereinigt", "bilder()", drei("6,12"), 5000);
      await gleich("der Text dazu", `text("S") + text("A")`, "vom iPadvom iPad");
      await bleibt("Radiertes bleibt weg", `alle(function (w) { return dokVon(w).striche.some(function (s) {
        return s.i === "${weg}"; }); })`, drei("false"), 1200);
    }, IN7A + `; ABLAGE.warte = 60` + LAHM);

    await w.faelle("10 Leitung weg, dieselbe Bühne", 2, async () => {
      await ev(`zug("A", 5)`);
      await gleich("zu Beginn", "bilder()", drei("5"));
      await ev(`leitung("B", false); zug("B", 12, 0, .8); schreib("B", "ohne Netz"); zu("B"); zug("A", 7, 0, .6)`);
      await schlaf(3000);
      await gleich("solange fehlt es", "bild(dokVon('S'))", "5,7", 0);
      await ev(`leitung("B", true)`);
      await gleich("danach überall alles", "bilder()", drei("5,7,12"), 4000);
      await gleich("auch der Text", `text("S") + text("A")`, "ohne Netzohne Netz");
      // Ein kurzer Riss mitten im Strich, zu kurz für ein Angebot: das Ende heilt ihn.
      await ev(`zug("A", 50, 20, .45)`);
      await schlaf(250);
      await ev(`leitung("B", false)`);
      await schlaf(300);
      await ev(`leitung("B", true)`);
      await fertig();
      await gleich("nach einem kurzen Riss ganz", "bilder()", drei("5,7,12,50"), 1000);
    }, IN7A + LAHM);

    await w.faelle("15 geleert, neu geladen, zurückgeholt", 2, async () => {
      await ev(`zug("A", 5); zug("A", 6, 0, .6)`);
      await gleich("zu Beginn", "bilder()", drei("5,6"));
      await ev(`leitung("B", false)`);
      await w.tasten("A", ["x"]);
      await gleich("geleert", "bild(dokVon('S'))", "");
      await neu("A");
      await w.tasten("A", ["z"]);
      await gleich("zurück im Saal", "bild(dokVon('S'))", "5,6");
      // Das dritte Fenster kennt noch die alten Striche und bietet sie an.
      await ev(`leitung("B", true)`);
      await schlaf(2500);
      await gleich("überall einfach", "bilder()", drei("5,6"), 0);
      await gleich("mit neuer Kennung", `dokVon("B").striche.every(function (s) { return /\\.1$/.test(s.i); })`, true, 0);
      // Und noch einmal, jetzt von `.1` nach `.2`.
      await w.tasten("B", ["x"]);
      await gleich("wieder geleert", "bilder()", drei(""));
      await w.tasten("B", ["z"]);
      await gleich("wieder zurück", "bilder()", drei("5,6"));
    }, IN7A);

    await w.faelle("16 verdichten", 1, async () => {
      // Eine Schleife wie von Hand, nach der im Bauplan gemessen wurde: unter 40.
      // Und ein weiter Bogen über die ganze Folie. Der braucht bei 0,25 pt auch
      // bestenfalls 50 Punkte (ausgerechnet), darum dort höchstens die Hälfte mehr.
      const ZUG = {
        Schleife: [40, `(function (t) { return [.5 + (13 * Math.sin(t) + 4 * t) / 842, .5 + 10.4 * Math.cos(1.7 * t) / 474]; })(i / n * 2.8 * Math.PI)`],
        Bogen: [75, `[.05 + .9 * i / (n - 1), .5 + .3 * Math.sin(i / 25)]`]
      };
      for (const [art, [grenze, kurve]] of Object.entries(ZUG)) {
        const mass = JSON.parse(await ev(`(async function () {
          var n = 200, roh = [];
        MIT = [];
          for (var i = 0; i < n; i++) roh.push(${kurve});
          zeig("A", "down", roh[0][0], roh[0][1]);
          for (i = 1; i < n; i++) zeig("A", "move", roh[i][0], roh[i][1]);
          zeig("A", "up", roh[n - 1][0], roh[n - 1][1]);
          await new Promise(function (r) { setTimeout(r, 300); });
          var s = frames.A.typstage.pruef.klasse().dok, f = s.format, p = s.striche[s.striche.length - 1].p, x = 0, y = 0, neu = [];
          for (i = 0; i < p.length; i += 2) neu.push([(x += p[i]) / 10, (y += p[i + 1]) / 10]);
          var weit = 0;
          // Gemessen an dem, woraus der Strich bestand: Was die Hand unter zwei
          // Promille der Breite zittert, war schon immer nicht darunter.
          roh = [];
          MIT.forEach(function (m) { if (m[0] === "A" && m[1].kanal === "tinte") m[1].punkte.forEach(function (q) {
            if (!q.b) roh.push([q.x, q.y]); }); });
          if (roh.length < 60) throw new Error("nur " + roh.length + " Punkte unterwegs");
          roh.forEach(function (q) {
            var a = q[0] * f[0], b = q[1] * f[1], nah = 1e9;
            for (var i = 1; i < neu.length; i++) {
              var u = neu[i - 1], v = neu[i], dx = v[0] - u[0], dy = v[1] - u[1];
              var t = Math.max(0, Math.min(1, ((a - u[0]) * dx + (b - u[1]) * dy) / (dx * dx + dy * dy || 1)));
              nah = Math.min(nah, Math.hypot(a - u[0] - t * dx, b - u[1] - t * dy));
            }
            weit = Math.max(weit, nah);
          });
          return JSON.stringify({ punkte: neu.length, weit: weit, ganz: p.every(Number.isInteger) });
        })()`));
        console.log("         " + art + ": 200 Punkte -> " + mass.punkte + ", Abstand höchstens " + mass.weit.toFixed(2) + " pt");
        if (!(mass.punkte >= 10 && mass.punkte < grenze)) klage(art + ": aus 200 Punkten wurden " + mass.punkte);
        if (!(mass.weit <= 0.3)) klage("der verdichtete Strich liegt " + mass.weit.toFixed(2) + " pt daneben");
        if (!mass.ganz) klage("die Punkte sind keine ganzen Zehntel");
      }
      await gleich("drüben genauso", `JSON.stringify(dokVon("S").striche) === JSON.stringify(dokVon("A").striche)`, true);
    }, IN7A);

    await w.faelle("20 neuer Bau gleicher Größe", 2, async () => {
      const alt = w.dateien["/deck.html"][1];
      try {
        const frisch = alt.replace(/data-schluessel="f:Drei"/, 'data-schluessel="f:Drei neu"');
        if (frisch === alt) klage("das Deck trägt keinen Schlüssel f:Drei");
        await ev(`frames.A.marke = frames.B.marke = 1`);
        // Zuerst nur ein Pult: die Bühne ist die ältere. Einmal laden, dann Ruhe.
        w.dateien["/deck.html"][1] = frisch;
        await w.laden("A");
        await schlaf(1500);
        await w.bereit("A");
        await schlaf(1500);
        await ev(`frames.A.marke = 2`);
        await bleibt("gegen eine ältere Bühne lädt es nicht endlos", `frames.A.marke`, 2, 2500);
        await w.laden("S");
        await w.bereit("S");
        await gleich("B hat neu geladen", `frames.B.marke`, undefined, 5000);
        await w.bereit("B");
        await gleich("ein Bau", `new Set([frames.S, frames.A, frames.B].map(function (f) { return f.typstage.pruef.bau; })).size`, 1);
        await ev(`frames.B.marke = 3`);
        await bleibt("und nur einmal", `frames.B.marke`, 3, 2200);
      } finally { w.dateien["/deck.html"][1] = alt; }
    }, IN7A);

    await w.faelle("21 eingefroren, dann eine andere Klasse", 1, async () => {
      await ev(`schreib("A", "Text der 7a"); zu("A")`);
      await gleich("Text im Saal", `text("S")`, "Text der 7a");
      await w.tasten("A", ["e"]);
      await gleich("eingefroren", `frames.S.typstage.sprecher.eingefroren()`, true);
      await ev(`frames.A.typstage.klasse.waehle("7b")`);
      await gleich("7b zeigt nichts von 7a", `klassenJetzt() + text("S")`, "fest:7b | fest:7b");
      await neu("S");
      await gleich("auch nach dem Neuladen im Frost", `frames.S.typstage.sprecher.eingefroren() + text("S")`, "true");
      // Und ein Frost, der von einer anderen Klasse übrig ist. Auch nicht für den
      // Augenblick, in dem die Bühne noch liest.
      await ev(`sessionStorage.setItem("ts-frost:" + frames.S.typstage.pruef.deck,
        JSON.stringify({ k: "7a", s: { feld: { t: "Text der 7a" } } })); ABLAGE.warte = 1500`);
      await w.laden("S");
      await gleich("sie liest", `(frames.S.typstage && frames.S.document.readyState === "complete") ? kl("S").z : ""`, "laedt", 2500);
      await gleich("und zeigt nichts Fremdes", `text("S")`, "", 0);
      await gleich("danach auch nicht", `kl("S").z + frames.S.typstage.sprecher.eingefroren() + text("S")`, "festtrue", 5000);
      await ev(`ABLAGE.warte = 5`);
      await schlaf(1200);
      await w.tasten("A", ["e"]);
      await gleich("aufgetaut", `text("S")`, "");
      // Auftauen, wechseln, wieder einfrieren, wechseln: die Klasse zieht jedes Mal mit.
      await ev(`frames.A.typstage.klasse.waehle("7a")`);
      await gleich("7a wieder da", `text("S")`, "Text der 7a");
      await w.tasten("A", ["e"]);
      await ev(`frames.A.typstage.klasse.waehle("7b")`);
      await gleich("wieder nichts in 7b", `klassenJetzt() + text("S")`, "fest:7b | fest:7b");
      await neu("S");
      await gleich("auch nach dem zweiten Frost", `frames.S.typstage.sprecher.eingefroren() + text("S")`, "true");
      await gleich("7a hat seinen Text noch", `dok("7a").texte.feld.t`, "Text der 7a");
    }, IN7A);

    await w.faelle("22 ein eingebetteter Rahmen wird nicht Partner", 1, async () => {
      for (const f of ["S", "A"]) {
        await ev(`(function () {
          var r = frames.${f}.typstage.slides[0].querySelector("iframe").contentWindow;
          r.eval("window.POST = []; addEventListener('message', function (e) { if (e.data.kanal) POST.push(e.data.kanal); });"
            + "parent.postMessage({ typstage: 1, kanal: 'hallo', frisch: 1, wer: 'boese1', deck: " + JSON.stringify(frames.${f}.typstage.pruef.deck) + " }, '*')");
        })()`);
      }
      await schlaf(200);
      await ev(`zug("A", 5)`);
      await gleich("der Strich geht an die Bühne", "bilder()", "5 | 5");
      for (const f of ["S", "A"]) {
        await bleibt("Post beim Rahmen in " + f, `frames.${f}.typstage.slides[0].querySelector("iframe").contentWindow.POST.join()`, "", 100);
      }
    }, IN7A);

    // ── Was der Automat sonst noch zusagt ────────────────────────────────────
    await w.faelle("wahl: zwei zugleich, unbekannt, neu", 2, async () => {
      // B hängt nach: sein Wunsch kommt an, wenn der von A schon gilt.
      await ev(`ZEIT.B = 200; frames.A.typstage.klasse.waehle("7b"); frames.B.typstage.klasse.waehle("")`);
      await gleich("die erste gilt", "klassenJetzt()", drei("fest:7b"));
      await bleibt("und bleibt", "klassenJetzt()", drei("fest:7b"), 500);
      await ev(`ZEIT.B = 0`);
      await ev(`frames.A.typstage.klasse.waehle("9z")`);
      await bleibt("eine unbekannte ändert nichts", "klassenJetzt()", drei("fest:7b"), 400);
      const fehler = await ev(`Promise.all(["../x", "7a.", "", " ", "a/b"].map(function (n) {
        return frames.S.typstage.klasse.neu(n); })).then(function (l) { return l.map(function (x) { return x.fehler; }).join(); })`);
      if (fehler !== "name,name,name,name,name") klage("ungültige Namen: " + fehler);
      await ev(`frames.A.typstage.klasse.neu(" 8B ")`);
      await gleich("eine neue", "klassenJetzt()", drei("fest:8b"));
      await gleich("mit ihrem Namen", `kl("B").name + kl("B").nr`, "8B" + await ev(`kl("S").nr`));
      await ev(`frames.A.typstage.klasse.neu("7A")`);
      await gleich("7A ist 7a", `klassenJetzt() + kl("A").name`, drei("fest:7a") + "7a");
    }, IN7A);

    await w.faelle("ablage: Schreiben und Lesen scheitern", 1, async () => {
      await ev(`ABLAGE.fehler["schreib:7a"] = "voll"; zug("A", 6)`);
      await gleich("der Fehler steht am Pult", `kl("A").ablage`, "voll");
      const r = await ev(`frames.S.typstage.klasse.waehle("7b").then(function (x) { return x.fehler; })`);
      if (r !== "voll") klage("der Wechsel meldet " + r);
      await gleich("kein Wechsel", "klassenJetzt() + ' ' + bilder()", "fest:7a | fest:7a 6 | 6");
      await ev(`ABLAGE.fehler = { "lies:7b": "neuer" }; frames.A.typstage.klasse.waehle("7b")`);
      await gleich("unlesbar heißt fragen", "klassenJetzt() + kl('A').fehler['7b']", "fragt:? | fragt:?neuer");
      await gleich("7a ist gesichert", `bild(dok("7a"))`, "6");
      await gleich("7b bleibt unberührt", `ABLAGE.ruf.indexOf("schreib:7b")`, -1);
    }, IN7A);

    await w.faelle("ablage: derselbe Stand an zwei Orten", 1, async () => {
      await gleich("beide zusammen", "bilder()", "2,3 | 2,3");
      await gleich("und so gesichert", `bild(dok("7a"))`, "2,3");
      await gleich("7b nennt ihren Fehler", `kl("A").fehler["7b"]`, "rechte");
    }, IN7A + `; ABLAGE.klassen[1].fehler = "rechte";
      function eines(n, p) { return JSON.stringify({ v: 1, art: "typstage-klasse", ep: "cccccc", rev: n,
        striche: [{ i: "cccccc-" + n, an: "folie:f:Eins", f: "#ff0000", w: 3, p: p }] }); }
      ABLAGE.dok["7a"] = eines(1, [1, 1, 5, 5]); ABLAGE.zweit["7a"] = eines(2, [1, 1, 5, 5, 5, 9])`);

    await w.faelle("ablage: jemand anderes schrieb", 1, async () => {
      // Erst Ruhe: Sonst meldete etwas anderes den Konflikt mit.
      await schlaf(3000);
      await ev(`ABLAGE.fremd["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", ep: "eeeeee", rev: 9 }); zug("A", 6)`);
      await gleich("meins gilt", `bild(dok("7a"))`, "6");
      await gleich("und das Pult erfährt es", `kl("A").konflikt`, true, 1000);
    }, IN7A);

    await w.faelle("ablage: die Erlaubnis kommt spät", 1, async () => {
      // macOS fragt, ob die App an den Ordner darf, und jemand liest erst einmal.
      await gleich("solange keine Klasse", "klassenJetzt()", "fragt:? | fragt:?", 16500);
      await gleich("dann die von heute, mit Inhalt", "klassenJetzt() + bilder()", "fest:7a | fest:7a4 | 4", 7000);
      await gleich("ohne Fehler", `kl("A").ablage + JSON.stringify(kl("A").fehler)`, "ok{}");
      // Wer inzwischen geschrieben hat, behält es; die Klassen sind dann nur zu wählen.
      await ev(`ABLAGE.start = 13000; frames.S.typstage = null; sessionStorage.clear(); frames.S.location.replace("deck.html")`);
      await w.bereit("S");
      await gleich("wieder ohne", "klassenJetzt()", "ohne: | ohne:", 13000);
      await ev(`zug("A", 7)`);
      await gleich("die Liste kommt", `frames.A.typstage.klasse.liste().map(function (x) { return x.id; }).join()`, "7a", 6000);
      await gleich("das Geschriebene bleibt", "klassenJetzt() + bilder()", "ohne: | ohne:7 | 7", 0);
    }, `klassen(["7a"], "7a"); ABLAGE.start = 17500; ABLAGE.dok["7a"] = JSON.stringify({ v: 1, art: "typstage-klasse", ep: "cccccc",
      rev: 2, striche: [{ i: "cccccc-1", an: "folie:f:Eins", f: "#ff0000", w: 3, p: [1, 1, 5, 5, 5, -5, 5, 5] }] })`);

    await w.faelle("laden: was drüben noch fertig wird, geht nicht verloren", 2, async () => {
      await ev(`ABLAGE.warte = 300; ZEIT.B = 40; zug("B", 40, 20)`);
      await schlaf(300);
      // Erst sichert die Bühne 7a, dann schreibt sie 7b. Dazwischen endet der Strich.
      await gleich("7b geladen", `frames.S.typstage.klasse.laden(JSON.stringify({ v: 1, art: "typstage-klasse", titel: dokVon("S").titel,
        format: dokVon("S").format, klasse: { id: "7b", name: "7b" }, striche: [{ i: "dddddd-1", an: "folie:f:Eins", f: "#ff0000", w: 3,
        p: [100, 100, 9, 9, 9, 9] }] })).then(JSON.stringify)`, '{"ok":true,"k":"7b"}', 0);
      await gleich("7b steht da", "klassenJetzt() + bilder()", drei("fest:7b") + drei("3"));
      await gleich("der Strich gehört 7a", `bild(dok("7a"))`, "40", 3000);
      await gleich("und verworfen wurde nichts", `kl("S").spaet`, 0, 0);
    }, IN7A);

    await w.faelle("ein Pult, das den Stand nie bekommt, fragt mit Maß", 2, async () => {
      await ev(`VERLOREN.B = "stand"; frames.A.typstage.klasse.waehle("7b")`);
      await gleich("7b gilt", "kl('S').k", "7b");
      await ev("MIT = []");
      await schlaf(3000);
      const n = await ev(`MIT.filter(function (m) { return m[0] === "B" && m[1].kanal === "hallo"; }).length`);
      if (n < 2 || n > 10) klage("in 3 s " + n + "-mal gefragt, erwartet 2 bis 10");
      await ev("VERLOREN = {}");
      await gleich("dann ist es einig", "klassenJetzt()", drei("fest:7b"));
    }, IN7A);

    await w.faelle("leeren: ein altes Pult bringt nichts zurück", 2, async () => {
      await ev(`zug("A", 6)`);
      await gleich("steht da", "bilder()", drei("6"));
      await ev(`leitung("B", false); frames.A.typstage.klasse.leeren()`);
      await gleich("geleert", "bild(dokVon('S')) + bild(dokVon('A'))", "");
      await w.laden("S");
      await w.bereit("S");
      await ev(`leitung("B", true)`);
      await schlaf(2500);
      await gleich("bleibt leer, auch nach dem Angebot", "bilder()", drei(""), 0);
      await ev(`zug("B", 9)`);
      await gleich("neu gezeichnet", "bilder()", drei("9"));
      await ev(`frames.A.typstage.klasse.leeren()`);
      await gleich("noch einmal leer", "bilder()", drei(""));
      await ev(`frames.B.typstage.klasse.zurueck()`);
      await gleich("zurückgeholt", "bilder()", drei("9"));
    }, IN7A);

    await w.faelle("dokument: vereinigen und prüfen", 1, async () => {
      const r = JSON.parse(await ev(`(function () {
        var P = frames.S.typstage.pruef, D = function () { return JSON.parse(JSON.stringify(dokVon("S"))); };
        var s = function (i, n, o) { var q = { i: i, an: "folie:f:Eins", f: "#000000", w: 3, p: [] };
          for (var k = 0; k < 2 * n; k++) q.p.push(k); if (o) q.o = 1; return q; };
        var a = D(), b = D();
        a.striche = [s("aaaaaa-1", 3), s("aaaaaa-2", 5, 1), s("aaaaaa-3", 2)]; a.geloescht = ["bbbbbb-1"];
        b.striche = [s("bbbbbb-1", 4), s("aaaaaa-2", 3), s("bbbbbb-2", 4)]; b.geloescht = ["aaaaaa-3"];
        a.texte = { x: { t: "alt", r: 2, von: "aaaaaa" }, y: { t: "eins", r: 3, von: "aaaaaa" } };
        b.texte = { x: { t: "neu", r: 3, von: "bbbbbb" }, y: { t: "zwei", r: 3, von: "bbbbbb" } };
        a.luecken = { l: { t: "offline", r: 1, von: "aaaaaa" } };
        b.luecken = { l: { auf: true, r: 3, von: "bbbbbb" } };
        a.rev = 4; b.rev = 9; a.unbekannt = 1;
        var kurz = function (d) { return d.striche.map(function (q) { return q.i + "/" + q.p.length / 2 + (q.o ? "o" : ""); })
          .sort().join() + " " + d.texte.x.t + d.texte.y.t + " " + d.verdraengt.map(function (v) { return v.t; }).sort().join() + " " + d.rev + " " + d.luecken.l.t + d.luecken.l.auf; };
        return JSON.stringify([kurz(P.vereinige(a, b)), kurz(P.vereinige(b, a)), P.vereinige(a, a).rev, P.vereinige(b, a).unbekannt]);
      })()`));
      const soll = "aaaaaa-1/3,aaaaaa-2/3,bbbbbb-2/4 neuzwei alt,eins 10 offlinetrue";
      if (r[0] !== soll) klage("a mit b: " + r[0]);
      if (r[1] !== soll) klage("b mit a: " + r[1]);
      if (r[2] !== 4) klage("nichts Neues, und doch zählt rev weiter: " + r[2]);
      if (r[3] !== 1) klage("ein unbekanntes Feld ging verloren");
      // Eine Datei mit fremdem Unrat: was brauchbar ist, gilt, der Rest fällt weg.
      await ev(`ABLAGE.dok["7b"] = '{"v":1,"art":"typstage-klasse","ep":"cccccc","rev":3,"morgen":[1],'
        + '"format":[' + dokVon("S").format.map(function (z) { return z * 2; }) + '],'
        + '"texte":{"__proto__":{"t":"boese"},"feld":{"t":"<img src=x onerror=alert(1)>","r":2,"von":"cccccc","spaeter":5}},'
        + '"striche":[{"i":"cccccc-1","an":"folie:f:Eins","f":"#FF0000","w":6,"p":[100,100,200,200],"neu":7},'
        + '{"i":"x","an":"folie:f:Eins","f":"#ff0000","p":[1,1]},{"i":"cccccc-2","an":"weg:x","p":[1,1]},'
        + '{"i":"cccccc-3","an":"folie:f:Eins","p":[1]},{"i":"cccccc-4","an":"folie:f:Weg","p":[1,1,5,5]}]}';
        frames.A.typstage.klasse.waehle("7b")`);
      await gleich("7b", "klassenJetzt()", "fest:7b | fest:7b");
      await gleich("zwei Striche, einer ohne Folie", `bilder() + " " + kl("S").offen + kl("A").offen`, "2,2 | 2,2 11");
      await gleich("im halben Format halb so groß", `JSON.stringify([dokVon("A").striche[0].p, dokVon("A").striche[0].w])`, "[[50,50,100,100],3]");
      await gleich("Text bleibt Text", `text("S")`, "<img src=x onerror=alert(1)>");
      await ev(`zug("A", 4)`);
      await gleich("Unbekanntes überlebt das Schreiben", `(function () { var d = dok("7b");
        return JSON.stringify([d.striche.length, d.morgen, d.striche[0].neu, d.texte.feld.spaeter, d.striche.some(function (s) { return "o" in s; })]); })()`,
        "[3,[1],7,5,false]");
      await ev(`ABLAGE.dok["7a"] = '{"v":2,"art":"typstage-klasse"}'; frames.A.typstage.klasse.waehle("7a")`);
      await gleich("eine neuere Fassung wird nicht geladen", "klassenJetzt() + kl('A').fehler['7a']", "fragt:? | fragt:?neuer");
      await gleich("und nicht überschrieben", `ABLAGE.dok["7a"]`, '{"v":2,"art":"typstage-klasse"}');
    }, IN7A);

    await w.faelle("app: Umzug aus dem Speicher, unterlegener Text, PDF", 1, async () => {
      // Von einer App ohne Dateien: das Dokument zieht um, und erst dann geht es dort weg.
      await gleich("aus dem Speicher gelesen", "bilder() + text('S')", "2 | 2alt");
      await gleich("jetzt in der Datei", `bild(dok("7a"))`, "2");
      await gleich("und dort weg", `localStorage.getItem("typstage:klasse:v1:/deck.html:7a")`, null);
      // Ein unterlegener Text wird genannt, kommt auf Wunsch dazu und danach nicht wieder.
      const id = await ev(`frames.A.typstage.klasse.offen().map(function (o) { return o.id; }).join()`);
      if (!/^verdraengt:feld/.test(id)) klage("der unterlegene Text fehlt: " + id);
      await gleich("dazu damit", `frames.A.typstage.klasse.zuweisen(${JSON.stringify(id)}).then(function (o) { return !!o.ok; })`, true, 0);
      await gleich("beide Texte", `text("S") + kl("S").offen`, "altunterlegen0");
      // Das Pult kennt ihn noch und bietet nach einem Abriss alles an, was es hat.
      await ev(`leitung("A", false)`);
      await schlaf(3000);
      await ev(`leitung("A", true)`);
      await schlaf(2500);
      await gleich("er kommt nicht wieder", `kl("S").offen + "" + kl("A").offen`, "00", 0);
      await neu("A");
      await gleich("auch nach einem neuen Pult", `text("A") + kl("A").offen + kl("S").offen`, "altunterlegen00");
      // Das Pult bittet, die App setzt; heraus kommt der Name, kein Pfad.
      await gleich("PDF", `frames.A.typstage.klasse.pdf().then(JSON.stringify)`, '{"ok":true,"name":"7a.pdf","warnung":"Hinweis"}', 0);
      await gleich("mit dem Dokument", `ABLAGE.pdf.k + bild(JSON.parse(ABLAGE.pdf.doc)) + JSON.parse(ABLAGE.pdf.doc).klasse.name`, "7a27a");
      await gleich("alle Pulte sehen es", `kl("A").pdf.name`, "7a.pdf");
      await gleich("im Finder zeigen und teilen", `frames.A.typstage.klasse.zeige().then(function (o) {
        return frames.A.typstage.klasse.teile().then(function (p) { return ABLAGE.ruf.slice(-2).join() + o.ok + p.ok; }); })`, "zeige:7a,teile:7atruetrue", 0);
      // Vom iPad aus geht am Mac kein Fenster auf.
      await ev(`Object.defineProperty(frames.A.navigator, "maxTouchPoints", { value: 5 })`);
      await gleich("am iPad nicht", `frames.A.typstage.klasse.zeige().then(function (o) { return o.fehler + ABLAGE.ruf.slice(-1); })`, "macteile:7a", 0);
    }, IN7A + `; localStorage.setItem("typstage:klasse:v1:/deck.html:7a", JSON.stringify({ v: 1, art: "typstage-klasse", ep: "bbbbbb",
      rev: 2, klasse: { id: "7a", name: "7a" }, striche: [{ i: "bbbbbb-1", an: "folie:f:Eins", f: "#ff0000", w: 3, p: [100, 100, 9, 9] }],
      texte: { feld: { t: "alt", r: 1, von: "bbbbbb" } }, verdraengt: [{ art: "text", name: "feld", t: "unterlegen" }] }))`);

    // ── Ohne App: die Dokumente liegen im Speicher des Browsers ──
    if (w) { klagen.push(...w.klagen); await w.ende(); w = null; }
    nummer = 0;
    w = await weiche({ name: "speicher", deck: DECK_SPEICHER, helfer: HELFER + HELFER_SPEICHER,
                       nur: NUR || (() => nummer++ % TEILE === +TEIL), browser: arg("--browser") });
    await browserFaelle(w);
  } catch (e) {
    klagen.push("abgebrochen: " + (e.stderr ? String(e.stderr) : e.stack));
  } finally {
    if (w) { klagen.push(...w.klagen); await w.ende(); }
  }
  urteil("Klasse", klagen, TEIL ? "Teil " + TEIL + " gut" : "gut");
})();

async function browserFaelle(w) {
  const { ev, gleich, bleibt, neu, klage } = w;
  const IN7A = `speicher(["7a", "7b"], "7a")`;
  const drei = (x) => [x, x, x].join(" | ");
  const sicher = (k, soll) => gleich("gesichert in " + k, `bild(lager("${k}"))`, soll);
  const beide = async () => { await w.laden("S"); await w.laden("A"); await w.bereit("S"); await w.bereit("A"); await schlaf(1500); };

  await w.faelle("1 nie eine Klasse", 1, async () => {
    await gleich("keine Frage", "klassenJetzt()", "ohne: | ohne:");
    await ev(`schreib("A", "wie immer"); zu("A")`);
    await gleich("im Saal", `text("S")`, "wie immer");
    await gleich("am alten Ort", `JSON.parse(localStorage.getItem("typstage:text:/deck.html:feld")).t`, "wie immer");
    await neu("S");
    await gleich("nach dem Neuladen", `text("S") + klassenJetzt()`, "wie immerohne: | ohne:");
    await gleich("nichts Neues im Speicher", "eigene()", "", 0);
    // Striche: am selben Tag wieder da, an einem anderen nur noch angeboten.
    await ev(`zug("A", 8)`);
    await gleich("der Strich im Entwurf", "bild(entwuerfe())", "8");
    await beide();
    await gleich("nach dem Neuladen beider", "bilder() + text('S')", "8 | 8wie immer");
    await ev(`var M = JSON.parse(sessionStorage.getItem("ts-klasse:/deck.html")); M.tag = tag(-1);
      sessionStorage.setItem("ts-klasse:/deck.html", JSON.stringify(M))`);
    await beide();
    await gleich("am nächsten Tag", "bilder() + text('S') + klassenJetzt()", " | wie immerohne: | ohne:");
    await gleich("wird er angeboten", `kl("A").z + frames.A.typstage.klasse.entwuerfe().map(function (e) {
      return e.grund + e.striche; }).join()`, "ohneohne1");
    if (/typstage:klasse/.test(await ev("eigene()"))) klage("ohne Klasse steht eine Klasse im Speicher: " + await ev("eigene()"));
    // Verworfen ist verworfen.
    await ev(`ruf("A", "entwurf", frames.A.typstage.klasse.entwuerfe()[0].ep, { weg: true })`);
    await gleich("verworfen", `entwuerfe().length + " " + frames.A.typstage.klasse.entwuerfe().length`, "0 0");
  });

  await w.faelle("2 zwei Klassen", 2, async () => {
    await ev(`zug("A", 6); schreib("B", "Grüße, π"); zu("B")`);
    await gleich("7a", "bilder() + alle(text)", drei("6") + drei("Grüße, π"));
    await gleich("die Wahl gelingt", `ruf("A", "waehle", "7b")`, '{"ok":true}', 0);
    await gleich("7b ist leer", "klassenJetzt() + bilder() + alle(text) + alle(gemalt)",
      drei("fest:7b") + drei("") + drei("") + drei("0"));
    await sicher("7a", "6");
    await gleich("nichts jenseits von Latin-1", `/[^\\u0000-\\u00ff]/.test(localStorage.getItem("typstage:klasse:v1:/deck.html:7a"))`, false);
    await ev(`zug("B", 9)`);
    await sicher("7b", "9");
    await ev(`ruf("B", "waehle", "7a")`);
    await gleich("zurück in 7a", "klassenJetzt() + bilder() + alle(text)", drei("fest:7a") + drei("6") + drei("Grüße, π"));
    await gleich("der Text ohne Klasse blieb unberührt", `localStorage.getItem("typstage:text:/deck.html:feld")`, null);
    await gleich("die Klassen gelten für alle Decks, die letzte vorn",
      `JSON.parse(localStorage.getItem("typstage:klassen:v1")).map(function (x) { return x.id; }).join()
       + JSON.parse(localStorage.getItem("typstage:klasse-zuletzt:/deck.html")).k`, "7a,7b7a");
    await beide();
    await gleich("und nach dem Neuladen", "klassenJetzt() + bilder() + text('S')", drei("fest:7a") + drei("6") + "Grüße, π");
    // Geleert, neu geladen und doch zurückgeholt.
    await ev(`ruf("A", "leeren")`);
    await gleich("geleert", "bilder() + bild(lager('7a'))", drei(""));
    await beide();
    await gleich("zurückholen geht noch", `kl("A").weg`, true);
    await ev(`ruf("A", "zurueck")`);
    await gleich("alles wieder da", "bilder() + text('S') + bild(lager('7a'))", drei("6") + "Grüße, π6");
  }, IN7A);

  // Eine zweite Bühne auf dieselbe Datei, an der Weiche vorbei. Eine taube erfährt
  // nicht, was andere speichern: So steht es, wenn beide im selben Augenblick schreiben.
  w.dateien["/deck.html"][1] = w.dateien["/deck.html"][1].replace(/<head[^>]*>/, (m) => m
    + `<script>if (location.search === "?taub") addEventListener("storage", function (e) { e.stopImmediatePropagation(); });</script>`);
  const zweite = async (taub) => {
    await ev(`(function () { var f = document.createElement("iframe"); f.name = "S2"; f.src = "deck.html${taub ? "?taub" : ""}";
      f.style.cssText = "width:400px;height:225px"; document.body.appendChild(f); })()`);
    await gleich("die zweite Bühne", `!!frames.S2.typstage && kl("S2").z`, "fest", 15000);
    // Auch „bis hier“ schreibt; danach ist sie still.
    await gleich("sie hat sich gesetzt", `!!kl("S2").bis`, true, 5000);
    await schlaf(900);
  };
  const dort = (i, n) => ev(`(function () { var p = [100, 500]; for (var j = 1; j < ${n}; j++) p.push(100, j % 2 ? 50 : -50);
    frames.S2.__tsHub.recv(JSON.stringify({ typstage: 1, kanal: "tinte", wer: "zweite", deck: frames.S2.typstage.pruef.deck,
      k: "7a", nr: kl("S2").nr, punkte: [{ b: "ende", strich: { i: "zweite-${i}", an: "folie:f:Eins", f: "#ff0000", w: 3, p: p } }] })); })()`);

  await w.faelle("11 zwei Bühnen im selben Profil", 1, async () => {
    await ev(`zug("A", 5)`);
    await sicher("7a", "5");
    await zweite(true);
    await gleich("die zweite liest es", `bild(dokVon("S2"))`, "5");
    // Sie schreibt über das, was sie nicht kennt.
    await ev(`zug("A", 6, 0, .6)`);
    await sicher("7a", "5,6");
    await gleich("sie weiß davon nichts", `bild(dokVon("S2"))`, "5", 0);
    await dort(1, 7);
    await gleich("vereinigt", "bilder() + ' ' + bild(dokVon('S2')) + ' ' + bild(lager('7a'))", "5,6,7 | 5,6,7 5,6,7 5,6,7", 5000);
    // Danach wird die ältere zuletzt geschlossen.
    await ev(`zug("A", 8, 0, .8)`);
    await sicher("7a", "5,6,7,8");
    await gleich("auch davon weiß sie nichts", `bild(dokVon("S2"))`, "5,6,7", 0);
    await ev(`document.querySelector("[name=S2]").remove()`);
    await bleibt("nichts überschrieben", `bild(lager("7a"))`, "5,6,7,8", 900);
    await gleich("ohne Beanstandung", `kl("A").ablage + kl("A").konflikt`, "okfalse", 0);
    // Hier geleert, dort weitergeschrieben: zwei Dokumente, und keines ist weg.
    await zweite(true);
    await ev(`ruf("A", "leeren")`);
    await sicher("7a", "");
    await ev(`zug("A", 3)`);
    await sicher("7a", "3");
    await dort(2, 4);
    await gleich("dort gemeldet", `kl("S2").konflikt`, true, 5000);
    await gleich("der eine Stand", `bild(lager("7a"))`, "4,5,6,7,8");
    await gleich("der andere liegt daneben", `bild(JSON.parse(localStorage.getItem("typstage:klasse-weg:v1:/deck.html")).doc)`, "3");
    await gleich("und hier gilt, was gespeichert ist", "bilder()", "4,5,6,7,8 | 4,5,6,7,8");
    await gleich("mit einem Hinweis", `kl("A").konflikt`, true);
    // „Die Klasse stimmt“ räumt ihn nicht weg, und zurückholen lässt sich der andere.
    await ev(`ruf("A", "waehle", "7a")`); await schlaf(300);
    await gleich("er bleibt", `kl("A").konflikt + "" + !!kl("A").weg`, "truetrue");
    await ev(`frames.A.typstage.klasse.bestaetige("konflikt")`);
    await gleich("bis jemand ihn bestätigt", `kl("A").konflikt`, false);
  }, IN7A);

  await w.faelle("11 Unverändertes schreibt niemand", 1, async () => {
    await ev(`zug("A", 5)`);
    await gleich("bis hier steht fest", `!!(kl("S").bis)`, true, 5000);
    await sicher("7a", "5");
    await schlaf(900);
    await ev(`var ZAHL = 0; (function () { var S = frames.S.Storage.prototype, echt = S.setItem;
      S.setItem = function (k, v) { if (k.indexOf("typstage:klasse:v1") === 0) ZAHL++; return echt.call(this, k, v); }; })()`);
    await ev(`frames.S.typstage.klasse.sichernJetzt()`);
    await ev(`frames.S.dispatchEvent(new (frames.S.Event)("pagehide"))`);
    await bleibt("geschrieben beim Schließen", "ZAHL", 0, 500);
    await ev(`zug("A", 6, 0, .6)`);
    await gleich("nach einer Änderung schon", "ZAHL > 0", true);
  }, IN7A);

  await w.faelle("während geleert, geladen, zurückgeholt wird, zeichnet jemand", 2, async () => {
    const alleNeu = async () => { for (const f of "SAB") await w.laden(f); for (const f of "SAB") await w.bereit(f); await schlaf(1500); };
    const mitten = async (tat, was) => {
      await ev(`zug("B", 35, 12, .8)`);
      await schlaf(180);
      await gleich(was, tat, '{"ok":true', 0);
      await fertig();
      await schlaf(1500);
    };
    const fertig = () => gleich("die Züge sind zu Ende", "ZUEGE", 0, 8000);
    const kurz = (was, ...a) => `ruf("A", "${was}"${a.map((x) => ", " + x).join("")}).then(function (t) { return t.slice(0, 10); })`;
    await ev(`ZEIT.B = 40; zug("A", 5)`);
    await sicher("7a", "5");
    await mitten(kurz("leeren"), "leeren");
    await gleich("geleert bleibt geleert", "bilder() + bild(lager('7a'))", drei(""), 0);
    await alleNeu();
    await gleich("auch neu geladen", "bilder() + bild(lager('7a'))", drei(""), 0);
    await ev(`zug("A", 6)`);
    await sicher("7a", "6");
    await mitten(kurz("laden", `JSON.stringify({ v: 1, art: "typstage-klasse", titel: dokVon("S").titel, format: dokVon("S").format,
      klasse: { id: "7a", name: "7a" }, striche: [{ i: "dddddd-1", an: "folie:f:Eins", f: "#ff0000", w: 3, p: [100, 100, 9, 9, 9, 9] }] })`,
      "{ ersetzen: 1 }"), "laden");
    await gleich("die geladene Datei gilt", "bilder() + bild(lager('7a'))", drei("3") + "3", 0);
    await alleNeu();
    await gleich("auch neu geladen", "bilder() + bild(lager('7a'))", drei("3") + "3", 0);
    await ev(`ruf("A", "leeren")`);
    await gleich("geleert", "bilder()", drei(""));
    await mitten(kurz("zurueck"), "zurückholen");
    const da = await ev("bild(dokVon('S'))");
    if (!/^3,(9|[1-3][0-9])$/.test(da)) klage("zurückgeholt mit dem neuen Strich: " + da);
    await gleich("überall und im Speicher", "bilder() + bild(lager('7a'))", drei(da) + da, 0);
    await alleNeu();
    await gleich("auch neu geladen", "bilder() + bild(lager('7a'))", drei(da) + da, 0);
  }, IN7A);

  await w.faelle("ein halber Strich in der Ablage", 2, async () => {
    const fertig = () => gleich("die Züge sind zu Ende", "ZUEGE", 0, 8000);
    // Der erste löst das Sichern aus, vom zweiten liegt dann die Hälfte im Speicher.
    const halb = async (wer, hoehe) => {
      await ev(`zug("${wer}", 5, 0, .1); gerade("${wer}", 70, 30, ${hoehe})`);
      await schlaf(1000);
      await gleich("die Hälfte liegt im Speicher", `(function () { var x = weite(lager("7a")).split(","); return x.some(function (z) { return z > 10 && z < 90; }); })()`, true, 600);
    };
    await halb("A", .5);
    await w.laden("S"); await w.bereit("S");
    await fertig();
    await gleich("die Bühne lädt neu: der ganze Strich", "alle(function (w) { return weite(dokVon(w)); }) + weite(lager('7a'))",
      drei("77,95") + "77,95", 4000);
    // Das iPad verliert mitten im Strich das Netz, und die Bühne lädt neu.
    await halb("B", .6);
    await ev(`leitung("B", false)`);
    await fertig();
    await w.laden("S"); await w.bereit("S");
    await ev(`leitung("B", true)`);
    await gleich("nach dem Angebot", "alle(function (w) { return weite(dokVon(w)); }) + weite(lager('7a'))",
      drei("77,77,95,95") + "77,77,95,95", 6000);
    // Ein zweiter Tab übernimmt den halben und schreibt später etwas anderes.
    await zweite(false);
    await halb("A", .7);
    await fertig();
    await gleich("ganz gesichert", "weite(lager('7a'))", "77,77,77,95,95,95", 3000);
    await dort(3, 4);
    await schlaf(1500);
    await gleich("und so bleibt es", "alle(function (w) { return dokVon(w).striche.filter(function (s) { return s.p.length === 4; }).length; }) + lager('7a').striche.filter(function (s) { return s.p.length === 4; }).length",
      drei("3") + "3", 2000);
    await ev(`document.querySelector("[name=S2]").remove()`);
    // Einer, der nie endet, bleibt sichtbar und lässt sich sichern.
    await ev(`var DATEI = null; frames.S.URL.createObjectURL = function (b) { DATEI = b; return "blob:nichts"; };
      frames.S.HTMLAnchorElement.prototype.click = function () {}; zeig("A", "down", .2, .2); zeig("A", "move", .4, .2); frames.S.typstage.klasse.sichern()`);
    await gleich("in einer gesicherten Datei ist jeder fertig", `(DATEI ? DATEI.text() : Promise.resolve("")).then(function (t) { return /"o":/.test(t); })`, false, 0);
    await ev(`zeig("A", "up", .4, .2)`);
  }, IN7A);

  await w.faelle("ohne Klasse geschrieben, mitgenommen, zurück", 1, async () => {
    await ev(`schreib("A", "Geheim der 7a"); zu("A"); zug("A", 5)`);
    await gleich("ohne Klasse", `klassenJetzt() + bilder() + text("S")`, "ohne: | ohne:5 | 5Geheim der 7a");
    await gleich("mitgenommen", `ruf("A", "neu", "7a", { mit: true })`, '{"ok":true}', 0);
    await gleich("in 7a", `klassenJetzt() + bilder() + text("S")`, "fest:7a | fest:7a5 | 5Geheim der 7a");
    await sicher("7a", "5");
    await gleich("verschoben, nicht kopiert", `localStorage.getItem("typstage:text:/deck.html:feld")`, null);
    await ev(`ruf("A", "waehle", "")`);
    await gleich("ohne Klasse ist leer", `klassenJetzt() + bilder() + text("S") + text("A")`, "ohne: | ohne: | ");
    await ev(`ruf("A", "neu", "7b", { mit: true })`);
    await gleich("und 7b auch", `klassenJetzt() + bilder() + text("S") + text("A")`, "fest:7b | fest:7b | ");
    await gleich("7a hat alles", `bild(lager("7a")) + texte(lager("7a"))`, "5feld=Geheim der 7a");
    // Kein Platz: dann bleibt der Text, wo er ist.
    await ev(`ruf("A", "waehle", "").then(function () { schreib("A", "bleibt"); zu("A"); })`);
    await gleich("wieder ohne", `klassenJetzt() + text("S")`, "ohne: | ohne:bleibt");
    await ev(`var HEIL = voll("S", ":8a")`);
    await ev(`ruf("A", "neu", "8a", { mit: true })`);
    await schlaf(900);
    await gleich("ungesichert bleibt er am alten Ort", `(JSON.parse(localStorage.getItem("typstage:text:/deck.html:feld")) || {}).t`, "bleibt", 0);
    await ev(`HEIL()`);
    await gleich("bis er drüben liegt", `localStorage.getItem("typstage:text:/deck.html:feld") + texte(lager("8a") || { texte: {} })`, "nullfeld=bleibt", 7000);
  });

  await w.faelle("die Liste der Klassen kommt nach", 1, async () => {
    await ev(`var HEIL = voll("S"); ruf("A", "neu", "7c")`);
    await gleich("7c gilt", "klassenJetzt()", "fest:7c | fest:7c");
    await ev(`zug("A", 6)`);
    await gleich("nicht gesichert", `kl("A").ablage`, "voll");
    await ev(`HEIL()`);
    await gleich("danach heil", `kl("A").ablage + bild(lager("7c"))`, "ok6", 7000);
    await gleich("und in der Liste", `localStorage.getItem("typstage:klassen:v1")`, '[{"id":"7c","name":"7c"}]');
    await gleich("auch als letzte", `JSON.parse(localStorage.getItem("typstage:klasse-zuletzt:/deck.html") || "{}").k`, "7c");
  });

  await w.faelle("ein Pult schreibt, bevor es die Klasse kennt", 1, async () => {
    // Zweimal geschrieben: Diese Fassung ist die höhere und gewinnt.
    await ev(`schreib("A", "7a"); schreib("A", "7a-Text"); zu("A")`);
    await gleich("in 7a", `text("S")`, "7a-Text");
    await sicher("7a", "");
    await ev(`ZEIT.A = 1500`);
    await w.laden("A");
    await gleich("das Pult ist da", `!!(frames.A.typstage && frames.A.document.readyState === "complete")`, true, 5000);
    await gleich("und kennt den Stand nicht", `frames.A.typstage.pruef.klasse().sync`, 0, 0);
    await ev(`schreib("A", "sofort getippt"); zu("A")`);
    await gleich("nichts davon ohne Klasse", `localStorage.getItem("typstage:text:/deck.html:feld")`, null, 0);
    await gleich("es kommt in 7a an und geht nicht verloren", `alle(text) + alle(function (w) { return dokVon(w).verdraengt.map(function (v) { return v.t; }).join(); })`,
      "7a-Text | 7a-Textsofort getippt | sofort getippt", 9000);
    await gleich("und bleibt dort", `localStorage.getItem("typstage:text:/deck.html:feld")`, null, 0);
  }, IN7A);

  await w.faelle("12 der Speicher ist voll", 1, async () => {
    await ev(`zug("A", 5)`);
    await sicher("7a", "5");
    await ev(`var HEIL = voll("S"); zug("A", 6, 0, .6); schreib("A", "noch da"); zu("A")`);
    await gleich("gemeldet", `kl("A").ablage`, "voll", 3000);
    await gleich("zu sehen ist alles", "bilder() + text('S')", "5,6 | 5,6noch da", 0);
    await gleich("gewechselt wird nicht", `ruf("A", "waehle", "7b")`, '{"fehler":"voll"}', 0);
    await gleich("alles bleibt stehen", "klassenJetzt() + bilder() + text('S')", "fest:7a | fest:7a5,6 | 5,6noch da");
    await ev("HEIL()");
    await gleich("danach heil", `kl("A").ablage + bild(lager("7a")) + texte(lager("7a"))`, "ok5,6feld=noch da", 7000);
  }, IN7A);

  await w.faelle("12 voll, ohne Klasse", 1, async () => {
    await ev(`var HEIL = voll("S"); schreib("S", "ungesichert"); zu("S")`);
    await gleich("gemeldet", `kl("A").ablage`, "voll", 3000);
    await ev("localStorage.removeItem('typstage:text:/deck.html:feld'); HEIL()");
    await gleich("danach heil", `kl("A").ablage + (localStorage.getItem("typstage:text:/deck.html:feld") || "")`,
      'ok{"t":"ungesichert","z":0,"f":0}', 7000);
  });

  await w.faelle("13 ein Entwurf für morgen", 1, async () => {
    await gleich("ein neues Deck fragt", "klassenJetzt()", "fragt:? | fragt:?");
    await ev(`zug("A", 9); schreib("A", "ohne Wahl"); zu("A")`);
    await gleich("im Entwurf", "bild(entwuerfe()) + (entwuerfe()[0] || {}).grund", "9frage");
    await neu("S");
    await gleich("nach dem Neuladen", "klassenJetzt() + bilder() + text('S')", "fragt:? | fragt:?9 | 9ohne Wahl");
    // Fenster zu, am nächsten Tag wieder auf.
    await ev(`frames.S.typstage.klasse.sichernJetzt().then(function () { sessionStorage.clear(); })`);
    await beide();
    await gleich("die Bühne ist leer", "klassenJetzt() + bilder() + text('S')", "fragt:? | fragt:? | ");
    await gleich("ohne Klasse geht es nicht dazu", `ruf("A", "entwurf", frames.A.typstage.klasse.entwuerfe()[0].ep)`, '{"fehler":"klasse"}', 0);
    await ev(`ruf("A", "waehle", "7a")`);
    await gleich("auch in 7a steht er nicht von selbst", "klassenJetzt() + bilder()", "fest:7a | fest:7a | ");
    await ev(`zug("A", 4); schreib("A", "7a"); zu("A")`);
    await gleich("Zu 7a", `ruf("A", "entwurf", frames.A.typstage.klasse.entwuerfe()[0].ep)`, '{"ok":true}', 0);
    await gleich("bringt alles", "bilder() + texte(dokVon('S')) + bild(lager('7a'))", "4,9 | 4,9feld=7a\n\nohne Wahl4,9");
    await gleich("und nur einmal", `entwuerfe().length + frames.A.typstage.klasse.entwuerfe().length`, 0);
  }, `speicher(["7a", "7b"])`);

  await w.faelle("14 falsche Klasse, Neues mitnehmen", 1, async () => {
    await ev(`zug("A", 5); schreib("A", "alt"); zu("A")`);
    await sicher("7a", "5");
    await ev(`ruf("A", "waehle", "7b").then(function () { return ruf("A", "waehle", "7a"); })`);
    await gleich("noch nichts Neues", `kl("A").neues + "" + kl("S").neues`, "falsefalse");
    await ev(`(function () { var s = frames.A.typstage.sprecher.striche(0)[0]; frames.A.typstage.sprecher.malen({ b: "radier", i: s.i }); })();
      zug("A", 7); schreib("A", "alt\\nneu"); zu("A")`);
    await gleich("etwas ist dazugekommen", `kl("A").neues`, true);
    await sicher("7a", "7");
    // Drüben ist kein Platz: dann bleibt alles, wie es ist.
    await ev(`var HEIL = voll("S", ":7b")`);
    await gleich("kein Platz in 7b", `ruf("A", "waehle", "7b", { mit: true })`, '{"fehler":"voll"}', 0);
    await gleich("nichts bewegt", "klassenJetzt() + bilder() + text('S')", "fest:7a | fest:7a7 | 7altneu");
    await ev("HEIL()");
    await gleich("mitgenommen", `ruf("A", "waehle", "7b", { mit: true })`, '{"ok":true}', 0);
    await gleich("7b hat das Neue", "klassenJetzt() + bilder() + texte(dokVon('S'))", "fest:7b | fest:7b7 | 7feld=neu");
    await gleich("7a ist wie vorher", `bild(lager("7a")) + texte(lager("7a"))`, "5feld=alt");
    await gleich("beides gesichert", `bild(lager("7b"))`, "7");
    await ev(`ruf("A", "waehle", "7a")`);
    await gleich("auch auf der Bühne", "klassenJetzt() + bilder() + text('S')", "fest:7a | fest:7a5 | 5alt");
    // Nach einer halben Stunde wird nichts mehr angeboten.
    await ev(`zug("A", 3)`);
    await gleich("wieder etwas Neues", `kl("A").neues`, true);
    for (let i = 1; i <= 4; i++) { await ev(`frames.S.typstage.pruef.wanduhr(Date.now() + ${i} * 9 * 60000)`); await schlaf(1100); }
    await gleich("nach 36 Minuten nicht mehr", `kl("A").neues + kl("A").z`, "falsefest");
  }, IN7A);

  await w.faelle("17 das Deck hat sich geändert", 1, async () => {
    await ev(`zug("A", 5); schreib("A", "bleibt"); zu("A")`);
    await gleich("auf Eins", "bilder()", "5 | 5");
    await ev(`geh("A", 4, 1); zug("A", 6)`);
    await gleich("auf Aufgabe", "bilder()", "5,6 | 5,6");
    await ev(`geh("A", 3, 1); zug("A", 7)`);
    await gleich("auf Drei", "bilder()", "5,6,7 | 5,6,7");
    await sicher("7a", "5,6,7");
    // Der Strich auf Eins bei herangefahrener Kamera.
    const K = `"k":[0.25,0.25,0.5,0.5],`;
    await ev(`localStorage.setItem("typstage:klasse:v1:" + P + ":7a", JSON.stringify(lager("7a"))
      .replace('"an":"folie:f:Eins",', '"an":"folie:f:Eins",${K}'))`);
    const vorher = w.dateien["/deck.html"][1];
    // Eins heißt anders und sein Feld auch, von zwei Aufgaben bleibt eine,
    // und Drei steht jetzt an zweiter Stelle.
    w.dateien["/deck.html"][1] = vorher.replace('data-schluessel="f:Eins"', 'data-schluessel="f:Anfang"')
      .replace('data-schluessel="f:Aufgabe~2"', 'data-schluessel="f:Ende"')
      .replace('data-schluessel="f:Zwei"', 'data-schluessel="#x"').replace('data-schluessel="f:Drei"', 'data-schluessel="f:Zwei"')
      .replace('data-schluessel="#x"', 'data-schluessel="f:Drei"')
      .replace(/data-tb-name="feld"/g, 'data-tb-name="neues"');
    try {
      await beide();
      const offen = `frames.A.typstage.klasse.offen().map(function (o) { return o.id + "/" + (o.titel || o.t) + "/" + (o.striche || 0); }).sort().join()`;
      await gleich("nichts verschwindet", offen, "anzahl:f:Aufgabe/Aufgabe/1,folie:f:Eins/Eins/1,text:feld/bleibt/0");
      await gleich("Drei folgte an die neue Stelle", `frames.S.typstage.sprecher.striche(1).length + "" + frames.S.typstage.sprecher.striche(2).length`, "10");
      await gleich("die Anzahl stimmt so", `ruf("A", "bestaetige", "anzahl:f:Aufgabe")`, '{"ok":true}', 0);
      await gleich("die Striche nach Anfang", `ruf("A", "zuweisen", "folie:f:Eins", "f:Anfang")`, '{"ok":true}', 0);
      await gleich("der Text nach Anfang", `ruf("A", "zuweisen", "text:feld", "f:Anfang")`, '{"ok":true}', 0);
      await gleich("nichts mehr offen", offen, "");
      await gleich("mit seinem Ausschnitt, den Papier braucht", `JSON.stringify(dokVon("S").striche.filter(function (s) {
        return s.an === "folie:f:Anfang"; }).map(function (s) { return s.k; }))`, "[[0.25,0.25,0.5,0.5]]");
      await gleich("und da", `text("S") + frames.S.typstage.sprecher.striche(0).length + frames.A.typstage.sprecher.striche(0).length`, "bleibt11");
      await ev(`frames.S.typstage.klasse.sichernJetzt()`);
      await beide();
      await gleich("auch nach dem Neuladen", offen + " + bilder()", "5,6,7 | 5,6,7");
    } finally { w.dateien["/deck.html"][1] = vorher; }
  }, IN7A);

  await w.faelle("18 sichern und laden", 1, async () => {
    // Von allem etwas, auch was erst spätere Schritte kennen, und Unbekanntes (19).
    const probe = `{"v":1,"art":"typstage-klasse","ep":"cccccc","rev":3,"von":"cccccc","deck":"deck.html","titel":dokVon("S").titel,
      "klasse":{"id":"7a","name":"7a","farbe":"rot"},"format":dokVon("S").format,"morgen":{"a":[1]},
      "folien":{"f:Aufgabe~2":{"titel":"Aufgabe","nr":5,"gleiche":2}},
      "texte":{"mein feld":{"t":"<img src=x onerror=alert(1)>","z":1,"f":0,"r":4,"von":"cccccc","spaeter":5}},
      "striche":[{"i":"cccccc-1","an":"folie:f:Aufgabe~2","f":"#ff0000","w":3.2,"s":1,"k":[0,0,0.5,0.5],"p":[100,100,200,200],"neu":7},
        {"i":"cccccc-2.1","an":"tafel:tafel-cccccc-1","f":"#ff0000","w":3.2,"p":[1,1,5,5]},
        {"i":"cccccc-3","an":"flaeche:f:Aufgabe~2/l1","f":"#ff0000","w":3.2,"p":[1,1,5,5]}],
      "geloescht":["cccccc-9"],
      "luecken":{"f:Aufgabe~2/l1":{"r":3,"von":"cccccc","auf":true,"t":"12"}},
      "tafeln":{"tafel-cccccc-1":{"r":1,"von":"cccccc","nach":"f:Aufgabe~2","nr":1,"grund":"karo","weg":false}},
      "sammlungen":{"wuerfel":{"r":9,"von":"cccccc","phase":"zu","eintraege":{"g:3":{"r":2,"von":"cccccc","nr":5,"g":"3","roh":{"x":"2,50"}}}}},
      "verdraengt":[{"art":"text","name":"feld","t":"zweite Fassung","zeit":"2026-12-22T09:41:00+01:00"}]}`;
    await ev(`var PROBE = ${probe}, GESICHERT = null;
      ["A", "S"].forEach(function (w) { frames[w].URL.createObjectURL = function (b) { GESICHERT = b; return "blob:nichts"; };
        frames[w].HTMLAnchorElement.prototype.click = function () { NAME = this.download; }; });
      var NAME = "";
      // Gleich bis auf das, was sich ändern muss, und ohne die Reihenfolge der Namen.
      function glatt(o) { return JSON.stringify(o, function (k, v) {
        if (["ep", "rev", "stand", "von", "deck", "bis", "zuletzt"].indexOf(k) >= 0) return undefined;
        if (!v || typeof v !== "object" || Array.isArray(v)) return v;
        var a = {}; Object.keys(v).sort().forEach(function (n) { a[n] = v[n]; }); return a; }); }
      function gesichert() { return GESICHERT.text().then(JSON.parse); }`);
    await gleich("laden", `ruf("A", "laden", JSON.stringify(PROBE))`, '{"ok":true,"k":"7a"}', 0);
    await gleich("zu sehen", "texte(dokVon('A'))", "mein feld=<img src=x onerror=alert(1)>");
    await ev(`ruf("A", "sichern")`);
    // Mit der Uhrzeit: Beim zweiten Sichern hängte der Browser sonst „(1)“ an, und
    // der kopierte Befehl nähme die alte Datei.
    await gleich("der Name der Datei", "/^deck – 7a – \\d{4}-\\d\\d-\\d\\d \\d\\d\\.\\d\\d\\.\\d\\d\\.json$/.test(NAME) || NAME", true);
    await gleich("gesichert ist, was geladen wurde", `gesichert().then(function (d) { delete d.verworfen; delete d.folien; var p = JSON.parse(JSON.stringify(PROBE)); delete p.folien;
      return glatt(d) === glatt(p) ? "gleich" : glatt(d); })`, "gleich", 0);
    // 19: ändern, sichern, und das Unbekannte ist noch da.
    await ev(`zug("A", 4)`);
    await gleich("geändert", `dokVon("S").striche.length`, 4);
    await ev(`ruf("S", "sichern")`);
    await gleich("19 Unbekanntes überlebt", `gesichert().then(function (d) { return JSON.stringify([d.morgen, d.klasse.farbe,
      d.striche[0].neu, d.texte["mein feld"].spaeter, d.striche.length]); })`, '[{"a":[1]},"rot",7,5,4]', 0);
    await gleich("auch im Speicher", `JSON.stringify([lager("7a").morgen, lager("7a").striche.length])`, '[{"a":[1]},4]');
    // Über Vorhandenes nur nach Rückfrage, und zurück geht es auch.
    await gleich("es steht schon etwas da", `ruf("A", "laden", JSON.stringify(PROBE)).then(function (t) { return JSON.parse(t).frage; })`, "ersetzen", 0);
    await gleich("solange bleibt es", `dokVon("S").striche.length + kl("S").z`, "4fest", 0);
    await gleich("ersetzen", `(PROBE.striche[0].i = "dddddd-1", ruf("A", "laden", JSON.stringify(PROBE), { ersetzen: 1 }))`, '{"ok":true,"k":"7a"}', 0);
    await gleich("ersetzt", `dokVon("A").striche.length`, 3);
    await gleich("zurückholen", `ruf("A", "zurueck")`, '{"ok":true}', 0);
    await gleich("wieder das Alte", `dokVon("A").striche.length + "" + lager("7a").striche.length`, "44");
    await gleich("und das Geladene ist ein Entwurf", `frames.A.typstage.klasse.entwuerfe().map(function (e) { return e.striche; }).join()`, "3");
    // Was nicht hierher gehört.
    const stand = await ev(`JSON.stringify(localStorage)`);
    for (const [was, text, soll] of [
      ["kaputt", `"{nein"`, '{"fehler":"kaputt"}'], ["fremd", `'{"art":"anderes","v":1}'`, '{"fehler":"kaputt"}'],
      ["neuer", `'{"art":"typstage-klasse","v":2}'`, '{"fehler":"neuer"}'],
      ["zu groß", `new Array(3000005).join("x")`, '{"fehler":"gross"}'],
      ["anderer Titel", `JSON.stringify(Object.assign({}, PROBE, { titel: "Ableitungen" }))`, '{"frage":"titel","titel":"Ableitungen"}']]) {
      await gleich(was, `ruf("A", "laden", ${text})`, soll, 0);
    }
    if (await ev(`JSON.stringify(localStorage)`) !== stand) klage("eine abgelehnte Datei veränderte den Speicher");
    await gleich("böse Namen fallen heraus", `ruf("A", "laden", '{"v":1,"art":"typstage-klasse","klasse":{"id":"../x","name":"8c"},"texte":{"__proto__":{"t":"boese"},"feld":{"t":"gut","r":1}}}')
      .then(function (t) { return t + texte(dokVon("S")) + ({}).t; })`, '{"ok":true,"k":"8c"}feld=gutundefined', 0);
    // Ohne Klasse gesichert wird es ein Entwurf und stört die Klasse nicht.
    await gleich("ohne Klasse", `ruf("A", "laden", '{"v":1,"art":"typstage-klasse","ep":"dddddd","texte":{"feld":{"t":"lose","r":1}}}')
      .then(function (t) { return !!JSON.parse(t).entwurf + kl("S").k + frames.S.typstage.klasse.entwuerfe().length; })`, "true8c2", 0);
  }, `speicher(["7b"], "7b")`);

  await w.faelle("23 bis hier", 1, async () => {
    const bis = `(kl("S").bis || {}).nr + "/" + (kl("A").bis || {}).nr`;
    await schlaf(1800);
    await gleich("am Anfang", bis, "1/1");
    await w.tasten("S", ["ArrowRight"]);
    await gleich("weiter geblättert", bis, "2/2", 5000);
    await ev(`geh("S", 5, 1)`);
    await bleibt("ein Sprung ans Ende zählt nicht", bis, "2/2", 2500);
    await ev(`geh("S", 1, 1)`);
    await bleibt("und zurück auch nicht", bis, "2/2", 2000);
    await ev(`geh("S", 2, 3)`);
    await ev(`taste("A", "b")`);
    await w.tasten("S", ["ArrowRight"]);
    await gleich("auf Folie 3", `ort("S")`, "3.1");
    await bleibt("schwarz zählt nicht", bis, "2/2", 2200);
    await ev(`taste("A", "b")`);
    await gleich("wieder hell", bis, "3/3", 5000);
    await gleich("im Speicher", `lager("7a").bis + " " + lager("7a").zuletzt.f`, "f:Drei f:Drei");
    await gleich("nur bis hier", `ruf("A", "bis", "f:Eins")`, '{"ok":true}', 0);
    await gleich("gesenkt", bis, "1/1");
    await bleibt("und es bleibt dabei", bis, "1/1", 2500);
    await ev(`geh("S", 4, 1)`);
    await gleich("beim Weitergehen zählt es wieder", bis, "4/4", 5000);
    await ev(`frames.S.typstage.klasse.sichernJetzt()`);
    await neu("S");
    await gleich("nach dem Neuladen", bis, "4/4");
  }, IN7A);
}
