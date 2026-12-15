// pruefe-textfeld.js — schreibt man in ein `textbox()`, und bleibt es dabei?
//
//   node .github/scripts/pruefe-textfeld.js [--browser /pfad] [--bilder ordner]
//
// Im Browser, mit echten Maus- und Tastenereignissen: ob eine Taste beim
// Tippen blättert, sagt keine Datei. Mit zwei Fenstern, weil der Text zwischen
// Saal und Pult wandert.
//
// Geprüft wird:
//    1. Der Vorgabetext steht gesetzt da (Überschrift, fett, kursiv, Liste).
//    2. Ein Klick öffnet das Feld und blättert nicht.
//    3. Tippen: o, f, n, b, Leertaste, Pfeile bleiben im Feld.
//    4. Markdown wird gesetzt; HTML und Skript bleiben Text.
//    5. Tab und Eingabetaste führen Listen.
//    6. Esc, Strg+Enter und ein Klick daneben verlassen das Feld, ohne zu
//       blättern oder die Übersicht zu öffnen.
//    7. Der Text übersteht Folienwechsel und Neuladen; gleicher Name, gleicher
//       Text; die Übersicht zeigt ihn.
//    8. Ein noch nicht aufgedecktes Feld nimmt keinen Zeiger.
//    9. Die Leiste: größer, kleiner, Schriftart, Leeren mit Rückfrage.
//   10. Pult: Tippen dort erscheint im Saal und umgekehrt; ein neu geladener
//       Saal bekommt den Stand; eingefroren ändert sich im Saal nichts.
const { starte, schlaf } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };
const CHROME = arg("--browser",
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome");
const BILDER = arg("--bilder", null);

const DECK = `#import "@preview/typstage:0.5.1": *
#set text(lang: "de")
#show: presentation.with(theme: "klar", title: [Textfeld])

== Ideen
#textbox("ideen", height: 250pt, alt-font: "Courier New",
  default: "# Kopf\\n- **fett** und *schräg*\\n  - tiefer\\nein_name_bleibt <b>x</b>")

== Später
Frage.
#textbox("spaet", at: 2, height: 160pt)

== Nochmal
#textbox("ideen", height: 200pt)
`;

const fehler = [];
let anzahl = 0;
function soll(gut, was, mehr) {
  anzahl++;
  if (!gut) fehler.push(was + (mehr === undefined ? "" : " -- " + JSON.stringify(mehr)));
  console.log((gut ? "  ok    " : "  FEHLT ") + was);
}

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-textfeld-"));
  const paket = path.join(tmp, "pkg", "preview", "typstage");
  fs.mkdirSync(paket, { recursive: true });
  fs.symlinkSync(WURZEL, path.join(paket, "0.5.1"), "dir");
  fs.writeFileSync(path.join(tmp, "deck.typ"), DECK);
  const html = path.join(tmp, "deck.html");
  execFileSync("typst", ["compile", "--package-path", path.join(tmp, "pkg"),
    "--format", "html", "--features", "html", path.join(tmp, "deck.typ"), html],
    { stdio: ["ignore", "ignore", "ignore"] });

  const c = await starte(CHROME);
  let pult = null;
  const bild = async (f, name) => {
    if (!BILDER) return;
    fs.mkdirSync(BILDER, { recursive: true });
    fs.writeFileSync(path.join(BILDER, name + ".png"), Buffer.from(await f.bild(), "base64"));
  };
  const kasten = (f, wahl) => f.ev(`(function(){
    var e = document.querySelector(${JSON.stringify(wahl)});
    if (!e) return null; var r = e.getBoundingClientRect();
    return { x: r.left + r.width / 2, y: r.top + r.height / 2, w: r.width, h: r.height }; })()`);
  const klickAuf = async (f, x, y) => {
    await f.ruf("Input.dispatchMouseEvent", { type: "mouseMoved", x, y });
    await f.ruf("Input.dispatchMouseEvent",
      { type: "mousePressed", x, y, button: "left", buttons: 1, clickCount: 1 });
    await f.ruf("Input.dispatchMouseEvent",
      { type: "mouseReleased", x, y, button: "left", clickCount: 1 });
    await schlaf(150);
  };
  // `nr` ist die Folie, von eins gezählt.
  const feld = (nr, name) => `.ts-slide:nth-of-type(${nr}) .ts-textbox[data-tb-name="${name}"]`;
  const klick = async (f, wahl) => { const k = await kasten(f, wahl); await klickAuf(f, k.x, k.y); };
  const VK = { Enter: 13, Escape: 27, Tab: 9, ArrowRight: 39, ArrowLeft: 37, ArrowUp: 38,
               ArrowDown: 40, Home: 36, End: 35, PageDown: 34, Backspace: 8, " ": 32 };
  const taste = async (f, key, mod) => {
    const text = key === "Enter" ? "\r" : (key.length === 1 && !mod ? key : undefined);
    const vk = VK[key] || key.toUpperCase().charCodeAt(0);
    await f.ruf("Input.dispatchKeyEvent",
      { type: "keyDown", key, text, modifiers: mod || 0, windowsVirtualKeyCode: vk });
    await f.ruf("Input.dispatchKeyEvent",
      { type: "keyUp", key, modifiers: mod || 0, windowsVirtualKeyCode: vk });
    await schlaf(60);
  };
  const tippe = async (f, s) => { await f.ruf("Input.insertText", { text: s }); await schlaf(80); };
  const wert = (f) => f.ev(`(document.querySelector(".ts-tb-feld")||{}).value`);
  const offen = (f) => f.ev(`document.querySelectorAll(".ts-tb-feld").length`);
  const ort = (f) => f.ev(`location.hash`);
  const ansicht = (f, wahl) => f.ev(`document.querySelector(${JSON.stringify(wahl + " .ts-tb-ansicht")}).innerHTML`);
  const satz = (f, wahl) => f.ev(`document.querySelector(${JSON.stringify(wahl + " .ts-tb-ansicht")}).textContent`);
  const alles = async (f) => { await f.ev(`(function(){var t=document.querySelector(".ts-tb-feld");t.focus();t.select();})()`); };
  const knopf = async (f, schild) => {
    const k = await f.ev(`(function(){
      var b=[].slice.call(document.querySelectorAll(".ts-tb-leiste button")).filter(function(b){return b.textContent===${JSON.stringify(schild)}})[0];
      if(!b) return null; var r=b.getBoundingClientRect(); return {x:r.left+r.width/2,y:r.top+r.height/2}; })()`);
    if (k) await klickAuf(f, k.x, k.y);
    return !!k;
  };
  const uebersicht = (f) => f.ev(`!!document.getElementById("ts-overview").dataset.on`);

  try {
    await c.navigiere("file://" + html);
    await schlaf(1500);
    await c.ev("localStorage.clear()");
    await c.ruf("Page.reload", {}); await schlaf(1500);
    await taste(c, "ArrowRight"); await schlaf(900);
    const A = feld(2, "ideen");

    console.log("Satz");
    let h = await ansicht(c, A);
    soll(/ts-tb-h1">Kopf</.test(h) && /<strong>fett<\/strong>/.test(h) && /<em>schräg<\/em>/.test(h)
         && /ts-tb-li/.test(h) && /margin-left: 1.2em/.test(h), "Vorgabe als Markdown gesetzt", h);
    soll(/ein_name_bleibt &lt;b&gt;x&lt;\/b&gt;/.test(h), "Unterstriche im Wort und HTML bleiben Text", h);
    await bild(c, "1-vorgabe");

    console.log("Tippen");
    let vorher = await ort(c);
    await klick(c, A);
    soll(await offen(c) === 1, "Klick öffnet das Feld");
    soll(await ort(c) === vorher, "der Klick blättert nicht", await ort(c));
    await alles(c);
    for (const k of ["o", "f", "n", "b", "e", " ", "j", "k", "?", "1"]) await taste(c, k);
    for (const k of ["ArrowRight", "ArrowLeft", "ArrowUp", "ArrowDown", "PageDown", "Home", "End"]) await taste(c, k);
    soll(await wert(c) === "ofnbe jk?1", "Buchstaben landen im Feld", await wert(c));
    soll(await ort(c) === vorher, "keine Taste blättert", await ort(c));
    soll(!(await uebersicht(c)), "o öffnet keine Übersicht");
    soll(await c.ev("!document.fullscreenElement && !document.querySelector('#ts-clock[data-on]') && !document.documentElement.dataset.tsSchwarz"),
         "kein Vollbild, keine Uhr, kein Schwarz");

    console.log("Markdown");
    await alles(c);
    await tippe(c, "## Offen\n- **eins** *zwei* ***drei***\n3. vier \\*kein\\*\n<img src=x onerror=\"window.__x=1\"><script>window.__x=2</script>");
    await bild(c, "2-offen");
    await taste(c, "Escape");
    soll(await offen(c) === 0, "Esc verlässt das Feld");
    soll(!(await uebersicht(c)) && await ort(c) === vorher, "Esc öffnet keine Übersicht und blättert nicht");
    h = await ansicht(c, A);
    soll(/ts-tb-h2">Offen</.test(h) && /<strong>eins<\/strong> <em>zwei<\/em> <strong><em>drei<\/em><\/strong>/.test(h)
         && /<span>3\.<\/span>/.test(h) && /vier \*kein\*/.test(h), "Markdown gesetzt", h);
    soll(await c.ev(`!document.querySelector(".ts-textbox img, .ts-textbox script") && window.__x === undefined`),
         "nichts Getipptes wird zu HTML");
    soll(/<img src=x onerror=/.test(await satz(c, A)), "das Getippte steht als Text da");
    await bild(c, "3-gesetzt");

    console.log("Listen");
    await klick(c, A); await alles(c);
    await tippe(c, "- a"); await taste(c, "Enter"); await tippe(c, "b"); await taste(c, "Enter");
    await taste(c, "Tab"); await tippe(c, "c"); await taste(c, "Enter"); await taste(c, "Enter");
    await taste(c, "Tab", 8); await tippe(c, "Ende");
    soll(await wert(c) === "- a\n- b\n  - c\nEnde", "Liste läuft weiter, Tab rückt ein, leerer Punkt endet", await wert(c));
    await taste(c, "Enter", 4);
    soll(await offen(c) === 0, "Cmd+Enter verlässt das Feld");

    console.log("Klick daneben");
    await klick(c, A);
    await klickAuf(c, 1500, 860);
    soll(await offen(c) === 0 && await ort(c) === vorher, "Klick daneben schließt und blättert nicht", await ort(c));
    await klickAuf(c, 1500, 860); await schlaf(900);
    soll(await ort(c) === "#slide-3", "der nächste Klick blättert", await ort(c));

    console.log("Später aufgedeckt");
    const S = feld(3, "spaet");
    soll(await c.ev(`getComputedStyle(document.querySelector(${JSON.stringify(S)})).pointerEvents`) === "none",
         "unsichtbares Feld nimmt keinen Zeiger");
    await klick(c, S); await schlaf(900);
    soll(await offen(c) === 0 && await ort(c) === "#slide-3-2", "Klick darauf blättert", await ort(c));
    await klick(c, S);
    soll(await offen(c) === 1 && await ort(c) === "#slide-3-2", "aufgedeckt nimmt es den Klick");
    await tippe(c, "spät");
    // Folienwechsel von außen, während das Feld offen ist (so kommt er vom Pult).
    await c.ev("location.hash = '#slide-4'"); await schlaf(1100);
    soll(await offen(c) === 0, "ein Folienwechsel schließt das Feld");

    console.log("Bleiben");
    soll(/Ende/.test(await satz(c, feld(4, "ideen"))), "gleicher Name, gleicher Text");
    await taste(c, "ArrowLeft"); await taste(c, "ArrowLeft"); await taste(c, "ArrowLeft"); await schlaf(900);
    soll(await ort(c) === "#slide-2" && /Ende/.test(await satz(c, A)), "Text übersteht den Folienwechsel", await ort(c));
    await c.ruf("Page.reload", {}); await schlaf(1800);
    soll(/Ende/.test(await satz(c, A)) && /spät/.test(await satz(c, S)), "Text übersteht das Neuladen");
    await taste(c, "o"); await schlaf(600);
    soll(await c.ev(`/Ende/.test(document.getElementById("ts-overview").textContent) && !document.querySelector("#ts-overview .ts-tb-feld")`),
         "die Übersicht zeigt den Text");
    await bild(c, "4-uebersicht");
    await taste(c, "o"); await schlaf(300);

    console.log("Leiste");
    const px = () => c.ev(`parseFloat(getComputedStyle(document.querySelector(${JSON.stringify(A + " .ts-tb")})).fontSize)`);
    await klick(c, A);
    const g0 = await px();
    await knopf(c, "A+"); const g1 = await px();
    await knopf(c, "A−"); await knopf(c, "A−"); const g2 = await px();
    soll(g1 > g0 * 1.05 && g2 < g0 * 0.95 && await offen(c) === 1, "A+ und A− ändern die Größe", [g0, g1, g2]);
    const f = () => c.ev(`getComputedStyle(document.querySelector(${JSON.stringify(A + " .ts-tb-feld")})).fontFamily`);
    const f0 = await f(); await knopf(c, "Aa"); const f1 = await f();
    soll(/avenir/i.test(f0) && /courier/i.test(f1), "Aa wechselt die Schrift", [f0, f1]);
    await bild(c, "5-leiste");
    await knopf(c, "Leeren");
    soll(/Ende/.test(await wert(c)), "Leeren fragt erst");
    await knopf(c, "Wirklich leeren?");
    soll(/^# Kopf/.test(await wert(c)), "zweiter Druck stellt die Vorgabe her", await wert(c));
    await knopf(c, "Aa"); await knopf(c, "A+");
    await knopf(c, "Fertig");
    soll(await offen(c) === 0, "Fertig verlässt das Feld");
    soll(await c.ev(`Object.keys(localStorage).filter(k => /typstage:text:.*:ideen$/.test(k)).length`) === 0,
         "Vorgabezustand hinterlässt nichts im Speicher");

    console.log("Eingabetaste");
    await c.ev(`document.querySelector(${JSON.stringify(A)}).focus()`);
    await taste(c, "Enter");
    soll(await offen(c) === 1 && !/\n$/.test(await wert(c)), "Enter auf dem Feld öffnet es");
    await taste(c, "Escape");
    await taste(c, "ArrowRight"); await schlaf(900);
    soll(await ort(c) === "#slide-3", "nach Esc blättern die Pfeile wieder", await ort(c));
    await taste(c, "ArrowLeft"); await schlaf(900);

    console.log("Pult");
    await taste(c, "n");
    pult = await c.zweites();
    await pult.ruf("Emulation.setDeviceMetricsOverride",
      { width: 1500, height: 900, deviceScaleFactor: 1, mobile: false });
    await schlaf(3000);
    const buehne = "#ts-stage " + A;
    const pOrt = await ort(c);
    await klick(pult, buehne);
    soll(await offen(pult) === 1, "am Pult öffnet ein Klick das Feld");
    await alles(pult); await tippe(pult, "# Vom Pult\n- live");
    for (const k of ["o", "b", "e", " "]) await taste(pult, k);
    await taste(pult, "ArrowRight"); await schlaf(500);
    soll(/Vom Pult/.test(await satz(c, A)) && /ts-tb-h1/.test(await ansicht(c, A)), "der Saal zeigt es gesetzt, während getippt wird");
    soll(await ort(c) === pOrt && !(await uebersicht(pult))
         && await c.ev("!document.documentElement.dataset.tsSchwarz"), "Tasten am Pult bleiben im Feld");
    soll(await pult.ev(`document.querySelectorAll("#ts-ink path, #ts-ink polyline").length`) === 0,
         "der Klick zeichnet nicht");
    await bild(pult, "6-pult-offen"); await bild(c, "7-saal-live");
    await taste(pult, "Escape");
    await klick(c, A); await alles(c); await tippe(c, "aus dem Saal"); await taste(c, "Escape");
    await schlaf(300);
    soll(/aus dem Saal/.test(await satz(pult, buehne)), "Text aus dem Saal erscheint am Pult");
    // Eingefroren.
    await taste(pult, "e"); await schlaf(300);
    await klick(pult, buehne); await alles(pult); await tippe(pult, "heimlich"); await schlaf(400);
    soll(!/heimlich/.test(await satz(c, A)), "eingefroren zeigt der Saal nichts Neues");
    await taste(pult, "Escape"); await taste(pult, "e"); await schlaf(400);
    soll(/heimlich/.test(await satz(c, A)), "nach dem Auftauen steht es da");
    // Ein Saal ohne seinen Speicher bekommt den Stand vom Pult.
    await c.ev("localStorage.clear()");
    await pult.ev("1");
    await c.ruf("Page.reload", {}); await schlaf(3500);
    soll(/heimlich/.test(await satz(c, A)), "neu geladener Saal bekommt den Stand vom Pult", await satz(c, A));
    await bild(pult, "8-pult");

    for (const [wer, f] of [["Saal", c], ["Pult", pult]]) {
      const k = await f.ev("typstage.pruef.fehler()");
      soll(!k || !k.length, "keine Laufzeitfehler: " + wer, k);
    }
  } finally {
    if (pult) await pult.ende();
    await c.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  console.log(fehler.length ? "\n" + fehler.length + " von " + anzahl + " fehlgeschlagen:\n- " + fehler.join("\n- ")
                            : "\nalle " + anzahl + " Proben bestanden");
  process.exit(fehler.length ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });
