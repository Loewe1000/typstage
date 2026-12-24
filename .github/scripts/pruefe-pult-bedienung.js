// pruefe-pult-bedienung.js — das Pult mit der Hand bedient.
//
// Eine Bühne, ein Pult, verbunden wie in der App. Getippt und gezogen wird mit
// echten Zeigern an den Stellen, an denen die Knöpfe wirklich liegen; ein Knopf,
// den etwas überdeckt, fällt so auf. Quer und hoch, wie das iPad in der Hand liegt.
//
//   node .github/scripts/pruefe-pult-bedienung.js [--browser /pfad] [--nur mehr]
//
// Gebraucht: node 22, typst, Chrome.
const { weiche, urteil, WURZEL, schlaf } = require("./decklauf/weiche.js");
const fs = require("fs"), path = require("path");
const arg = (n) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : null; };

const deck = (sprache) => `#import "@preview/typstage:0.6.0": *
#set text(lang: "${sprache}")
#show: presentation.with(title: [Bedienung])

== Eins
#speaker-note[
  / 1: Zeile eins
  / 2: Zeile zwei
  / 3: Zeile drei
]
#anim[a] #anim[b] #anim[c]
#solution[
  / 1: GEHEIM eins
  / 2: GEHEIM zwei
  / 3: GEHEIM drei
]

== Zwei
#speaker-note[Das Feld.]
#textbox("feld", height: 4cm, solution: [GEHEIM feld])

== Drei
#class-clock(5)
#speaker-note[Die Uhr.]
#textbox("daneben", height: 3cm)

== Vier
#video("film.mp4", width: 200pt, height: 120pt)
#speaker-note[Der Film.]
`;

const HELFER = `
function q(s) { return frames.A.document.querySelector(s); }
function alle(s) { return [...frames.A.document.querySelectorAll(s)]; }
function da(s) { var e = q(s); return !!e && e.getClientRects().length > 0; }
// Mitte, Maße und ob die Mitte wirklich getroffen würde.
function mitte(s) {
  var e = typeof s === "string" ? q(s) : s; if (!e || !e.getClientRects().length) return null;
  var r = e.getBoundingClientRect(), t = frames.A.document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
  return [r.left + r.width / 2, r.top + r.height / 2, r.width, r.height, !!t && (e.contains(t) || t.contains(e))];
}
function offen() { return da(".ts-sp-loesung") && /GEHEIM/.test(q(".ts-sp-loesung").textContent); }
function saal() { return frames.S.document.documentElement; }
function dunkel() { return !!saal().dataset.tsSchwarz; }
function striche(w) { var t = frames[w].typstage; return t.sprecher.striche(t.pruef.stand().folie).length; }
function lage() { return frames.A.document.documentElement.dataset.tsSaal || "normal"; }
function mehrpunkt(t) { return alle(".ts-sp-mehrpunkt").find(k => k.textContent.indexOf(t) === 0); }
function kasten(s) { var r = q(s).getBoundingClientRect(); return { l: r.left, t: r.top, r: r.right, b: r.bottom }; }
function deckt(a, b) { a = kasten(a); b = kasten(b); return a.l < b.r - 1 && b.l < a.r - 1 && a.t < b.b - 1 && b.t < a.b - 1; }
`;
const FORMEN = [["quer", 1180, 820], ["hoch", 820, 1180]];

async function laeufe(sprache, nur, klagen) {
  const film = fs.readFileSync(path.join(WURZEL, "examples", "demo.mp4"));
  const w = await weiche({ name: "bedienung", deck: deck(sprache), helfer: HELFER, dateien: { "/film.mp4": ["video/mp4", film] },
    browser: arg("--browser") || undefined, nur });
  const { ev, b, gleich, bleibt, klage } = w;
  const stelle = async (breite, hoehe) => {
    await b.ruf("Emulation.setDeviceMetricsOverride", { width: 1600, height: 1200, deviceScaleFactor: 1, mobile: false });
    await ev(`frames.A.frameElement.style.cssText = "position:fixed;left:0;top:0;border:0;z-index:9;width:${breite}px;height:${hoehe}px"`);
    await schlaf(350);
  };
  const zeiger = (type, x, y, art) => b.ruf("Input.dispatchMouseEvent",
    { type, x, y, button: "left", buttons: type === "mouseReleased" ? 0 : 1, clickCount: 1, pointerType: art || "mouse" });
  const tippAuf = async (x, y, art) => { await zeiger("mousePressed", x, y, art); await zeiger("mouseReleased", x, y, art); await schlaf(120); };
  const tipp = async (s, art) => {
    const m = await ev(`mitte(${s.startsWith("mehrpunkt") ? s : JSON.stringify(s)})`);
    if (!m) { klage("kein sichtbarer Knopf " + s); return; }
    if (!m[4]) klage("etwas liegt über " + s);
    await tippAuf(m[0], m[1], art);
  };
  const zug = async (von, bis, art) => {
    await zeiger("mousePressed", ...von, art);
    for (let i = 1; i <= 6; i++) await zeiger("mouseMoved", von[0] + (bis[0] - von[0]) * i / 6, von[1] + (bis[1] - von[1]) * i / 6, art);
    await zeiger("mouseReleased", ...bis, art); await schlaf(200);
  };
  const STIFT = '.ts-sp-wz[data-wz="stift"]', WEITER = ".ts-sp-weiter", LOESUNG = ".ts-sp-lsgknopf";
  const stiftAn = async (an) => { if (await ev(`q('${STIFT}').dataset.an === "1"`) !== an) await tipp(STIFT); };
  // Quer über die freie Mitte der Folie.
  const strich = async (art) => { const m = await ev(`mitte("#ts-stage")`); await zug([m[0] - 60, m[1] + 60], [m[0] + 60, m[1] + 90], art); };

  try {
    if (sprache === "de") for (const [form, breite, hoehe] of FORMEN) {
      await w.faelle(form + ": Lösung", 1, async () => {
        await stelle(breite, hoehe);
        await ev(`geh("A", 2, 2)`); await schlaf(300);
        await tipp(LOESUNG); await gleich("Lösung auf", "offen()", true, 500);
        await gleich("Beamer und Pultfolie ohne Lösung", `["S", "A"].some(f => /GEHEIM/.test(frames[f].document.querySelector("#ts-stage").textContent))`, false, 0);
        await tipp(WEITER); await gleich("ein Schritt weiter", `ort("S")`, "2.3", 1500);
        await gleich("ein Schritt lässt offen", "offen()", true, 0);
        await gleich("die Zeile zum Schritt", `/Zeile drei/.test(q(".ts-nz-jetzt").textContent)`, true, 500);
        await tipp(LOESUNG); await gleich("dieselbe Stelle deckt zu", "offen()", false, 500);
        await tipp(LOESUNG); await ev(`geh("A", 2, 4)`); await tipp(WEITER);
        await gleich("Folienwechsel", `ort("S")`, "3.1", 1500); await gleich("deckt zu", "offen()", false, 500);
        await ev(`geh("A", 2, 2)`); await schlaf(300);
        await ev(`taste("A", "S", { shiftKey: true })`); await gleich("⇧S", "offen()", true, 500);
        await ev(`taste("A", ".")`); await gleich("Punkt schaltet schwarz", "dunkel()", true, 800);
        await ev(`taste("A", "Escape")`); await gleich("Esc nimmt erst die Lösung", `[offen(), lage()].join()`, "false,schwarz", 500);
        // Aufräumen am Pult zeigt der Klasse nichts: Schwarz und Eingefroren bleiben.
        await ev(`taste("A", "Escape")`); await bleibt("und lässt das Schwarz", "dunkel()", true, 600);
        await ev(`taste("A", "b"); taste("A", "e")`); await gleich("eingefroren", "lage()", "eis", 500);
        await ev(`taste("A", "Escape")`); await bleibt("auch das bleibt", "lage()", "eis", 500); await ev(`taste("A", "e")`);
        await gleich("und nie die Übersicht", `!!q("#ts-overview").dataset.on`, false, 0);
      });

      await w.faelle(form + ": Textfeld und Stift", 1, async () => {
        await stelle(breite, hoehe);
        await ev(`geh("A", 3, 1)`); await schlaf(500); await stiftAn(true);
        const f = await ev(`mitte("#ts-stage .ts-textbox")`), offenes = `!!q("#ts-stage .ts-textbox[data-offen]")`;
        await zug([f[0] - 80, f[1]], [f[0] + 80, f[1] + 20], "pen");
        await gleich("der Strich auf dem Feld", `striche("A")`, 1, 500); await gleich("im Saal", `striche("S")`, 1, 1500);
        await gleich("öffnet das Feld nicht", offenes, false, 0);
        // Auf einem beschriebenen Feld ist der Tupfer ein i-Punkt, siehe `pruefe-flaeche.js`.
        await tippAuf(f[0], f[1], "pen"); await gleich("ein Tupfer auf dem Geschriebenen", offenes + `+ "/" + striche("A")`, "false/2", 500);
        await ev(`taste("A", "x")`); await schlaf(1600);
        await tippAuf(f[0], f[1], "pen"); await gleich("ein Tipp öffnet es trotz Stift", offenes, true, 500);
        await gleich("und malt nicht", `striche("A")`, 0, 0);
        await gleich("im Kopf steht Fertig", `da(".ts-sp-fertig")`, true, 500);
        await tipp(".ts-sp-fertig"); await gleich("Fertig schließt", offenes + ` || da(".ts-sp-fertig")`, false, 500);
        // Wer einmal mit dem Pencil geschrieben hat, dessen Handballen malt nicht mehr, außer er will es.
        const finger = async (dy) => {
          const m = await ev(`mitte("#ts-stage")`), p = (x) => [{ x, y: m[1] + dy, id: 1 }];
          await b.ruf("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: p(m[0] - 60) });
          for (let i = 1; i <= 5; i++) await b.ruf("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: p(m[0] - 60 + i * 24) });
          await b.ruf("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
          await schlaf(200);
        };
        await ev(`geh("A", 2, 1)`); await strich("pen"); await finger(120); await bleibt("der Finger nach dem Pencil", `striche("A")`, 1, 200);
        await tipp(".ts-sp-wz:last-child"); await tipp(`mehrpunkt("Finger malt")`); await finger(120);
        await gleich("und mit „Finger malt“", `striche("A")`, 2, 500);
      });

      // „Fertig“ mit dem Finger: Danach rückt der Kopf um, und der Klick darf nicht
      // treffen, was dann dort steht.
      await w.faelle(form + ": Fertig mit dem Finger", 1, async () => {
        await stelle(breite, hoehe);
        const finger = async (x, y) => {
          await b.ruf("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y, id: 1 }] }); await schlaf(40);
          await b.ruf("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }); await schlaf(400);
        };
        await stiftAn(false);
        for (const folie of [3, 4]) for (const schwarz of [false, true]) for (const teil of [0.15, 0.5, 0.85]) {
          await ev(`geh("A", ${folie}, 1)`); await schlaf(400);
          const wo = "Folie " + folie + ", " + (schwarz ? "schwarz" : "hell") + ", bei " + teil + ": ";
          if (await ev("dunkel()") !== schwarz) await ev(`taste("A", "b")`);
          const f = await ev(`mitte("#ts-stage .ts-textbox[data-bedienbar]")`); await finger(f[0], f[1]);
          await gleich(wo + "offen", `da(".ts-sp-fertig")`, true, 500);
          const k = await ev(`mitte(".ts-sp-fertig")`); await finger(k[0] + (teil - 0.5) * k[2], k[1]);
          await gleich(wo + "zu", `da(".ts-sp-fertig") || !!q("#ts-stage .ts-textbox[data-offen]")`, false, 500);
          await gleich(wo + "keine Uhr gestartet, Saal", `[frames.S.document.querySelectorAll("#ts-clock").length && frames.S.document.querySelector("#ts-clock").getClientRects().length > 0, dunkel()].join()`,
            [await ev(`frames.S.document.querySelectorAll("#ts-clock").length`) ? false : 0, schwarz].join(), 600);
        }
        await ev(`taste("A", "b")`);
        // Die Knöpfe des Felds stehen am Pult im Kopf und halten es offen.
        const f = await ev(`mitte("#ts-stage .ts-textbox[data-bedienbar]")`); await finger(f[0], f[1]);
        await b.ruf("Input.insertText", { text: "Wort" });
        const z = await ev(`frames.A.getComputedStyle(q("#ts-stage .ts-tb-feld")).fontSize`);
        await tipp(".ts-sp-kopf .ts-tb-leiste button:nth-child(2)");
        await gleich("A+ vergrößert, das Feld bleibt offen", `!!q("#ts-stage .ts-tb-feld") && frames.A.getComputedStyle(q("#ts-stage .ts-tb-feld")).fontSize !== "${z}"`, true, 500);
        await gleich("ein Fertig, nicht zwei", `alle("button").filter(k => k.offsetParent && k.textContent.trim() === "Fertig").length`, 1, 0);
      });

      await w.faelle(form + ": Mehr unter der Folie", 1, async () => {
        await stelle(breite, hoehe);
        await ev(`frames.A.typstage.pult.notizOrt("below"); geh("A", 2, 1)`); await schlaf(400);
        await tipp(".ts-sp-wz:last-child");
        await gleich("Mehr über der Folie", `deckt(".ts-sp-mehr", "#ts-stage")`, false, 300);
        await gleich("jeder Eintrag 44 hoch, keiner gekürzt", `alle(".ts-sp-mehrpunkt").filter(k => k.offsetHeight < 44 || k.querySelector("span").scrollWidth > k.querySelector("span").clientWidth + 1).map(k => k.textContent).join()`, "", 0);
        await ev(`mehrpunkt("Alle Tasten").scrollIntoView()`);
        await tipp(`mehrpunkt("Alle Tasten")`); await gleich("auch der letzte ist zu erreichen", `da(".ts-sp-tafel")`, true, 300);
      });

      await w.faelle(form + ": Leiste und Zurückholen", 1, async () => {
        await stelle(breite, hoehe);
        await ev(`geh("A", 2, 1)`); await schlaf(300);
        await stiftAn(false); await gleich("ohne Stift keine Farben", `da(".ts-sp-palette")`, false, 0);
        await tipp(STIFT); await gleich("mit Stift schon", `alle(".ts-sp-palette button").filter(k => k.offsetParent).length`, 7, 300);   // vier Farben, „+“, Radierer, Strich weg
        await tipp('.ts-sp-tat[data-wz="radier"]');
        await gleich("beim Radieren bleibt der Stift gewählt", `[q('${STIFT}').dataset.an, q('.ts-sp-tat[data-wz="radier"]').dataset.an].join()`, "1,1", 0);
        await tipp(".ts-sp-tupf:nth-child(3)"); await gleich("eine Farbe nimmt ihn zurück", `q('.ts-sp-tat[data-wz="radier"]').dataset.an`, "0", 0);
        await strich(); await gleich("gemalt", `striche("S")`, 1, 1500);
        const leeren = async () => { await tipp(".ts-sp-wz:last-child"); await tipp(`mehrpunkt("Zeichnung leeren")`); await gleich("geleert", `striche("S")`, 0, 1500); };
        const notiz = await ev(`JSON.stringify(kasten(".ts-sp-notizkasten"))`);
        await leeren();
        await gleich("die Notiz springt dabei nicht", `JSON.stringify(kasten(".ts-sp-notizkasten"))`, notiz, 0);
        await tipp('[data-objekt="zurueck"] button'); await gleich("zurückgeholt", `striche("S")`, 1, 1500);
        await gleich("der Knopf geht", `da('[data-objekt="zurueck"]')`, false, 0);
        // Wer nach dem Leeren schon wieder malt, bekommt das Alte dazu.
        await leeren(); await strich(); await gleich("neu gemalt", `striche("S")`, 1, 1500);
        await tipp('[data-objekt="zurueck"] button'); await gleich("das Alte zum Neuen", `[striche("A"), striche("S")].join()`, "2,2", 1500);
        await leeren(); await tipp(WEITER); await gleich("ein Schritt lässt ihn stehen", `da('[data-objekt="zurueck"]')`, true, 0);
        await ev(`geh("A", 3, 1)`); await gleich("eine andere Folie nicht", `da('[data-objekt="zurueck"]')`, false, 500);
        await ev(`geh("A", 2, 2)`); await ev(`taste("A", "z")`); await gleich("z holt auch danach zurück", `striche("S")`, 2, 1500);
        await ev(`geh("A", 2, 1); taste("A", "ArrowRight"); taste("A", "r")`);
        await gleich("r setzt zurück", "frames.A.typstage.sprecher.zeit() === 0", true, 500);
        await tipp('[data-objekt="zurueck"] button'); await gleich("und ist zurückzuholen", "frames.A.typstage.sprecher.zeit() > 0", true, 500);
        await ev(`taste("A", "r")`); await schlaf(8300); await gleich("nach acht Sekunden ist er fort", `da('[data-objekt="zurueck"]')`, false, 500);
      });

      await w.faelle(form + ": Kopf und Uhr", 1, async () => {
        await stelle(breite, hoehe);
        const saalwort = `q(".ts-sp-saal").textContent`, frei = `!q(".ts-sp-saal").hasAttribute("data-an")`;
        await gleich("still, solange alles stimmt", frei, true, 1000);
        await gleich("die Lage in Worten", saalwort, form === "quer" ? "Beamer zeigt diese Folie" : "Beamer an", 0);
        await gleich("Ort", `q(".ts-sp-ort").textContent`, "Folie 1/5", 0);
        await ev(`geh("A", 2, 2)`); await gleich("Ort mit Schritt", `q(".ts-sp-ort").textContent`, "Folie 2/5 · Schritt 2/4", 500);
        await tipp(".ts-sp-schwarz"); await gleich("Schwarz", "dunkel()", true, 800);
        await gleich("der Kopf sagt es", saalwort, "Beamer ist schwarz · tippen zum Zeigen", 0);
        await tipp(".ts-sp-saal"); await gleich("ein Tipp darauf zeigt wieder", "dunkel()", false, 800);
        await ev(`taste("A", "e")`); await gleich("eingefroren", saalwort, "Beamer eingefroren · tippen zum Lösen", 500);
        await tipp(WEITER); await bleibt("der Beamer bleibt stehen", `ort("S")`, "2.2", 700);
        await tipp(".ts-sp-saal"); await gleich("gelöst zieht er nach", `ort("S")`, "2.3", 1500);
        await gleich("ohne Uhr steht keine da", `da(".ts-sp-uhrkachel")`, false, 0);
        await ev(`geh("A", 4, 1)`); await gleich("eine geplante bietet sich an", `da(".ts-sp-uhrplan") && q(".ts-sp-uhrplan").textContent`, "5 min starten", 500);
        await tipp(".ts-sp-uhrplan"); await gleich("sie läuft", `/^[45]:/.test(q(".ts-sp-uhrkachel .ts-sp-gross").textContent.trim())`, true, 1500);
        await gleich("noch ohne Knöpfe", `da(".ts-sp-uhrauf") || da(".ts-sp-uhrplan")`, false, 0);
        await tipp(".ts-sp-uhrkachel .ts-sp-gross"); await gleich("ein Tipp zeigt zwei", `alle(".ts-sp-uhrauf button").filter(k => k.offsetParent).length`, 2, 300);
        await tipp(".ts-sp-uhrauf button:first-child"); await gleich("eine Minute mehr", `/^[56]:/.test(q(".ts-sp-uhrkachel .ts-sp-gross").textContent.trim())`, true, 500);
        await gleich("im Saal auch", `!!frames.S.document.querySelector("#ts-clock").getClientRects().length`, true, 500);
        if (!await ev(`da(".ts-sp-uhrauf")`)) await tipp(".ts-sp-uhrkachel .ts-sp-gross");
        // Eine neue Zeit stellen lässt die laufende stehen, bis sie bestätigt ist.
        const wand = `!!frames.S.document.querySelector("#ts-clock").getClientRects().length`;
        const stellen = async () => { await tipp(".ts-sp-wz:last-child"); await tipp(`mehrpunkt("Klassenuhr stellen")`); await gleich("das Feld ist offen", `da(".ts-sp-uhrfeld") && frames.A.document.activeElement === q(".ts-sp-uhrfeld")`, true, 500); };
        await stellen(); await bleibt("die Uhr im Saal läuft weiter", wand, true, 500);
        await ev(`q(".ts-sp-uhrfeld").dispatchEvent(new frames.A.KeyboardEvent("keydown", { key: "Escape", bubbles: true, cancelable: true }))`);
        await gleich("Esc lässt sie laufen", `/^[56]:/.test(q(".ts-sp-uhrkachel .ts-sp-gross").textContent.trim()) && da(".ts-sp-uhrkachel .ts-sp-gross") && ${wand}`, true, 500);
        await stellen(); await ev(`q(".ts-sp-uhrfeld").value = "9"; q(".ts-sp-uhrfeld").dispatchEvent(new frames.A.KeyboardEvent("keydown", { key: "Enter", bubbles: true, cancelable: true }))`);
        await gleich("Enter stellt sie neu", `/^[89]:/.test(q(".ts-sp-uhrkachel .ts-sp-gross").textContent.trim()) && ${wand}`, true, 800);
        await gleich("das Schirmzeichen liegt frei", `(function () { var r = q(".ts-sp-uhrkachel > .ts-sp-zeichen").getBoundingClientRect();
          q(".ts-sp-uhrkachel > .ts-sp-zeichen").style.pointerEvents = "auto";
          return frames.A.document.elementFromPoint(r.right - 3, r.top + r.height / 2).closest(".ts-sp-zeichen") !== null; })()`, true, 0);
        if (!await ev(`da(".ts-sp-uhrauf")`)) await tipp(".ts-sp-uhrkachel .ts-sp-gross");
        await tipp(".ts-sp-uhrauf button:last-child"); await gleich("beendet", `da(".ts-sp-uhrkachel .ts-sp-gross")`, false, 800);
        // Über die Weiche der App lässt sich drüben kein Fenster öffnen.
        await ev(`leitung("S", false); frames.S.frameElement.remove()`);
        await gleich("abgerissen: das Wort ohne Aufforderung", saalwort + ` + q(".ts-sp-saal").disabled`, "Keine Verbindung zum Beamertrue", 8000);
      });

      await w.faelle(form + ": Mehr und Tasten", 1, async () => {
        await stelle(breite, hoehe);
        const MEHR = ".ts-sp-wz:last-child";
        await ev(`geh("A", 2, 1)`); await schlaf(300);
        await tipp(MEHR);
        await gleich("Einträge ohne Zeichen", `alle(".ts-sp-mehrpunkt").filter(k => !k.firstChild.matches("svg")).length`, 0, 300);
        await gleich("Einträge", `alle(".ts-sp-mehrpunkt").length >= 9`, true, 0);
        await gleich("Mehr über der Folie", `deckt(".ts-sp-mehr", "#ts-stage")`, false, 0);
        await gleich("Medien ohne Medien", `!!mehrpunkt("Medien")`, false, 0);
        await gleich("ein Schalter zeigt seinen Stand", `mehrpunkt("Finger malt").getAttribute("aria-checked")`, "true", 0);
        const f = await ev(`mitte("#ts-stage")`); await stiftAn(false); if (!await ev(`da(".ts-sp-mehr")`)) await tipp(MEHR);
        await tippAuf(f[0], f[1]); await gleich("ein Tipp daneben schließt", `da(".ts-sp-mehr")`, false, 300);
        await ev(`geh("A", 5, 1)`); await schlaf(600);
        await gleich("der Regler im Objektplatz", `da(".ts-sp-objekt .ts-sp-medien input")`, true, 500);
        await ev(`taste("A", ",")`); await gleich("Fokus im Menü", `!!frames.A.document.activeElement.closest(".ts-sp-mehr")`, true, 300);
        const steht = await ev(`frames.S.document.querySelector("video").paused`);
        await tipp(`mehrpunkt("Medien")`); await gleich("der Film im Saal gehorcht", `frames.S.document.querySelector("video").paused`, !steht, 2000);
        await ev(`taste("A", "k"); geh("A", 2, 1)`); await schlaf(300);
        await ev(`taste("A", "?")`); await gleich("die Tastentafel", `da(".ts-sp-tafel")`, true, 300);
        await gleich("gegliedert", `alle(".ts-sp-tafel h4").length >= 4 && alle(".ts-sp-tafelzeile").length >= 25`, true, 0);
        await ev(`taste("A", "ArrowRight")`); await gleich("sie bleibt beim Blättern", `ort("S") + da(".ts-sp-tafel")`, "2.2true", 1500);
        await tipp(".ts-sp-tafel button"); await gleich("und geht mit Schließen", `da(".ts-sp-tafel")`, false, 300);
        // Eine Leertaste auf einem Knopf drückt den Knopf und blättert nicht.
        await ev(`q('${STIFT}').focus()`); await ev(`taste.call(null, "A", "x")`);
        await b.ruf("Input.dispatchKeyEvent", { type: "keyDown", key: " ", code: "Space", text: " ", windowsVirtualKeyCode: 32 });
        await b.ruf("Input.dispatchKeyEvent", { type: "keyUp", key: " ", code: "Space", windowsVirtualKeyCode: 32 });
        await bleibt("Leertaste auf einem Knopf", `ort("A")`, "2.2", 500);
        for (const k of [LOESUNG, '[data-um="2"]', ".ts-sp-grossknopf", '.ts-sp-notizknopf[aria-label*="zudecken"]', ".ts-sp-decke .ts-sp-kn"]) {
          await ev(`q(${JSON.stringify(k)}).focus()`);
          await gleich("der Fokus auf " + k, `frames.A.document.activeElement === q(${JSON.stringify(k)})`, true, 0);
          await b.ruf("Input.dispatchKeyEvent", { type: "keyDown", key: " ", code: "Space", text: " ", windowsVirtualKeyCode: 32 });
          await b.ruf("Input.dispatchKeyEvent", { type: "keyUp", key: " ", code: "Space", windowsVirtualKeyCode: 32 });
          await bleibt("Leertaste auf " + k, `ort("A")`, "2.2", 400);
        }
      });
    }

    await w.faelle("Maße " + sprache, 1, async () => {
      // Je Lage: keine Zeile läuft über, kein Knopf unter 44 px, keine Schrift unter 14 px.
      const messen = `(function () { var aus = [];
        [".ts-sp-kopf", ".ts-sp-werkzeug", ".ts-sp-zusatzzeile"].forEach(function (s) { var e = q(s); if (!e.offsetParent) return;
          var r = e.getBoundingClientRect(); if (e.scrollWidth > e.clientWidth + 1) aus.push(s + " +" + (e.scrollWidth - e.clientWidth));
          [...e.children].filter(k => k.getClientRects().length).map(k => k.getBoundingClientRect()).sort((x, y) => x.left - y.left).reduce(function (v, k) {
            if (v && k.left < v.right - 1) aus.push(s + ": zwei Teile übereinander"); return k; }, null); });
        alle(".ts-sp-kopf button,.ts-sp-werkzeugleiste button,.ts-sp-mehr button,.ts-sp-tafel button,.ts-sp-blatt button,.ts-sp-blatt-modul,.ts-tb-leiste button,.ts-sp-art").forEach(function (k) {
          if (!k.getClientRects().length || (k.matches(".ts-sp-saal") && !k.dataset.an)) return; var r = k.getBoundingClientRect();
          if (r.width < 43.9 || r.height < 43.9) aus.push((k.textContent || k.title) + " " + Math.round(r.width) + "x" + Math.round(r.height));
          var c = frames.A.getComputedStyle(k); if (parseFloat(c.borderTopWidth) || !/^(400|600)$/.test(c.fontWeight)) aus.push((k.textContent || k.title) + ": Rahmen oder Schnitt " + c.fontWeight);
          if (k.scrollWidth > k.clientWidth + 1) aus.push("läuft über: " + k.textContent); });
        alle(".ts-sp-kopf *,.ts-sp-werkzeugleiste *,.ts-sp-mehr *,.ts-sp-tafel *,.ts-sp-blatt *,.ts-tb-leiste *,.ts-sp-art").forEach(function (k) {
          if (k.getClientRects().length && [...k.childNodes].some(n => n.nodeType === 3 && n.data.trim())
              && parseFloat(frames.A.getComputedStyle(k).fontSize) < 14) aus.push("Schrift " + k.textContent); });
        var s = q(".ts-sp-saal span"); if (s.scrollWidth > s.clientWidth + 1 || s.scrollHeight > s.clientHeight + 1) aus.push("gekürzt: " + s.textContent);
        return aus.join("; "); })()`;
      for (const [breite, hoehe] of [[1180, 820], [1180, 728], [820, 1180], [1440, 900], [1024, 768], [768, 1024]]) {
        await stelle(breite, hoehe);
        const wo = breite + "x" + hoehe + " ";
        await ev(`geh("A", 2, 2)`); await stiftAn(true); await gleich(wo + "Ruhe", messen, "", 400);
        await tipp(".ts-sp-schwarz"); await gleich(wo + "Schwarz", messen, "", 400);
        await tipp(".ts-sp-saal"); await ev(`taste("A", "e")`); await gleich(wo + "eingefroren", messen, "", 400);
        await ev(`taste("A", "e"); geh("A", 4, 1)`); await gleich(wo + "Uhr geplant", messen, "", 400);
        await tipp(".ts-sp-uhrplan"); await schlaf(300); await tipp(".ts-sp-uhrkachel .ts-sp-gross"); await gleich(wo + "Uhr läuft", messen, "", 400);
        await tipp(".ts-sp-schwarz"); await gleich(wo + "Uhr und Schwarz", messen, "", 400); await ev(`taste("A", "b"); taste("A", "0")`);
        await ev(`geh("A", 5, 1)`); await gleich(wo + "Medien", messen, "", 600);
        await tipp(".ts-sp-wz:last-child"); await gleich(wo + "Mehr", messen, "", 400);
        await ev(`taste("A", "Escape"); frames.A.typstage.pult.blatt(true)`); await gleich(wo + "Ansicht anpassen", messen, "", 400);
        await ev(`frames.A.typstage.pult.blatt(false); taste("A", "t")`); await gleich(wo + "Uhr stellen", `da(".ts-sp-art") + ${messen}`, "true", 500);
        await ev(`q(".ts-sp-uhrfeld").blur(); geh("A", 3, 1)`); await schlaf(300); await tipp("#ts-stage .ts-textbox");
        await gleich(wo + "Textfeld", `da(".ts-tb-leiste") + ${messen}`, "true", 500); await tipp(".ts-sp-fertig");
        await ev(`taste("A", "?")`); await gleich(wo + "Tasten", messen, "", 400); await ev(`taste("A", "Escape")`);
        if (breite > 1000 && hoehe < 800) continue;
        await ev(`frames.A.typstage.pult.notizOrt("below"); taste("A", "t")`); await gleich(wo + "darunter, Uhr stellen", `da(".ts-sp-art") + ${messen}`, "true", 500);
        await ev(`q(".ts-sp-uhrfeld").blur(); frames.A.typstage.pult.notizOrt("side")`);
      }
    });

    if (sprache === "de") await w.faelle("Form der App", 1, async () => {
      await stelle(1180, 728);
      const fuss = `[Math.round(mitte(".ts-sp-werkzeug")[3]), da(".ts-sp-weiter"), da(".ts-sp-zurueck")].join()`;
      await gleich("im Browser", fuss, "56,true,true", 0);
      // Safari ohne App: Die Schwebepfeile des Macs kommen nur, wo es keine eigenen gibt.
      const pfeile = /let remoteControls = """\n([\s\S]*?)\n"""/.exec(fs.readFileSync(path.join(WURZEL, "app/Sources/Remote.swift"), "utf8"))[1];
      for (const f of ["A", "S"]) await ev(`frames.${f}.eval(${JSON.stringify(pfeile)}); 1`);
      await gleich("Schwebepfeile an Pult und Bühne", `["A", "S"].map(f => [...frames[f].document.body.querySelectorAll("button")].filter(k => k.textContent === "›").length).join()`, "0,1", 300);
      await b.ruf("Emulation.setUserAgentOverride", { userAgent: "Mozilla/5.0 (iPad) AppleWebKit/605.1.15 TypstageRemote/1" });
      await w.neu("A"); await stelle(1180, 820);
      await gleich("in der App: 56 px und keine Pfeile", fuss, "56,false,false", 500);
      await b.ruf("Emulation.setUserAgentOverride", { userAgent: "" });
    });
  } finally { await w.ende(); klagen.push(...w.klagen.map(k => sprache + ", " + k)); }
}

const DECK2 = `#import "@preview/typstage:0.6.0": *
#set text(lang: "de")
#show: presentation

== Eins
#speaker-note[
  / 1: Zeile eins
  / 2: Zeile zwei
]
#anim[a] #anim[b] #anim[c]

== Zwei
#speaker-note[Raten.]
Es ist #gap[neun] und #gap[drei]. #video("film.mp4", width: 200pt, height: 120pt)

== Drei
#speaker-note[Werte.]
#data-table(collection("wurf", fields: range(1, 7), groups: 3))

== Vier
#speaker-note[Feld.]
#textbox("feld", height: 4cm)

== Fünf
#speaker-note[
  / 1: Einstieg mit Alltagsbeispiel: Handytarif mit Grundgebühr.
  / 2: Schüler sollen Steigung und Achsenabschnitt selbst benennen.
  / 3: Typischer Fehler: $m$ und $b$ werden vertauscht.
  / 4: Steigungsdreieck an der Tafel zeichnen lassen, zwei Größen.
  / Frage: Was passiert bei negativem $m$?
  / Partner: 4 Minuten, danach zwei Lösungen vergleichen.
  / Reserve: Buch S. 84 Nr. 5.
  / Hausaufgabe: S. 85 Nr. 7 und 8.
]
#solution[Die Steigung ist $m = 2$, der Achsenabschnitt $b = 1$. Also gilt $f(x) = 2x + 1$.]
#anim[a] #anim[b] #anim[c]
`;
// Übersicht, Ziffern auf Lücken, Tafel in der Leiste, Blatt und Felder.
async function zweites(nur, klagen) {
  const w = await weiche({ name: "bedienung2", deck: DECK2, helfer: HELFER, browser: arg("--browser") || undefined, nur,
    dateien: { "/film.mp4": ["video/mp4", fs.readFileSync(path.join(WURZEL, "examples", "demo.mp4"))] } });
  const { ev, b, gleich, bleibt, klage } = w;
  const stelle = async (breite, hoehe) => {
    await b.ruf("Emulation.setDeviceMetricsOverride", { width: 1600, height: 1200, deviceScaleFactor: 1, mobile: false });
    await ev(`frames.A.frameElement.style.cssText = "position:fixed;left:0;top:0;border:0;z-index:9;width:${breite}px;height:${hoehe}px"`);
    await schlaf(350);
  };
  const tippAuf = async (x, y) => { for (const type of ["mousePressed", "mouseReleased"])
    await b.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", buttons: type === "mousePressed" ? 1 : 0, clickCount: 1 }); await schlaf(150); };
  const tipp = async (s) => {
    const m = await ev(`mitte(${/^(mehrpunkt|alle)/.test(s) ? s : JSON.stringify(s)})`);
    if (!m || !m[4]) { klage("nicht zu treffen: " + s); return; }
    await tippAuf(m[0], m[1]);
  };
  const uhr = `!!frames.S.document.documentElement.dataset.tsClock`, uebersicht = `!!q("#ts-overview").dataset.on`;
  try {
    await w.faelle("Übersicht mit dem Finger", 1, async () => {
      await stelle(1180, 820); await ev(`geh("A", 1, 3)`); await schlaf(300);
      const auf = async () => { await ev(`taste("A", "o")`); await gleich("offen", uebersicht, true, 500); };
      await auf(); await tipp(".ts-ov-zu"); await gleich("der Knopf schließt", uebersicht, false, 500);
      await auf(); await tippAuf(590, 760); await gleich("ein Tipp daneben schließt", uebersicht, false, 500);
      await auf(); await tippAuf(...(await ev(`mitte("#ts-overview .ts-mini")`)).slice(0, 2).map((v, i) => i ? v - 40 : v));
      await gleich("die laufende Folie behält den Schritt", `ort("A") + ort("S") + ${uebersicht}`, "1.31.3false", 1000);
      await auf(); await ev(`taste("A", "Escape")`); await gleich("Esc schließt", uebersicht, false, 500);
      await ev(`taste("A", "Escape")`); await bleibt("und öffnet nicht", uebersicht, false, 300);
      await auf(); await gleich("ein Film hält seinen Platz", `alle("#ts-overview [data-platz]").length > 0`, true, 500); await ev(`taste("A", "o")`);
    });
    await w.faelle("Ziffern auf Lücken", 1, async () => {
      const auf = `alle("#ts-stage .ts-slide [data-gap-tap]").filter(e => e.hasAttribute("data-auf")).map(e => e.dataset.flNr).join()`;
      await ev(`geh("A", 2, 1)`); await schlaf(300); await ev(`taste("A", "2")`);
      await gleich("2 deckt Lücke 2 auf", auf, "2", 800); await bleibt("und stellt keine Uhr", uhr, false, 600);
      await ev(`taste("A", "7")`); await bleibt("eine fremde Nummer tut nichts", `${uhr} + ${auf}`, "false2", 600);
      await ev(`taste("A", "2")`); await gleich("noch einmal deckt zu", auf, "", 800);
      await ev(`geh("A", 1, 1); taste("A", "5")`); await gleich("ohne Lücken die Uhr", uhr, true, 1000); await ev(`taste("A", "0")`);
    });
    await w.faelle("Tafel in der Leiste", 1, async () => {
      await stelle(1180, 820); await ev(`geh("A", 1, 1)`); if (await ev(`q('.ts-sp-wz[data-wz="stift"]').dataset.an !== "1"`)) await ev(`taste("A", "m")`);
      await ev(`taste("A", "B", { shiftKey: true })`); await schlaf(400);
      const passt = `[".ts-sp-werkzeug", ".ts-sp-zusatzzeile"].every(s => !q(s).offsetParent || q(s).scrollWidth <= q(s).clientWidth + 1) && !!mitte(".ts-sp-grund button:last-child")[4]`;
      await gleich("quer in einer Zeile", `da(".ts-sp-zusatzzeile")`, false, 0); await gleich("quer passt es", passt, true, 0);
      await stelle(820, 1180); await gleich("gedreht passt es", passt, true, 300);
      await stelle(1180, 728); await gleich("und zurück", `da(".ts-sp-zusatzzeile") + "" + (${passt})`, "falsetrue", 300);
    });
    await w.faelle("Mehr ohne Doppeltes, Blatt am Platz", 1, async () => {
      for (const [bb, hh] of [[1180, 728], [1180, 820], [820, 1180], [1440, 900]]) {
        await stelle(bb, hh); await ev(`geh("A", 3, 1)`); await schlaf(300); await tipp(".ts-sp-wz:last-child");
        await gleich("Mehr nennt, was sonst nirgends steht", `["Notiz unter Folie", "Vortragszeiten", "Werte der Klasse"].filter(t => mehrpunkt(t)).join()`, "", 300);
        await tipp(`mehrpunkt("Ansicht anpassen")`); await schlaf(200);
        await gleich(`Blatt frei von der Leiste ${bb}x${hh}`, `da(".ts-sp-blatt") && !deckt(".ts-sp-blatt", ".ts-sp-werkzeug") && !deckt(".ts-sp-blatt", "#ts-stage")`, true, 300);
        const zeiten = `alle(".ts-sp-blatt label").filter(l => /Vortragszeit|verstrichen|vergangen/i.test(l.textContent) && l.offsetParent).length`;
        await gleich("die Vortragszeiten sind mit dem Finger zu haben", zeiten + " > 0", true, 0);
        await ev(`q(".ts-sp-blatt-reset").scrollIntoView(); 1`); await gleich("alles zu treffen", `mitte(".ts-sp-blatt-reset")[4]`, true, 0);
        await ev(`taste("A", "Escape")`);
      }
    });
    await w.faelle("Notiz ohne halbe Zeile", 1, async () => {
      await ev(`geh("A", 5, 2); taste("A", "S", { shiftKey: true })`);
      const halb = `var n = q(".ts-sp-notiz").getBoundingClientRect ? q(".ts-nz-jetzt").parentNode : null, r; while (n && n.scrollHeight <= n.clientHeight + 1 && n !== q(".ts-sp-notiz")) n = n.parentNode;
        r = n.getBoundingClientRect(); alle(".ts-nz-jetzt, .ts-nz-jetzt ~ *").concat([q(".ts-nz-jetzt").previousElementSibling]).filter(z => { const k = z.getBoundingClientRect(); return k.top < r.top - 2 && k.bottom > r.top + 4; }).length`;
      for (let h = 700; h <= 760; h += 6) { await stelle(1180, h); await gleich("oben angeschnitten bei " + h, halb, 0, 300); }
      await ev(`taste("A", "S", { shiftKey: true })`);
    });
    await w.faelle("Felder", 1, async () => {
      await stelle(1180, 820); await ev(`geh("A", 4, 1)`); await schlaf(300);
      const gross = `alle('.ts-sp-notizknopf[data-um]').filter(k => k.getClientRects().length).length + alle(".ts-tb-leiste button").filter(k => /^A/.test(k.textContent) && k.getClientRects().length).length`;
      await gleich("in Ruhe ein Paar A", gross, 2, 0); await tipp("#ts-stage .ts-textbox"); await gleich("auch im Textfeld nur eines", gross, 2, 500);
      await tipp(".ts-sp-fertig"); await ev(`geh("A", 1, 1); taste("A", "t")`); await gleich("Minutenfeld", `da(".ts-sp-uhrfeld")`, true, 500);
      const m = await ev(`mitte("#ts-stage")`);
      await b.ruf("Input.dispatchMouseEvent", { type: "mousePressed", x: m[0], y: m[1], button: "left", buttons: 1, clickCount: 1 });
      await gleich("ein Griff auf die Folie schließt es", `da(".ts-sp-uhrfeld")`, false, 300);
      await b.ruf("Input.dispatchMouseEvent", { type: "mouseReleased", x: m[0], y: m[1], button: "left", buttons: 0, clickCount: 1 });
      await gleich("Zielfeld mit Namen", `!!q("#ts-sp-ziel").getAttribute("aria-label")`, true, 0);
      await gleich("Farben mit Namen", `alle(".ts-sp-tupf").map(t => t.getAttribute("aria-label")).join()`, "Schwarz,Rot,Blau,Grün", 0);
    });
  } finally { await w.ende(); klagen.push(...w.klagen); }
}

(async () => {
  const nur = arg("--nur") || "", klagen = [];
  // Nacheinander sparsam, nebeneinander schnell: Jede Sprache hat ihren eigenen Browser.
  await Promise.all(["de", "en", "fr"].map(s => laeufe(s, nur, klagen)).concat(zweites(nur, klagen)));
  urteil("Pult-Bedienung", klagen, "getippt, gezogen und getastet, quer und hoch");
})().catch(e => { console.error(e); process.exit(1); });
