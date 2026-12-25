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

const deck = (sprache) => `#import "@preview/typstage:0.7.0": *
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
function da(s) { var e = q(s); return !!e && e.getClientRects().length > 0 && frames.A.getComputedStyle(e).visibility !== "hidden"; }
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
// Eine Zeile des Blatts, und welches Blatt offen ist.
function zeile(t) { return alle("#ts-sp-blatt .ts-sp-zl, #ts-sp-blatt button").find(k => k.textContent.indexOf(t) === 0); }
function blatt() { var b = q("#ts-sp-blatt"); return b.hidden ? "" : b.dataset.name; }
function k(n) { return q('[data-k="' + n + '"]'); }
function istAn(n) { return k(n).getAttribute("aria-pressed") === "true"; }
function uhrzeit() { return k("uhr").querySelector("b").textContent; }
function wand() { return !!frames.S.document.querySelector("#ts-clock") && !!frames.S.document.querySelector("#ts-clock").getClientRects().length; }
function kasten(s) { var r = (typeof s === "string" ? q(s) : s).getBoundingClientRect(); return { l: r.left, t: r.top, r: r.right, b: r.bottom }; }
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
  // Nach jedem Wechsel des Blatts gilt 400 ms lang kein Griff.
  const tippAuf = async (x, y, art) => { await schlaf(420);
    await zeiger("mousePressed", x, y, art); await zeiger("mouseReleased", x, y, art); await schlaf(120); };
  const tipp = async (s, art) => {
    const m = await ev(`mitte(${s.startsWith("zeile") ? s : JSON.stringify(s)})`);
    if (!m) { klage("kein sichtbarer Knopf " + s); return; }
    if (!m[4]) klage("etwas liegt über " + s);
    await tippAuf(m[0], m[1], art);
  };
  const zug = async (von, bis, art) => {
    await zeiger("mousePressed", ...von, art);
    for (let i = 1; i <= 6; i++) await zeiger("mouseMoved", von[0] + (bis[0] - von[0]) * i / 6, von[1] + (bis[1] - von[1]) * i / 6, art);
    await zeiger("mouseReleased", ...bis, art); await schlaf(200);
  };
  const K = (n) => `[data-k="${n}"]`, STIFT = K("stift"), WEITER = K("weiter"), LOESUNG = K("loesung"), FERTIG = K("ffertig"), SAAL = ".ts-sp-saal";
  const stiftAn = async (an) => { if (await ev(`istAn("stift")`) !== an) await tipp(STIFT); };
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
        await gleich("in der Bildzeile steht Fertig", `da('${FERTIG}')`, true, 500);
        await tipp(FERTIG); await gleich("Fertig schließt", offenes + ` || da('${FERTIG}')`, false, 500);
        // Wer einmal mit dem Pencil geschrieben hat, dessen Handballen malt nicht mehr, außer er will es.
        const finger = async (dy) => {
          const m = await ev(`mitte("#ts-stage")`), p = (x) => [{ x, y: m[1] + dy, id: 1 }];
          await b.ruf("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: p(m[0] - 60) });
          for (let i = 1; i <= 5; i++) await b.ruf("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: p(m[0] - 60 + i * 24) });
          await b.ruf("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
          await schlaf(200);
        };
        await ev(`geh("A", 2, 1)`); await strich("pen"); await finger(120); await bleibt("der Finger nach dem Pencil", `striche("A")`, 1, 200);
        await tipp(K("zeichnen")); await tipp(`zeile("Finger malt")`); await schlaf(400); await finger(120);
        await gleich("und mit „Finger malt“", `striche("A")`, 2, 500);
      });

      // „Fertig“ mit dem Finger: Danach zeigt die Bildzeile anderes, und der Klick darf nicht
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
          await gleich(wo + "offen", `da('${FERTIG}')`, true, 500);
          const k = await ev(`mitte('${FERTIG}')`); await finger(k[0] + (teil - 0.5) * k[2], k[1]);
          await gleich(wo + "zu", `da('${FERTIG}') || !!blatt() || !!q("#ts-stage .ts-textbox[data-offen]")`, false, 500);
          await gleich(wo + "keine Uhr gestartet, Saal", `[frames.S.document.querySelectorAll("#ts-clock").length && frames.S.document.querySelector("#ts-clock").getClientRects().length > 0, dunkel()].join()`,
            [await ev(`frames.S.document.querySelectorAll("#ts-clock").length`) ? false : 0, schwarz].join(), 600);
        }
        await ev(`taste("A", "b")`);
        // Die Knöpfe des Felds stehen am Pult in der Bildzeile und halten es offen.
        const f = await ev(`mitte("#ts-stage .ts-textbox[data-bedienbar]")`); await finger(f[0], f[1]);
        await b.ruf("Input.insertText", { text: "Wort" });
        const z = await ev(`frames.A.getComputedStyle(q("#ts-stage .ts-tb-feld")).fontSize`);
        await tipp(K("fgroesser"));
        await gleich("A+ vergrößert, das Feld bleibt offen", `!!q("#ts-stage .ts-tb-feld") && frames.A.getComputedStyle(q("#ts-stage .ts-tb-feld")).fontSize !== "${z}"`, true, 500);
        await gleich("ein Fertig, nicht zwei", `alle("button").filter(k => k.offsetParent && k.textContent.trim() === "Fertig").length`, 1, 0);
      });

      await w.faelle(form + ": Mehr unter der Folie", 1, async () => {
        await stelle(breite, hoehe);
        await ev(`frames.A.typstage.pult.notizOrt("below"); geh("A", 2, 1)`); await schlaf(400);
        await tipp(K("mehr"));
        await gleich("Mehr über der Folie", `deckt("#ts-sp-blatt", "#ts-stage")`, false, 300);
        await gleich("jeder Eintrag 44 hoch, keiner gekürzt", `alle("#ts-sp-blatt .ts-sp-zl").filter(k => k.offsetHeight < 44 || k.querySelector("span").scrollWidth > k.querySelector("span").clientWidth + 1).map(k => k.textContent).join()`, "", 0);
        await ev(`zeile("Alle Tasten").scrollIntoView()`);
        await tipp(`zeile("Alle Tasten")`); await gleich("auch der letzte ist zu erreichen", `blatt()`, "tasten", 300);
        await ev(`frames.A.typstage.pult.blatt(false)`);
      });

      await w.faelle(form + ": Leiste und Rückgängig", 1, async () => {
        await stelle(breite, hoehe);
        await ev(`geh("A", 2, 1)`); await schlaf(300);
        const leuchtet = `alle(".ts-sp-leiste [aria-pressed=true]").map(k => k.dataset.k).join()`;
        const plaetze = `JSON.stringify(alle(".ts-sp-leiste button").map(kasten))`, vorher = await ev(plaetze);
        await stiftAn(false); await gleich("ohne Stift leuchtet nichts", leuchtet, "", 0);
        await tipp(STIFT); await gleich("mit Stift er und seine Farbe", leuchtet, "stift,f0", 300);
        await tipp(K("radier"));
        await gleich("beim Radieren nur der Radierer", leuchtet, "radier", 0);
        await tipp(K("f2")); await gleich("eine Farbe nimmt ihn zurück", leuchtet, "stift,f2", 0);
        await strich(); await gleich("gemalt", `striche("S")`, 1, 1500);
        const leeren = async () => { await tipp(K("zeichnen")); await tipp(`zeile("Zeichnung leeren")`); await gleich("geleert", `striche("S")`, 0, 1500); await ev(`frames.A.typstage.pult.blatt(false)`); };
        const notiz = await ev(`JSON.stringify(kasten(".ts-sp-notizkasten"))`);
        await leeren();
        await gleich("weder Notiz noch Leiste springt dabei", `JSON.stringify(kasten(".ts-sp-notizkasten")) === ${JSON.stringify(notiz)} && ${plaetze} === ${JSON.stringify(vorher)}`, true, 0);
        await tipp(K("undo")); await gleich("zurückgeholt", `striche("S")`, 1, 1500);
        // Wer nach dem Leeren schon wieder malt, bekommt erst das Neue weg, dann das Alte wieder.
        await leeren(); await strich(); await gleich("neu gemalt", `striche("S")`, 1, 1500);
        await tipp(K("undo")); await gleich("das Neue weg", `[striche("A"), striche("S")].join()`, "0,0", 1500);
        await tipp(K("undo")); await gleich("das Alte wieder da", `[striche("A"), striche("S")].join()`, "1,1", 1500);
        await leeren(); await tipp(WEITER); await gleich("ein Schritt lässt ihn stehen", `k("undo").disabled`, false, 0);
        await ev(`geh("A", 3, 1)`); await gleich("eine andere Folie hat nichts zurückzunehmen", `k("undo").disabled`, true, 500);
        await ev(`geh("A", 2, 2)`); await ev(`taste("A", "z")`); await gleich("z holt auch danach zurück", `striche("S")`, 1, 1500);
        await ev(`geh("A", 2, 1); taste("A", "ArrowRight"); taste("A", "r")`);
        await gleich("r setzt zurück", "frames.A.typstage.sprecher.zeit() === 0", true, 500);
        await schlaf(8300);
        await tipp(K("uhr")); const stunde = `#ts-sp-blatt button[aria-label^="Vortragszeit"], #ts-sp-blatt .ts-sp-wert .ts-sp-taste`;
        await tipp(stunde); await gleich("und ist im Blatt Uhr zurückzuholen, ohne Frist", "frames.A.typstage.sprecher.zeit() > 0", true, 500);
        await ev(`frames.A.typstage.pult.blatt(false)`);
      });

      await w.faelle(form + ": Kopf und Uhr", 1, async () => {
        await stelle(breite, hoehe);
        const saalwort = `q(".ts-sp-saal").textContent`, sagt = saalwort + ` + " | " + q(".ts-sp-saal").title`, frei = `!q(".ts-sp-saal").hasAttribute("data-an")`;
        await gleich("still, solange alles stimmt", frei, true, 1000);
        await gleich("die Lage in Worten", saalwort, "Beamer: diese Folie", 0);
        await gleich("Ort", `q(".ts-sp-ort").textContent`, "Folie 1/5 · Schritt 1/1", 0);
        await ev(`geh("A", 2, 2)`); await gleich("Ort mit Schritt", `q(".ts-sp-ort").textContent`, "Folie 2/5 · Schritt 2/4", 500);
        await tipp(".ts-sp-schwarz"); await gleich("Schwarz", "dunkel()", true, 800);
        await gleich("der Kopf sagt es", sagt, "Beamer: schwarz | Beamer ist schwarz · tippen zum Zeigen", 0);
        await tipp(SAAL); await gleich("ein Tipp darauf zeigt wieder", "dunkel()", false, 800);
        await ev(`taste("A", "e")`); await gleich("eingefroren", sagt, "Beamer: eingefroren | Beamer eingefroren · tippen zum Lösen", 500);
        await tipp(WEITER); await bleibt("der Beamer bleibt stehen", `ort("S")`, "2.2", 700);
        await tipp(SAAL); await gleich("gelöst zieht er nach", `ort("S")`, "2.3", 1500);
        await gleich("ohne Uhr steht keine Zeit da", `uhrzeit()`, "", 0);
        const los = `zeile("Starten")`, stopp = `zeile("Beenden")`, plus = `zeile("+1")`, feld = `q(".ts-sp-uhrfeld")`;
        await ev(`geh("A", 4, 1)`); await tipp(K("uhr"));
        await gleich("eine geplante bietet sich an", feld + `.value + ${los}.hasAttribute("data-rahmen")`, "5true", 500);
        await gleich("noch nichts anzuhalten", `${stopp}.disabled + "" + ${plus}.disabled + ${los}.disabled`, "truetruefalse", 0);
        await tipp(los); await gleich("sie läuft", `/^[45]:/.test(uhrzeit())`, true, 1500);
        await tipp(plus); await gleich("eine Minute mehr", `/^[56]:/.test(uhrzeit())`, true, 500);
        await gleich("im Saal auch", `wand()`, true, 500);
        await gleich("der Knopf sagt, dass die Klasse sie sieht", `k("uhr").hasAttribute("data-saal")`, true, 0);
        // Das Blatt öffnen und schließen lässt die laufende stehen.
        await tipp(".ts-sp-blattzu"); await gleich("zu", `blatt()`, "", 300);
        await tipp(K("uhr")); await bleibt("die Uhr im Saal läuft weiter", `wand() && blatt()`, "uhr", 500);
        await ev(`taste("A", "Escape")`); await gleich("Esc lässt sie laufen", `/^[56]:/.test(uhrzeit()) && wand() && !blatt()`, true, 500);
        await tipp(K("uhr")); await tipp(stopp); await gleich("beendet", `uhrzeit() + wand()`, "false", 800);
        await tipp(".ts-sp-uhrfeld"); await ev(`${feld}.value = "9"; ${feld}.dispatchEvent(new frames.A.Event("input", { bubbles: true })); ${feld}.dispatchEvent(new frames.A.KeyboardEvent("keydown", { key: "Enter", bubbles: true, cancelable: true }))`);
        await gleich("Enter stellt sie neu", `/^[89]:/.test(uhrzeit()) && wand()`, true, 800);
        await tipp(stopp); await gleich("wieder beendet", `uhrzeit() + wand()`, "false", 800);
        await ev(`frames.A.typstage.pult.blatt(false)`);
        // Über die Weiche der App lässt sich drüben kein Fenster öffnen.
        await ev(`leitung("S", false); frames.S.frameElement.remove()`);
        await gleich("abgerissen: das Wort ohne Aufforderung", sagt + ` + q(".ts-sp-saal").disabled`, "Beamer: nicht verbunden | Keine Verbindung zum Beamertrue", 8000);
      });

      await w.faelle(form + ": Mehr und Tasten", 1, async () => {
        await stelle(breite, hoehe);
        const MEHR = K("mehr"), VOLL = `alle("#ts-sp-blatt .ts-sp-zl")`;
        await ev(`geh("A", 2, 1)`); await schlaf(300);
        await tipp(MEHR);
        await gleich("Einträge ohne Zeichen", VOLL + `.filter(k => !k.firstChild.matches("svg")).length`, 0, 300);
        await gleich("Einträge", VOLL + `.map(k => k.querySelector("span").textContent.replace(" …", "")).join()`, "Einfrieren,Lücken einzeln,Klasse,Alle Folien,Stunde als PDF,Hell / dunkel,Ansicht,Alle Tasten", 0);
        await gleich("Mehr über der Folie", `deckt("#ts-sp-blatt", "#ts-stage")`, false, 0);
        await gleich("Medien ohne Medien", `da('${K("mspiel")}')`, false, 0);
        await gleich("was nicht geht, ist blass", `zeile("Lücken einzeln").disabled`, true, 0);
        await gleich("ein Schalter zeigt seinen Stand", `zeile("Einfrieren").getAttribute("aria-pressed")`, "false", 0);
        await stiftAn(false); const f = await ev(`mitte("#ts-stage")`);
        await tippAuf(f[0], f[1]); await gleich("ein Tipp auf die Folie lässt es offen", `blatt()`, "mehr", 300);
        await tipp(MEHR); await gleich("derselbe Knopf schließt", `blatt()`, "", 300);
        await ev(`geh("A", 5, 1)`); await schlaf(600);
        await tipp(K("medien")); await gleich("der Regler im Blatt", `blatt() + da(".ts-sp-medien input")`, "medientrue", 500);
        const steht = await ev(`frames.S.document.querySelector("video").paused`);
        await tipp(K("mspiel")); await gleich("der Film im Saal gehorcht", `frames.S.document.querySelector("video").paused`, !steht, 2000);
        await ev(`taste("A", ",")`); await gleich("Fokus im Menü", `blatt() + !!frames.A.document.activeElement.closest("#ts-sp-blatt")`, "mehrtrue", 300);
        await ev(`taste("A", "k"); geh("A", 2, 1)`); await schlaf(300);
        await ev(`taste("A", "?")`); await gleich("die Tastentafel", `blatt()`, "tasten", 300);
        await gleich("gegliedert", `alle("#ts-sp-blatt h4").length >= 4 && alle(".ts-sp-tafelzeile").length >= 25`, true, 0);
        await ev(`taste("A", "ArrowRight")`); await gleich("sie bleibt beim Blättern", `ort("S") + blatt()`, "2.2tasten", 1500);
        await tipp(".ts-sp-blattzu"); await gleich("und geht mit Schließen", `blatt()`, "", 300);
        // Eine Leertaste auf einem Knopf drückt den Knopf und blättert nicht.
        await ev(`q('${STIFT}').focus()`); await ev(`taste.call(null, "A", "x")`);
        await b.ruf("Input.dispatchKeyEvent", { type: "keyDown", key: " ", code: "Space", text: " ", windowsVirtualKeyCode: 32 });
        await b.ruf("Input.dispatchKeyEvent", { type: "keyUp", key: " ", code: "Space", windowsVirtualKeyCode: 32 });
        await bleibt("Leertaste auf einem Knopf", `ort("A")`, "2.2", 500);
        for (const k of [LOESUNG, K("groesser"), ...await ev(`da('${K("gross")}')`) ? [K("gross")] : [], K("auge"), ".ts-sp-decke .ts-sp-kn"]) {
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
        [".ts-sp-kopf", ".ts-sp-leiste", ".ts-sp-zeile"].forEach(function (s) { var e = q(s); 
          var r = e.getBoundingClientRect(); if (e.scrollWidth > e.clientWidth + 1) aus.push(s + " +" + (e.scrollWidth - e.clientWidth));
          [...e.children].filter(k => k.getClientRects().length && frames.A.getComputedStyle(k).visibility !== "hidden").forEach(function (k, i, l) {
            if (l.some((x, j) => j < i && deckt(x, k))) aus.push(s + ": zwei Teile übereinander: " + (k.textContent || k.title)); }); });
        alle(".ts-sp-kopf button,.ts-sp-leiste button,.ts-sp-zeile button,.ts-sp-notizkasten button,#ts-sp-blatt button").forEach(function (k) {
          if (!k.getClientRects().length || (k.matches(".ts-sp-saal") && !k.dataset.an)) return; var r = k.getBoundingClientRect();
          if (r.width < 43.9 || r.height < 43.9) aus.push((k.textContent || k.title) + " " + Math.round(r.width) + "x" + Math.round(r.height));
          var c = frames.A.getComputedStyle(k); if (!/^(400|600)$/.test(c.fontWeight)) aus.push((k.textContent || k.title) + ": Schnitt " + c.fontWeight);
          if (k.scrollWidth > k.clientWidth + 1) aus.push("läuft über: " + k.textContent); });
        alle(".ts-sp-kopf *,.ts-sp-leiste *,.ts-sp-zeile :not(.ts-sp-vorbild *),#ts-sp-blatt *").forEach(function (k) {
          if (k.getClientRects().length && [...k.childNodes].some(n => n.nodeType === 3 && n.data.trim())
              && parseFloat(frames.A.getComputedStyle(k).fontSize) < 14) aus.push("Schrift " + k.textContent); });
        var s = q(".ts-sp-saal span"); if (s.scrollWidth > s.clientWidth + 1 || s.scrollHeight > s.clientHeight + 1) aus.push("gekürzt: " + s.textContent);
        return aus.join("; "); })()`;
      for (const [breite, hoehe] of [[1180, 820], [1180, 728], [820, 1180], [1440, 900], [1024, 768], [768, 1024]]) {
        await stelle(breite, hoehe);
        const wo = breite + "x" + hoehe + " ";
        await ev(`geh("A", 2, 2)`); await stiftAn(true); await gleich(wo + "Ruhe", messen, "", 400);
        await tipp(".ts-sp-schwarz"); await gleich(wo + "Schwarz", messen, "", 400);
        await tipp(SAAL); await ev(`taste("A", "e")`); await gleich(wo + "eingefroren", messen, "", 400);
        await ev(`taste("A", "e"); geh("A", 4, 1)`); await tipp(K("uhr")); await gleich(wo + "Uhr geplant", `blatt() + ${messen}`, "uhr", 400);
        await tipp(".ts-sp-dreier button:last-child"); await gleich(wo + "Uhr läuft", `!!uhrzeit() + ${messen}`, "true", 400);
        await tipp(".ts-sp-schwarz"); await gleich(wo + "Uhr und Schwarz", messen, "", 400); await ev(`taste("A", "b"); taste("A", "0"); taste("A", "Escape")`);
        await ev(`geh("A", 5, 1)`); await gleich(wo + "Medien", `da('${K("mspiel")}') + ${messen}`, "true", 600);
        await tipp(K("medien")); await gleich(wo + "Blatt Medien", `blatt() + ${messen}`, "medien", 400);
        await tipp(K("mehr")); await gleich(wo + "Mehr", `blatt() + ${messen}`, "mehr", 400);
        await ev(`frames.A.typstage.pult.blatt(true)`); await gleich(wo + "Ansicht", `blatt() + ${messen}`, "ansicht", 400);
        await ev(`frames.A.typstage.pult.blatt(false); geh("A", 3, 1)`); await schlaf(300); await tipp("#ts-stage .ts-textbox");
        await gleich(wo + "Textfeld", `da('${FERTIG}') + ${messen}`, "true", 500); await tipp(FERTIG);
        await ev(`taste("A", "?")`); await gleich(wo + "Tasten", `blatt() + ${messen}`, "tasten", 400); await ev(`taste("A", "Escape")`);
        if (breite > 1000 && hoehe < 800) continue;
        await ev(`frames.A.typstage.pult.notizOrt("below")`); await tipp(K("uhr")); await gleich(wo + "darunter, Uhr stellen", `blatt() + ${messen}`, "uhr", 500);
        await ev(`frames.A.typstage.pult.blatt(false); frames.A.typstage.pult.notizOrt("side")`);
      }
    });

    if (sprache === "de") await w.faelle("Form der App", 1, async () => {
      await stelle(1180, 728);
      const fuss = `[Math.round(mitte(".ts-sp-leiste")[3]), da(".ts-sp-weiter"), da(".ts-sp-zurueck")].join()`;
      await gleich("im Browser", fuss, "72,true,true", 0);
      // Safari ohne App: Die Schwebepfeile des Macs kommen nur, wo es keine eigenen gibt.
      const pfeile = /let remoteControls = """\n([\s\S]*?)\n"""/.exec(fs.readFileSync(path.join(WURZEL, "app/Sources/Remote.swift"), "utf8"))[1];
      for (const f of ["A", "S"]) await ev(`frames.${f}.eval(${JSON.stringify(pfeile)}); 1`);
      await gleich("Schwebepfeile an Pult und Bühne", `["A", "S"].map(f => [...frames[f].document.body.querySelectorAll("button")].filter(k => k.textContent === "›").length).join()`, "0,1", 300);
      await b.ruf("Emulation.setUserAgentOverride", { userAgent: "Mozilla/5.0 (iPad) AppleWebKit/605.1.15 TypstageRemote/1" });
      await w.neu("A"); await stelle(1180, 820);
      await gleich("in der App: ebenso hoch, ohne Pfeile", fuss, "72,false,false", 500);
      await b.ruf("Emulation.setUserAgentOverride", { userAgent: "" });
    });
  } finally { await w.ende(); klagen.push(...w.klagen.map(k => sprache + ", " + k)); }
}

const DECK2 = `#import "@preview/typstage:0.7.0": *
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
  const tippAuf = async (x, y) => { await schlaf(420); for (const type of ["mousePressed", "mouseReleased"])
    await b.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", buttons: type === "mousePressed" ? 1 : 0, clickCount: 1 }); await schlaf(150); };
  const tipp = async (s) => {
    const m = await ev(`mitte(${/^(zeile|alle)/.test(s) ? s : JSON.stringify(s)})`);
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
    await w.faelle("Tafel in der Bildzeile", 1, async () => {
      await stelle(1180, 820); await ev(`geh("A", 1, 1)`);
      const plaetze = `JSON.stringify(alle(".ts-sp-leiste button").map(kasten))`, folie = await ev(plaetze);
      await ev(`taste("A", "B", { shiftKey: true })`); await schlaf(400);
      const passt = `["tvor", "tname", "tnach", "papier", "neu"].every(n => { var m = mitte(k(n)); return m && m[4] && m[2] > 43.9 && m[3] > 43.9; }) && k("tname").textContent`, soll = "Tafel 1 von 1zu Folie 1";
      await gleich("die Leiste rückt dabei nicht", plaetze, folie, 0); await gleich("quer passt es", passt, soll, 0);
      await stelle(820, 1180); await gleich("gedreht passt es", passt, soll, 300);
      await stelle(1180, 728); await gleich("und zurück", passt, soll, 300);
    });
    await w.faelle("Mehr ohne Doppeltes, Blatt am Platz", 1, async () => {
      const auf = `["#ts-sp-blatt", ".ts-sp-blattzu"].every(da) && !deckt("#ts-sp-blatt", ".ts-sp-leiste") && !deckt("#ts-sp-blatt", "#ts-stage")`;
      for (const [bb, hh] of [[1180, 728], [1180, 820], [820, 1180], [1440, 900]]) {
        await stelle(bb, hh); await ev(`geh("A", 3, 1)`); await schlaf(300); await tipp('[data-k="mehr"]');
        await gleich("Mehr nennt nichts, was sonst schon ein Blatt hat", `["Notiz unter Folie", "Vortragszeiten", "Klassenuhr", "Finger malt", "Medien"].filter(t => zeile(t)).join()`, "", 300);
        await tipp(`zeile("Ansicht")`);
        await gleich(`Blatt frei von der Leiste ${bb}x${hh}`, `blatt() + (${auf})`, "ansichttrue", 300);
        await ev(`q(".ts-sp-blattreset").scrollIntoView(); 1`); await gleich("alles zu treffen", `mitte(".ts-sp-blattreset")[4]`, true, 0);
        await tipp('[data-k="uhr"]'); const zeiten = `zeile("Vortragszeit")`;
        const vorher = await ev(`${zeiten}.getAttribute("aria-pressed")`); await tipp(zeiten);
        await gleich("die Vortragszeiten sind mit dem Finger zu haben", `blatt() + ${zeiten}.getAttribute("aria-pressed")`, "uhr" + (vorher !== "true"), 300);
        await tipp(zeiten); await ev(`taste("A", "Escape")`);
      }
    });
    await w.faelle("Notiz ohne halbe Zeile", 1, async () => {
      await ev(`geh("A", 5, 2); taste("A", "S", { shiftKey: true })`);
      const halb = `var n = q(".ts-sp-notiz").getBoundingClientRect ? q(".ts-nz-jetzt").parentNode : null, r; while (n && n.scrollHeight <= n.clientHeight + 1 && n !== q(".ts-sp-notiz")) n = n.parentNode;
        r = n.getBoundingClientRect(); alle(".ts-nz-jetzt, .ts-nz-jetzt ~ *").concat([q(".ts-nz-jetzt").previousElementSibling]).filter(z => { const k = z.getBoundingClientRect(); return k.top < r.top - 2 && k.bottom > r.top + 4; }).length`;
      for (let h = 700; h <= 760; h += 6) { await stelle(1180, h); await gleich("oben angeschnitten bei " + h, halb, 0, 300); }
      await ev(`taste("A", "S", { shiftKey: true })`);
    });
    await w.faelle("Tafel mit Titel, Feld und Film mit Wort", 1, async () => {
      await stelle(1180, 820); await ev(`geh("A", 3, 1)`); await schlaf(300);
      await tipp('[data-k="tafel"]'); await schlaf(300); await tipp('[data-k="tname"]');
      await gleich("die Tafel nennt Nummer und Titel ihrer Folie", `alle("#ts-sp-blatt small").map(e => e.textContent).join("|")`, "zu Folie 3|Drei", 500);
      await ev(`frames.A.typstage.pult.blatt(false)`); await tipp('[data-k="tafel"]');
      await ev(`geh("A", 4, 1)`); await schlaf(300); await tipp("#ts-stage .ts-textbox");
      await gleich("die Größe des Felds heißt auch so", `["fkleiner", "fgroesser", "kleiner"].map(n => k(n).querySelector(".ts-sp-w") ? k(n).querySelector(".ts-sp-w").textContent : "").join()`, "Feld,Feld,", 500);
      await tipp('[data-k="ffertig"]'); await ev(`geh("A", 2, 1)`);
      await gleich("der Knopf der Medien", `k("mspiel").getAttribute("aria-label")`, "Abspielen / Anhalten", 800);
      // Den Film meldet erst die Bühne; auf einem langsamen Rechner ist er nach dem Blättern noch nicht da.
      await gleich("der Film ist am Pult da", `da('[data-k="medien"]')`, true, 3000);
      await tipp('[data-k="medien"]'); await gleich("das Blatt nennt den Film und seinen Knopf", `q(".ts-sp-medium span").textContent + "|" + q(".ts-sp-medium button").getAttribute("aria-label").replace(/^(Abspielen|Anhalten)$/, "Knopf")`, "Film|Knopf", 800);
      await ev(`frames.A.typstage.pult.blatt(false)`);
    });
    await w.faelle("Felder", 1, async () => {
      await stelle(1180, 820); await ev(`geh("A", 4, 1)`); await schlaf(300);
      const gross = `["kleiner", "groesser", "fkleiner", "fgroesser"].filter(n => da('[data-k="' + n + '"]')).join()`;
      await gleich("in Ruhe nur das Paar A der Notiz", gross, "kleiner,groesser", 0); await tipp("#ts-stage .ts-textbox"); await gleich("im Textfeld dazu das des Felds", gross, "kleiner,groesser,fkleiner,fgroesser", 500);
      await tipp('[data-k="ffertig"]'); await ev(`geh("A", 1, 1); taste("A", "t")`); await gleich("Minutenfeld", `da(".ts-sp-uhrfeld")`, true, 500);
      const m = await ev(`mitte("#ts-stage")`);
      await tippAuf(m[0], m[1]); await bleibt("ein Griff auf die Folie lässt das Blatt stehen und startet nichts", `blatt() + ${uhr}`, "uhrfalse", 500);
      await gleich("Zielfeld mit Namen", `!!q(".ts-sp-ziel").getAttribute("aria-label")`, true, 0);
      await gleich("Farben mit Namen", `alle(".ts-sp-leiste .ts-sp-tupf").map(t => t.getAttribute("aria-label")).join()`, "Schwarz,Rot,Blau,Grün", 0);
      await ev(`frames.A.typstage.pult.blatt(false)`);
    });
  } finally { await w.ende(); klagen.push(...w.klagen); }
}

// Das Pult auf dem Handy, mit dem Finger: Es gibt keine Eingabetaste, und der
// Haken der Bildschirmtastatur nimmt einem Feld nur den Fokus.
async function handy(nur, klagen) {
  const w = await weiche({ name: "handy", helfer: HELFER, browser: arg("--browser") || undefined, nur, deck: `#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
#show: presentation.with(title: [Handy])
#let wurf = collection("Würfe", fields: range(1, 7), groups: 7, total: 80)

== Eins
#data-table(wurf)

== Zwei
Text.

== Drei
Text.
` });
  const { ev, b, gleich, bleibt } = w;
  const stelle = async (x, y) => {
    await b.ruf("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
    await b.ruf("Emulation.setDeviceMetricsOverride", { width: 1600, height: 1200, deviceScaleFactor: 1, mobile: true });
    await ev(`frames.A.frameElement.style.cssText = "position:fixed;left:0;top:0;border:0;z-index:9;width:${x}px;height:${y}px"`); await schlaf(400);
  };
  const tipp = async (s) => {
    const js = s.startsWith("zeile") ? s : `q(${JSON.stringify(s)})`; await schlaf(420);
    const m = await ev(`${js}.scrollIntoView({ block: "nearest" }), mitte(${js})`);
    if (!m || !m[4]) { w.klage("nicht zu treffen: " + s); return; }
    await b.ruf("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: m[0], y: m[1] }] });
    await b.ruf("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }); await schlaf(200);
  };
  const uhr = `uhrzeit()`, auf = `blatt()`, wert = `q(".ts-sp-uhrfeld").value`, UHR = '[data-k="uhr"]', los = `zeile("Starten")`;
  try {
    for (const [name, x, y] of [["Handy", 424, 790], ["kleines Handy", 375, 667], ["Handy quer", 844, 390], ["iPad", 820, 1180]]) await w.faelle(name + ": Klassenuhr mit dem Finger", 1, async () => {
      await stelle(x, y);
      await tipp(UHR);
      await gleich("das Blatt ist offen", auf, "uhr", 500);
      await gleich("ohne Bildschirmtastatur", `frames.A.document.activeElement === q(".ts-sp-uhrfeld")`, false, 0);
      await tipp('[aria-label="+1 min"]'); await gleich("eine mehr", wert, "6", 300);
      await tipp('[aria-label="−1 min"]'); await tipp('[aria-label="−1 min"]'); await gleich("zwei weniger", wert, "4", 300);
      await tipp(".ts-sp-uhrfeld"); await gleich("getippt wird im Feld", `frames.A.document.activeElement === q(".ts-sp-uhrfeld")`, true, 300);
      await ev(`q(".ts-sp-uhrfeld").value = "12"; q(".ts-sp-uhrfeld").dispatchEvent(new frames.A.Event("input", { bubbles: true })); q(".ts-sp-uhrfeld").blur()`);
      await bleibt("der Haken der Tastatur verwirft nichts", `${auf} + " " + ${wert}`, "uhr 12", 400);
      await gleich("nichts gekürzt", `alle("#ts-sp-blatt button").filter(k => k.scrollWidth > k.clientWidth + 1 || k.getBoundingClientRect().height < 43.9).map(k => k.textContent).join()`, "", 0);
      await tipp(los); await gleich("sie läuft", `/^1[12]:/.test(${uhr})`, true, 1500);
      await gleich("auch im Saal", `wand()`, true, 1000);
      await tipp(`zeile("Beenden")`); await gleich("beendet", `wand()`, false, 1000);
      await tipp(UHR); await gleich("derselbe Knopf schließt es", auf, "", 500);
      await gleich("und startet nichts", `wand()`, false, 300);
      await ev(`frames.A.typstage.pult.blatt("uhr"); q(".ts-sp-uhrfeld").value = "5"; q(".ts-sp-uhrfeld").dispatchEvent(new frames.A.Event("input", { bubbles: true })); frames.A.typstage.pult.blatt(false)`);
    });
    for (const [x, y] of [[424, 790], [375, 667], [390, 844]]) await w.faelle(`Leiste ${x}x${y}`, 1, async () => {
      await stelle(x, y); await ev(`geh("A", 2, 1)`); await schlaf(500);
      if (!await ev(`istAn("stift")`)) await tipp('[data-k="stift"]');
      // Neben den Farben muss zu sehen sein, dass diese Folie Werte sammelt.
      await gleich("alle Knöpfe ganz im Bild", `alle(".ts-sp-leiste button").filter(k => { const r = k.getBoundingClientRect(), t = q(".ts-sp-leiste").getBoundingClientRect(); return r.right > t.right + 1 || r.left < t.left - 1 || r.bottom > t.bottom + 1 || r.width < 43.9; }).map(k => k.textContent || k.className).join()`, "", 500);
      await gleich("Werte steht da", `da('[data-k="werte"]') + k("werte").textContent + k("werte").disabled`, "true0/7Wertefalse", 0);
    });
    await w.faelle("nur Berührung: keine Tasten, Vorschau ohne Rand", 1, async () => {
      for (const [x, y] of [[424, 790], [844, 390]]) {
        await stelle(x, y); await ev(`geh("A", 2, 1)`); await schlaf(400);
        await gleich("die kleine Vorschau hat das Maß der Folie " + x, `(function () { var r = q(".ts-sp-vorbild").getBoundingClientRect(), f = q("#ts-stage").getBoundingClientRect(); return r.height > 30 && Math.abs(r.width - r.height * f.width / f.height) < 1.5; })()`, true, 500);
      }
      await tipp('[data-k="mehr"]');
      await gleich("ohne Tastatur keine Tasten", `alle("#ts-sp-blatt kbd").length > 3 && alle("#ts-sp-blatt kbd").every(t => !t.getClientRects().length)`, true, 300);
    });
    await w.faelle("Stunde als PDF: bis hier und wieder alle", 1, async () => {
      await stelle(424, 790);
      // Der Umfang steht fest da, gewählt sieht aus wie überall; Wählen allein druckt nichts.
      const umfang = `alle('#ts-sp-blatt .ts-sp-seg [data-t]').map(k => (k.getAttribute("aria-pressed") === "true" ? "*" : "") + k.textContent).join(" | ")`, teil = (t) => tipp(`#ts-sp-blatt .ts-sp-seg [data-t="${t}"]`);
      const los = `(function () { var k = q("#ts-sp-blatt .ts-kl-druck"); return k.textContent + " " + k.disabled; })()`;
      await ev(`frames.A.typstage.klasse.neu("7a")`); await gleich("Klasse", `frames.A.typstage.klasse.stand().k`, "7a", 3000);
      await ev(`geh("A", 3, 1)`); await tipp('[data-k="mehr"]'); await tipp(`zeile("Stunde als PDF")`); await schlaf(400);
      await gleich("anfangs alles", umfang, "*Alle Folien | Bis Folie 3", 500);
      await gleich("und darunter die Tat", los, "Drucken / als PDF sichern false", 0);
      await teil("bis"); await gleich("bis hier", umfang, "Alle Folien | *Bis Folie 3", 1500);
      await teil("alle"); await gleich("wieder alle", umfang, "*Alle Folien | Bis Folie 3", 1500);
      await teil("bis"); await gleich("und noch einmal bis hier", umfang, "Alle Folien | *Bis Folie 3", 1500);
      await ev(`geh("A", 2, 1)`); await gleich("weiter vorn geht auch nur bis hier", umfang, "Alle Folien | *Bis Folie 3 | Nur bis hier (2)", 1500);
      await teil("hier"); await gleich("dann gilt das", umfang, "Alle Folien | *Bis Folie 2", 1500);
    });
  } finally { await w.ende(); klagen.push(...w.klagen); }
}

(async () => {
  const nur = arg("--nur") || "", klagen = [];
  // Nacheinander sparsam, nebeneinander schnell: Jede Sprache hat ihren eigenen Browser.
  await Promise.all(["de", "en", "fr"].map(s => laeufe(s, nur, klagen)).concat(zweites(nur, klagen), handy(nur, klagen)));
  urteil("Pult-Bedienung", klagen, "getippt, gezogen und getastet, quer und hoch");
})().catch(e => { console.error(e); process.exit(1); });
