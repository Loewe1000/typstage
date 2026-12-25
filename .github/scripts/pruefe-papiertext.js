// pruefe-papiertext.js — steht der Text eines Felds auf Papier da, wo er im
// Browser steht?
//
//   node .github/scripts/pruefe-papiertext.js [--browser /pfad] [--bilder ordner]
//
// Im PDF einer Stunde liegen Striche auf dem Text. Der Kreis sitzt nur um das
// richtige Wort, wenn beide Seiten jede Zeile gleich hoch setzen und an
// derselben Stelle umbrechen. Der Browser rechnet nach dem Stilblatt, Papier
// nach `md-satz(wie-browser: true)`; nichts verbindet die beiden außer dieser
// Probe.
//
// Dasselbe Feld in allen Themes, einmal als Bild aus dem Browser und einmal aus
// Typst, beide mit zwei Bildpunkten je pt. Gelesen werden die dunklen Zeilen im
// Kasten: wo jede beginnt und wie weit sie nach rechts reicht.
//
//   1. Je Theme: gleich viele Zeilen, jede beginnt höchstens 2,5pt daneben und
//      endet höchstens 3pt daneben. Ein anderer Umbruch versetzt ein ganzes
//      Wort und liegt weit darüber.
//   2. Dasselbe mit einer Schrift, die beide Seiten sicher haben. Diese Zeile
//      läuft auf jedem Rechner.
//   3. Ein im Vortrag geschriebener Text, zwei Stufen größer, in der zweiten
//      Schrift: aus der Ablage des Browsers und aus dem Dokument der Klasse.
//   4. Wörter, länger als die Zeile, in Text, Überschrift, Liste und Fett, mit
//      und ohne Bindestrich, und Listen mit zweistelligen Nummern.
//
// Ein Theme, dessen Schrift nur eine der beiden Seiten hat, wird übersprungen
// und genannt: dort messen beide Bilder verschiedene Buchstaben.
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };
const BILDER = arg("--bilder", null);
const HOCH = 2.5, QUER = 3;

const TEXT = "# Kopf hier\n- **fett** und *schräg*\n  - tiefer\nEine lange Zeile, die über den "
  + "ganzen Kasten hinausläuft und deshalb umbricht, damit man sieht, ob beide an derselben "
  + "Stelle umbrechen und wo die nächste steht.\n\n## Zweite\n1. erster Punkt, der so lang ist, "
  + "dass auch er in die zweite Zeile reicht und dort unter seinem Anfang weitergeht, nicht unter "
  + "der Zahl\n2. zweiter Punkt\nEnde";
const WORT = "Donaudampfschifffahrtselektrizitätenhauptbetriebswerkbauunterbeamtengesellschaft";
const LANG = {
  "langes Wort": `${WORT}${WORT}\nund davor ${WORT}${WORT} und danach\nEnde`,
  "langes Wort in der Überschrift": `# ${WORT}\n## und ${WORT}ohnegleichen\nEnde\n- eins\n- zwei`,
  "langes Wort in der Liste, fett": `- **${WORT}${WORT}**\n  - tiefer **${WORT}** hier\nmit *${WORT}${WORT}* schräg`,
  "langes Wort mit Bindestrich": `Der Donau-${WORT}${WORT} fuhr\nund das Mathematik-Unterrichts-Vorbereitungs-Arbeitsblatt-Archiv-Verzeichnis-der-Klasse-Sieben\n- eins\nEnde`,
  "lange Adresse": `Siehe https://www.beispiel.example/materialien/klasse-7/${WORT}/uebungsblatt_zur_wiederholung_der_bruchrechnung.html?seite=12&ansicht=druck und\n# https://www.beispiel.example/${WORT}\nzwei\ndrei\nEnde`,
  "zweistellige Nummern": "8. acht\n9. neun\n10. zehn, und so lang, dass dieser Punkt in die zweite Zeile reicht und dort unter seinem Anfang weitergeht\n11. elf\n100. hundert\nEnde",
};
const KURZ = "## Größer\nEin Satz, der in zwei Stufen größer dasteht und in der zweiten Schrift "
  + "gesetzt ist, damit auch er umbricht.\n- eins\n- zwei";

const fehler = [];
let anzahl = 0;
function soll(gut, was, mehr) {
  anzahl++;
  if (!gut) fehler.push(was + (mehr === undefined ? "" : " -- " + JSON.stringify(mehr)));
  console.log((gut ? "  ok    " : "  FEHLT ") + was + (gut || !mehr ? "" : "  " + JSON.stringify(mehr)));
}

