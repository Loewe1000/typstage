// pruefe-stift.js — Striche ohne Saum, und die eigene Farbe hinter „+“.
//
// Ein Strich ist seine Farbe und sonst nichts: kein Schatten, keine zweite Linie
// darunter, nirgends. Und die eigene Farbe: ein Knopf mehr, sofort gültig, je Deck
// gemerkt, auch am zweiten Pult, ohne dass die Folie ihre Größe ändert. Getippt
// wird mit echten Zeigern dort, wo die Knöpfe liegen.
//
//   node .github/scripts/pruefe-stift.js [--browser /pfad] [--nur leiste]
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const arg = (n, sonst) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : sonst; };

const deck = (kopf) => `#import "@preview/typstage:0.6.0": *
#set text(lang: "de")
#show: presentation.with(title: [Stift], ${kopf})

== Eins
#speaker-note[Notiz.]
#gap("eins")[a] #gap("zwei")[b] #gap("drei")[c]
#ink-area("fl", height: 5cm)

== Zwei
Text
`;

const HELFER = `
function D(w) { return frames[w || "A"].document; }
function q(s, w) { return D(w).querySelector(s); }
function knopf(n) { return [...D().querySelectorAll("#ts-speaker button,#ts-sp-blatt button")].find(b => b.getClientRects().length && (b.getAttribute("aria-label") || b.textContent).replace(/  \\(.*/, "") === n); }
function mitte(e) { e = typeof e === "string" ? q(e) : e; if (!e) return null; var r = e.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2, t = D().elementFromPoint(x, y);
  return [x, y, r.width, r.height, !!t && (e.contains(t) || t.contains(e))]; }
function tupfen(w) { return [...D(w).querySelectorAll(".ts-sp-leiste .ts-sp-tupf")].filter(t => !t.hidden && !t.disabled)
  .map(t => "#" + frames[w || "A"].getComputedStyle(t.querySelector("i")).backgroundColor.match(/\\d+/g).slice(0, 3).map(z => (+z + 256).toString(16).slice(1)).join("") + (t.getAttribute("aria-pressed") === "true" ? "*" : "")).join(" "); }
function offen() { return !q("#ts-sp-blatt").hidden && q("#ts-sp-blatt").dataset.name === "zeichnen"; }
function leiste() { return [...D().querySelectorAll(".ts-sp-leiste button")].filter(b => b.getClientRects().length).map(b => { var r = b.getBoundingClientRect(); return [r.left, r.top, r.width, r.height].map(Math.round).join(); }).join(" "); }
function gemerkt(w) { return JSON.parse(frames[w || "A"].localStorage.getItem("typstage:stift:/deck.html") || "{}").f || null; }
function striche(w) { return frames[w || "A"].typstage.pruef.klasse().dok.striche; }
function letzte(w) { var l = striche(w); return l.length ? l[l.length - 1].f : null; }
function folie() { var r = q("#ts-stage").getBoundingClientRect(); return [r.width, r.height].map(Math.round).join("x"); }
// Alles, was um einen Strich herum gemalt würde, samt doppelten Linien.
function saum() {
  var aus = [];
  ["S", "A"].forEach(function (w) {
    var l = [...D(w).querySelectorAll("polyline[stroke]")], je = {};
    l.forEach(function (p) {
      for (var e = p; e && e.nodeType === 1; e = e.parentElement) {
        var c = frames[w].getComputedStyle(e), f = c.filter;
        if (/drop-shadow|blur|url/.test(f) || (e === p && c.boxShadow !== "none")) { aus.push(w + ":" + (e.getAttribute("class") || e.id) + " " + f); break; }
      }
      var s = p.ownerSVGElement, k = p.getAttribute("points");
      if ((s.tsDa = s.tsDa || {})[k]) aus.push(w + ": zweite Linie " + p.getAttribute("stroke")); s.tsDa[k] = 1;
    });
    l.forEach(function (p) { delete p.ownerSVGElement.tsDa; });
  });
  return aus.join("; ");
}
function wieviele(s, w) { return D(w).querySelectorAll(s + " polyline").length; }
function farbfeld(f, typ) { var e = q("#ts-sp-blatt input[type=color]"); e.value = f; e.dispatchEvent(new (frames.A.Event)(typ, { bubbles: true })); }
`;
const MEHR = "Zeichnen einstellen";
const FORMEN = [["quer", 1180, 820], ["mit App-Leiste", 1180, 728], ["hoch", 820, 1180], ["MacBook", 1440, 900], ["flach", 844, 390]];