// Läuft im Browser: der kann PNG lesen, node allein nicht.
const LESEN = `async function lesen(b64, x, y, w, h) {
  var bild = new Image();
  bild.src = "data:image/png;base64," + b64;
  await bild.decode();
  var c = document.createElement("canvas");
  c.width = bild.width; c.height = bild.height;
  var g = c.getContext("2d", { willReadFrequently: true });
  g.drawImage(bild, 0, 0);
  x = Math.round(x) + 2; y = Math.round(y) + 2; w = Math.round(w) - 4; h = Math.round(h) - 4;
  var d = g.getImageData(x, y, w, h).data, zeilen = [], lauf = null;
  for (var j = 0; j < h; j++) {
    var rechts = -1;
    for (var i = 0; i < w; i++) {
      var p = (j * w + i) * 4;
      if (d[p] + d[p + 1] + d[p + 2] < 330) rechts = i;
    }
    if (rechts >= 0) {
      if (!lauf) zeilen.push(lauf = { oben: j / 2, rechts: 0 });
      lauf.rechts = Math.max(lauf.rechts, rechts / 2);
    } else lauf = null;
  }
  return zeilen;
}`;

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-papiertext-"));
  const paket = path.join(tmp, "pkg", "preview", "typstage");
  fs.mkdirSync(paket, { recursive: true });
  fs.symlinkSync(WURZEL, path.join(paket, "0.7.0"), "dir");
  const typst = (...a) => execFileSync("typst", a, { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] });
  const feld = (name, vorgabe, dazu) => `#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
#show: presentation.with(theme: sys.inputs.th, title: [T])
== Probe
#textbox("${name}", height: 330pt, fill: white, color: black, stroke: none,
  radius: 0pt, size: 17pt, ${dazu}default: ${JSON.stringify(vorgabe)})
`;
  const c = await starte(arg("--browser", chromePfad()));
  // Zwei Bildpunkte je pt der Folie, 841.89 x 473.56.
  await c.ruf("Emulation.setDeviceMetricsOverride",
    { width: 1684, height: 947, deviceScaleFactor: 1, mobile: false });

  // Hat dieser Browser die Schrift? Eine fehlende fällt auf die Art dahinter
  // zurück, und dann ist die Breite mit zwei verschiedenen Arten verschieden.
  const hat = (name) => c.ev(`(function () {
    var g = document.createElement("canvas").getContext("2d");
    function breit(art) { g.font = "40px " + JSON.stringify(${JSON.stringify(name)}) + "," + art;
      return g.measureText("Hamburgefonstiv 0123 mmmmm iiiii").width; }
    return breit("monospace") === breit("serif") && breit("serif") === breit("cursive"); })()`);
  await c.navigiere("data:text/html,<meta charset=utf-8>");
  const beiTypst = new Set(typst("fonts").split("\n").map(s => s.trim().toLowerCase()));

  // `eingabe`: Dokument der Klasse für Papier. `ablage`: was im Browser steht.
  async function vergleiche(titel, theme, quelle, eingabe, ablage) {
    const datei = path.join(tmp, titel.replace(/\W+/g, "-"));
    fs.writeFileSync(datei + ".typ", quelle);
    const kopf = ["compile", "--package-path", path.join(tmp, "pkg"), "--input", "th=" + theme];
    typst(...kopf, "--format", "html", "--features", "html", datei + ".typ", datei + ".html");
    typst(...kopf, "--ppi", "144", "--input", "typstage-annotations=" + JSON.stringify(eingabe),
      datei + ".typ", datei + "-{p}.png");
    const url = "file://" + datei + ".html#2";
    await c.navigiere(url);
    if (ablage) {
      await c.ev(`localStorage.setItem("typstage:text:" + location.pathname + ":" + ${
        JSON.stringify(ablage.name)}, ${JSON.stringify(JSON.stringify(ablage.stand))})`);
      await c.navigiere("about:blank");
      await c.navigiere(url);
    }
    await c.ev("document.fonts.ready.then(function () { return 1; })");
    await schlaf(700);
    const k = await c.ev(`(function () {
      var r = document.querySelector(".ts-textbox").getBoundingClientRect(),
          s = document.getElementById("ts-stage").getBoundingClientRect(),
          a = document.querySelector(".ts-textbox .ts-tb-ansicht div");
      return { x: r.left, y: r.top, w: r.width, h: r.height, sx: s.left, sy: s.top,
               sw: s.width, schrift: getComputedStyle(a).fontFamily }; })()`);
    // Die erste Schrift des Stapels, die jede Seite hat, muss dieselbe sein.
    const stapel = k.schrift.split(",").map(s => s.trim().replace(/^"|"$/g, ""));
    let hier = null, dort = null;
    for (const s of stapel.slice(0, -1)) {
      if (!hier && await hat(s)) hier = s;
      if (!dort && beiTypst.has(s.toLowerCase())) dort = s;
    }
    if (!hier || !dort || hier.toLowerCase() !== dort.toLowerCase()) {
      console.log(`  --    ${titel}: übersprungen, Browser ${hier || "ohne"}, Typst ${dort || "ohne"} (${stapel[0]})`);
      return false;
    }
    const web = await c.bild(), typ = fs.readFileSync(datei + "-2.png").toString("base64");
    if (BILDER) {
      fs.mkdirSync(BILDER, { recursive: true });
      fs.writeFileSync(path.join(BILDER, path.basename(datei) + "-web.png"), Buffer.from(web, "base64"));
      fs.copyFileSync(datei + "-2.png", path.join(BILDER, path.basename(datei) + "-papier.png"));
    }
    const lies = (b, x, y) => c.ev(`(${LESEN})(${JSON.stringify(b)},${x},${y},${k.w},${k.h})`);
    const a = await lies(web, k.x, k.y), b = await lies(typ, k.x - k.sx, k.y - k.sy);
    const n = Math.min(a.length, b.length);
    const hoch = Math.max(0, ...a.slice(0, n).map((z, i) => Math.abs(z.oben - b[i].oben)));
    const quer = Math.max(0, ...a.slice(0, n).map((z, i) => Math.abs(z.rechts - b[i].rechts)));
    soll(Math.abs(k.sw - 1684) < 2 && a.length >= 6 && a.length === b.length && hoch <= HOCH && quer <= QUER,
      `${titel} (${hier}): ${a.length} Zeilen, höchstens ${hoch.toFixed(1)}pt hoch, ${quer.toFixed(1)}pt quer`,
      { zeilen: [a.length, b.length], buehne: k.sw, hoch, quer, web: a, papier: b });
    return true;
  }

  const leer = { v: 1, art: "typstage-klasse" };
  fs.writeFileSync(path.join(tmp, "namen.typ"),
    '#import "@preview/typstage:0.7.0": themes\n#metadata(themes.keys().filter(n => n != "legacy")) <namen>');
  const themes = JSON.parse(typst("query", "--package-path", path.join(tmp, "pkg"),
    path.join(tmp, "namen.typ"), "<namen>", "--field", "value", "--one"));
  console.log("1 — je Theme");
  soll(themes.length >= 13, `${themes.length} Themes gefunden`, themes);
  let gemessen = 0;
  for (const t of themes) if (await vergleiche(t, t, feld("a", TEXT, ""), leer)) gemessen++;
  console.log(`        ${gemessen} von ${themes.length} gemessen`);

  console.log("2 — eine Schrift, die beide haben");
  const sicher = [];
  for (const s of ["Arial", "Liberation Sans", "DejaVu Sans", "Courier New", "Georgia",
                   "Liberation Serif", "DejaVu Serif"]) {
    if (beiTypst.has(s.toLowerCase()) && await hat(s)) sicher.push(s);
  }
  soll(sicher.length > 0, "eine gemeinsame Schrift gefunden: " + sicher.join(", "));
  if (sicher.length) {
    soll(await vergleiche("gemeinsame Schrift", "legacy.plain",
      feld("a", TEXT, `font: "${sicher[0]}", `), leer), "die gemeinsame Schrift wurde gemessen");
    console.log("3 — geschrieben, größer, zweite Schrift");
    const stand = { t: KURZ, z: 2, f: 1 };
    const zweite = sicher[sicher.length > 1 ? 1 : 0];
    soll(await vergleiche("geschrieben", "legacy.plain",
      feld("b", "Vorgabe", `font: "${sicher[0]}", alt-font: "${zweite}", `),
      { ...leer, texte: { b: stand } }, { name: "b", stand }), "der geschriebene Text wurde gemessen");
    console.log("4 — lange Wörter und Nummern");
    for (const n in LANG) await vergleiche(n, "legacy.plain", feld("a", LANG[n], `font: "${sicher[0]}", `), leer);
  }

  await c.ende();
  fs.rmSync(tmp, { recursive: true, force: true });
  console.log(`\n${anzahl} Angaben, ${fehler.length} Fehler`);
  if (fehler.length) { for (const f of fehler) console.log("  - " + f.slice(0, 300)); process.exit(1); }
  process.exit(0);
})().catch(e => { console.error(e.stderr || e); process.exit(1); });