(async () => {
  const klagen = [], NUR = arg("--nur", "");
  // Drei Decks, drei Browser nebeneinander.
  await Promise.all([["theme: \"klar\"", ""], ["theme: \"night\"", "dunkel"],
                             ["speaker-view: (pen: (colors: (red, white)))", "deck"]].map(async ([kopf, nur]) => {
    const w = await weiche({ name: "stift", deck: deck(kopf), helfer: HELFER, browser: arg("--browser"),
      nur: (n) => (nur ? n.startsWith(nur) : !/^(dunkel|deck)/.test(n)) && n.includes(NUR) });
    const { ev, b, gleich, bleibt, faelle, klage } = w;
    const zeiger = (type, x, y, art) => b.ruf("Input.dispatchMouseEvent",
      { type, x, y, button: "left", buttons: type === "mouseReleased" ? 0 : 1, clickCount: 1, pointerType: art || "mouse" });
    const tipp = async (js, art) => {
      await schlaf(420);  // Direkt nach einem Blattwechsel nimmt das Blatt keinen Tipp an.
      const m = await ev(`mitte(${js})`);
      if (!m) { klage("nicht da: " + js); return; }
      if (!m[4]) klage("etwas liegt über " + js);
      if (m[2] < 44 || m[3] < 44) klage(js + " ist nur " + m[2] + " x " + m[3]);
      await zeiger("mousePressed", m[0], m[1], art); await zeiger("mouseReleased", m[0], m[1], art); await schlaf(150);
    };
    const nimm = (n, art) => tipp(`knopf(${JSON.stringify(n)})`, art);
    const strich = async (fx, fy, art) => {
      const r = await ev(`(function () { var r = q("#ts-stage").getBoundingClientRect(); return [r.left, r.top, r.width, r.height]; })()`);
      const x = r[0] + fx * r[2], y = r[1] + fy * r[3];
      await zeiger("mousePressed", x, y, art);
      for (let i = 1; i <= 5; i++) await zeiger("mouseMoved", x + i * 12, y + i * 3, art);
      await zeiger("mouseReleased", x + 60, y + 15, art); await schlaf(200);
    };
    const stelle = async (breite, hoehe) => {
      await b.ruf("Emulation.setDeviceMetricsOverride", { width: 1600, height: 1200, deviceScaleFactor: 1, mobile: false });
      await ev(`frames.A.frameElement.style.cssText = "position:fixed;left:0;top:0;border:0;z-index:9;width:${breite}px;height:${hoehe}px"`);
      await schlaf(400);
    };

    try {
      const saumlos = async () => {
        await stelle(1180, 820);
        await ev(`geh("A", 2, 1)`); await schlaf(400);
        await strich(.3, .85, "pen"); await strich(.3, .55, "pen");
        await gleich("ein Strich auf der Folie, einer auf der Fläche", `wieviele("#ts-ink", "S") + "/" + wieviele(".ts-slide .ts-fltinte", "S")`, "1/1", 2000);
        await gleich("Bühne und Pult", "saum()", "", 0);
        await ev(`geh("A", 1, 1)`); await schlaf(500);
        await gleich("die Vorschau zeigt sie", `wieviele(".ts-mini .ts-tinte") + "/" + wieviele(".ts-mini .ts-fltinte")`, "1/1", 1000);
        await gleich("Vorschau", "saum()", "", 0);
        await ev(`taste("A", "o")`); await schlaf(500);
        await gleich("Übersicht", `wieviele("#ts-overview") > 0 && saum()`, "", 0);
        await ev(`taste("A", "o")`); await ev(`taste("A", "B", { shiftKey: true })`); await schlaf(500);
        await strich(.3, .5, "pen");
        await gleich("Tafel", `wieviele("#ts-ink", "S") === 1 && saum()`, "", 1500);
        await ev(`frames.S.dispatchEvent(new frames.S.Event("beforeprint"))`);
        await gleich("Druck", `wieviele(".ts-drucktinte", "S") === 2 && saum()`, "", 0);
        await ev(`frames.S.dispatchEvent(new frames.S.Event("afterprint"))`);
      };
      await faelle("Striche ohne Saum", 1, saumlos);
      await faelle("dunkel: Striche ohne Saum", 1, saumlos);
      // Weiß auf Weiß: auch auf Papier keine graue Linie darunter.
      await faelle("deck: Weiß auf Weiß ohne Unterlinie", 1, async () => {
        await stelle(1180, 820); await ev(`geh("A", 2, 1)`); await schlaf(400); await ev(`frames.A.typstage.sprecher.farbe(1)`);
        await strich(.3, .85, "pen"); await strich(.3, .55, "pen");
        await gleich("weiß", `letzte("S")`, "#ffffff", 1500);
        await ev(`frames.S.dispatchEvent(new frames.S.Event("beforeprint"))`);
        await gleich("Druck", `wieviele(".ts-drucktinte", "S") + "/" + wieviele(".ts-slide .ts-fltinte", "S") + saum()`, "1/1", 0);
      });

      for (const [form, breite, hoehe] of FORMEN) await faelle("leiste " + form, 1, async () => {
        await stelle(breite, hoehe);
        await ev(`geh("A", 2, 1)`); await schlaf(400);
        const vorher = await ev("folie()"), knoepfeVor = await ev("leiste()");
        await gleich("vier Farben", "tupfen()", "#1c1d20* #e5482d #1b63c4 #1f8a4c", 500);
        await nimm(MEHR, "pen"); await gleich("der Knopf öffnet das Blatt", "offen()", true, 500);
        await gleich("und liegt im Fenster", `(function () { var r = q("#ts-sp-blatt").getBoundingClientRect(), k = q(".ts-sp-leiste").getBoundingClientRect(); return r.left >= 0 && r.right <= ${breite} && r.top >= 0 && r.bottom <= k.top; })()`, true, 0);
        await gleich("ohne „entfernen“", `knopf("Eigene Farbe entfernen").disabled`, true, 0);
        await nimm("Türkis", "pen");
        await gleich("ein Tipp schließt und wählt", `[offen(), tupfen()].join()`, "false,#1c1d20 #e5482d #1b63c4 #0b7f88*", 500);
        await gleich("und malt nichts", `striche().length`, 0, 0);
        await gleich("die Folie bleibt, wie groß sie war", "folie()", vorher, 500);
        await strich(.3, .85, "pen"); await gleich("im Saal in dieser Farbe", `letzte("S")`, "#0b7f88", 1500);
        await gleich("drei Lücken und eine eigene Farbe: kein Knopf rückt", "leiste()", knoepfeVor, 500);
        await gleich("nichts ragt aus der Leiste", `(function () { var e = q(".ts-sp-leiste"); return e.scrollWidth <= e.clientWidth && e.scrollHeight <= e.clientHeight; })()`, true, 0);
        const knoepfe = await ev(`[...D().querySelectorAll(".ts-sp-leiste button")].filter(b => b.getClientRects().length).map(b => { var m = mitte(b); return m[4] && m[2] >= 44 && m[3] >= 44 ? "" : b.textContent + b.title; }).join("")`);
        if (knoepfe) klage("zu klein oder verdeckt: " + knoepfe);
        await ev(`taste("A", "c")`); await gleich("c nach der eigenen wieder die erste", `tupfen().indexOf("*")`, 7, 500);
        for (let i = 0; i < 3; i++) await ev(`taste("A", "c")`);
        await gleich("c läuft über sie", "tupfen()", "#1c1d20 #e5482d #1b63c4 #0b7f88*", 500);
        // Wer daneben schreibt, schreibt, und das Blatt bleibt. Flach liegt es auf der Folie.
        await nimm(MEHR); if (form !== "flach") await strich(.3, .9, "pen");
        await gleich("ein Strich neben dem Blatt steht da", `[offen(), striche().length].join()`, form === "flach" ? "true,1" : "true,2", 1000);
        await nimm("Eigene Farbe entfernen");
        await gleich("entfernt", `[offen(), tupfen(), gemerkt()].join()`, "true,#1c1d20 #e5482d #1b63c4 #1f8a4c*,", 500);
        await gleich("der Strich behält seine Farbe", `letzte("S")`, "#0b7f88", 0);
      });

      // Mit der Tastatur: Der Fokus geht in die Auswahl und danach zurück auf „+“.
      await faelle("Tastatur in der Auswahl", 1, async () => {
        await stelle(1180, 820); await ev(`geh("A", 2, 1)`); await schlaf(400);
        await ev(`knopf("${MEHR}").focus()`);
        for (const type of ["keyDown", "keyUp"]) await b.ruf("Input.dispatchKeyEvent", { type, key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, text: type === "keyDown" ? "\r" : undefined });
        await gleich("auf der ersten Wahl", `offen() && D().activeElement === q("#ts-sp-blatt .ts-sp-werkreihe button")`, true, 500);
        await ev(`D().activeElement.dispatchEvent(new (frames.A.KeyboardEvent)("keydown", { key: "Escape", bubbles: true, cancelable: true }))`);
        await gleich("zurück auf dem Knopf", `offen() + (D().activeElement.getAttribute("aria-label") || "")`, `false${MEHR}`, 500);
        await nimm(MEHR); await gleich("mit dem Finger bleibt er, wo er war", `offen() + "" + q("#ts-sp-blatt").contains(D().activeElement)`, "truefalse", 500);
      });

      await faelle("eigene mischen", 1, async () => {
        await stelle(1180, 820); await ev(`geh("A", 3, 1)`); await schlaf(300);
        await nimm(MEHR);
        await gleich("das Farbfeld liegt über seiner Zeile", `(function () { var m = mitte(q("#ts-sp-blatt input[type=color]").parentNode); return D().elementFromPoint(m[0], m[1]).type; })()`, "color", 500);
        // Unterwegs meldet der Farbwähler jede Farbe. Der Knopf muss dabei stehen bleiben.
        await ev(`farbfeld("#aa0000", "input")`); await ev(`farbfeld("#aa3300", "input")`);
        await gleich("gilt schon unterwegs", `[offen(), tupfen()].join()`, "true,#1c1d20 #e5482d #1b63c4 #aa3300*", 500);
        await gleich("gemerkt ist noch nichts", "gemerkt()", null, 0);
        await ev(`farbfeld("#aa3300", "change")`);
        await gleich("jetzt schon", `[offen(), gemerkt()].join()`, "true,#aa3300", 500);
        // Die Tasten gehören weiter dem Vortrag, obwohl das Farbfeld den Fokus hat.
        await ev(`q("#ts-sp-blatt input[type=color]").focus()`);
        await ev(`q("#ts-sp-blatt input[type=color]").dispatchEvent(new frames.A.KeyboardEvent("keydown", { key: "ArrowLeft", bubbles: true, cancelable: true }))`);
        await gleich("← blättert, das Blatt bleibt", `[ort("S"), offen()].join()`, "2.1,true", 1500);
        await ev(`farbfeld("#335500", "input")`); await ev(`taste("A", "Escape")`);
        await gleich("Esc mitten in der Wahl behält sie", `[offen(), gemerkt(), !!q("#ts-overview").dataset.on].join()`, "false,#335500,false", 500);
        await nimm(MEHR); await ev(`farbfeld("#fefefe", "change")`);
        await gleich("Weiß auf Weiß sagt es", `q("#ts-hint").dataset.on ? q("#ts-hint").textContent : ""`, "auf dieser Folie kaum zu sehen", 500);
        await ev(`taste("A", "Escape")`); await ev(`taste("A", "m")`);
        await gleich("im Zeigermodus leuchtet keine Farbe", `tupfen().indexOf("*")`, -1, 500);
      });

      await faelle("gemerkt, auch am zweiten Pult", 2, async () => {
        await stelle(1180, 820);
        await nimm(MEHR); await nimm("Violett");
        const soll = "#1c1d20 #e5482d #1b63c4 #7a3cc2", ohne = "#1c1d20 #e5482d #1b63c4 #1f8a4c";
        await gleich("das zweite Pult hat sie, mit seiner Wahl", `tupfen("B")`, soll.replace(" ", "* "), 2500);
        // Auf dem iPad ist der Speicher ein eigener: Maßgeblich ist, was die Bühne sagt.
        await ev(`localStorage.setItem("typstage:stift:/deck.html", '{"f":"#123456","t":9e15}')`);
        await w.neu("B"); await gleich("ein frisches Pult richtet sich nach der Bühne", `tupfen("B").replace("*", "")`, soll, 2500);
        await ev(`localStorage.removeItem("typstage:stift:/deck.html")`);
        await w.neu("S"); await gleich("eine leere Bühne fragt die Pulte", `[gemerkt("S"), tupfen("B").replace("*", "")].join()`, "#7a3cc2," + soll, 3000);
        await w.neu("A"); await gleich("nach dem Neuladen", `tupfen().replace("*", "")`, soll, 2500);
        await nimm(MEHR); await nimm("Eigene Farbe entfernen");
        await gleich("am anderen auch weg", `[tupfen("B").replace("*", ""), gemerkt("S")].join()`, ohne + ",", 2500);
        await bleibt("und bleibt weg", `tupfen("B").replace("*", "")`, ohne, 1500);
      });

      await faelle("dunkel: dieselbe Farbe, heller", 1, async () => {
        await stelle(1180, 820); await ev(`geh("A", 2, 1)`); await schlaf(300);
        await nimm(MEHR); await gleich("Gelb statt Braun", `!!knopf("Gelb") && !knopf("Braun")`, true, 0); await nimm("Orange");
        await gleich("hell auf Dunkel", "tupfen()", "#ffffff #ff8272 #74b4ff #ffb347*", 500);
        await strich(.3, .85, "pen"); await gleich("im Saal", `letzte("S")`, "#ffb347", 1500);
        await ev(`taste("A", "B", { shiftKey: true })`);
        const auf = await ev(`q("#ts-tafel").dataset.papier`);
        if (/^#f/i.test(auf)) await gleich("auf der hellen Tafel dunkler", `tupfen().split(" ").pop()`, "#c96a00*", 800);
      });
      await faelle("deck: feste Farben bleiben", 1, async () => {
        await stelle(1180, 820);
        await gleich("die des Decks", `tupfen().replace("*", "")`, "#ff4136 #ffffff", 500);
        await nimm(MEHR); await nimm("Violett");
        await gleich("und dahinter die eigene", "tupfen()", "#ff4136 #ffffff #7a3cc2*", 500);
      });
      klagen.push(...w.klagen);
    } finally { await w.ende(); }
  }));
  urteil("Stift", klagen, "Striche ohne Saum, die eigene Farbe gilt, bleibt und geht wieder");
})().catch((e) => { console.error(e); process.exit(1); });
