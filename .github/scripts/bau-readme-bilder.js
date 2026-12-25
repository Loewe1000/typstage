#!/usr/bin/env node
// =============================================================================
// bau-readme-bilder.js — die bewegten Bilder und das Handoutbild der README
// =============================================================================
//   node .github/scripts/bau-readme-bilder.js
//
//   assets/model.gif     drei Folien aus examples/energy-converters.typ
//   assets/deck.gif      „A complete deck“, der erste typ-Block der README
//   assets/handout.png   zwei Seiten Handout aus examples/energy-converters.typ
//
// Von Hand und auf dem Mac, wie `bau-themenbild.py`: die Themes nennen
// Schriften, die der Linux-Läufer nicht hat. Gebraucht werden Node ab 21,
// typst, Google Chrome, ffmpeg, pdftoppm und ImageMagick.
//
// Das Beispieldeck wird aus der README gelesen und nicht daneben noch einmal
// gehalten: so zeigt das Bild genau, was der Quelltext darüber setzt.
//
// `assets/speaker.png` und `assets/values.png` sind verkleinerte Aufnahmen aus
// `examples/medien/whats-new/`.
// =============================================================================
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "../..");
const TMP = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-readme-"));
const lauf = (b, ...a) => execFileSync(b, a, { stdio: ["ignore", "pipe", "pipe"] });
const toml = fs.readFileSync(path.join(WURZEL, "typst.toml"), "utf8");
const VERSION = toml.match(/^version\s*=\s*"([^"]+)"/m)[1];
const GRENZE = 1024 * 1024;   // ab hier meldet sich der Prüfer des Universe

const pakete = path.join(TMP, "pakete");
fs.mkdirSync(path.join(pakete, "preview/typstage"), { recursive: true });
fs.symlinkSync(WURZEL, path.join(pakete, "preview/typstage", VERSION));

const typst = (wurzel, quelle, ziel) => lauf("typst", "compile", "--root", wurzel,
  "--package-path", pakete, "--features", "html", quelle, ziel);

// `plan`: erst der Schritt, bei dem es losgeht, dann je Eintrag eine Haltezeit
// in Millisekunden; zwischen zwei Einträgen liegt ein Druck auf die Pfeiltaste.
async function filme(html, ziel, start, plan, { fps, farben, breite }) {
  const ordner = fs.mkdtempSync(path.join(TMP, "film-"));
  const b = await starte(chromePfad());
  try {
    await b.ruf("Emulation.setDeviceMetricsOverride",
      { width: 960, height: 540, deviceScaleFactor: 1, mobile: false });
    await b.navigiere("file://" + html);
    await schlaf(2500);
    await b.ev(`typstage.goto(${start})`);
    await schlaf(1500);
    const liste = [];
    for (let i = 0; i < plan.length; i++) {
      if (i) await b.taste("ArrowRight");
      const ende = Date.now() + plan[i];
      while (Date.now() < ende) {
        const t = Date.now();
        const datei = String(liste.length).padStart(4, "0") + ".png";
        fs.writeFileSync(path.join(ordner, datei), Buffer.from(await b.bild(), "base64"));
        await schlaf(Math.max(0, 66 - (Date.now() - t)));
        liste.push(`file '${datei}'\nduration ${(Date.now() - t) / 1000}`);
      }
    }
    fs.writeFileSync(path.join(ordner, "liste.txt"), liste.join("\n") + "\n");
  } finally { await b.ende(); }
  lauf("ffmpeg", "-y", "-v", "error", "-f", "concat", "-i", path.join(ordner, "liste.txt"),
    "-vf", `fps=${fps},scale=${breite}:-1:flags=lanczos,split[x][y];`
      + `[x]palettegen=max_colors=${farben}:stats_mode=full[p];`
      + `[y][p]paletteuse=dither=none:diff_mode=rectangle`, ziel);
}

function melde(ziel) {
  const g = fs.statSync(ziel).size;
  console.log(path.relative(WURZEL, ziel) + ": " + (g / GRENZE).toFixed(2) + " MiB");
  if (g > GRENZE) throw new Error("größer als 1 MiB: weniger Farben, Bilder oder Breite");
}

async function modell() {
  const html = path.join(TMP, "model.html"), ziel = path.join(WURZEL, "assets/model.gif");
  typst(WURZEL, path.join(WURZEL, "examples/energy-converters.typ"), html);
  await filme(html, ziel, 3, [1900, 1700, 1000, 1100, 2100, 1500],
    { fps: 10, farben: 64, breite: 700 });
  melde(ziel);
}

async function deck() {
  const readme = fs.readFileSync(path.join(WURZEL, "README.md"), "utf8");
  const block = readme.match(/^## A complete deck[\s\S]*?```typ\n([\s\S]*?)```/m);
  if (!block) throw new Error("README: kein typ-Block unter „A complete deck“");
  const quelle = path.join(TMP, "deck.typ"), html = path.join(TMP, "deck.html");
  const ziel = path.join(WURZEL, "assets/deck.gif");
  fs.writeFileSync(quelle, block[1]);
  typst(TMP, quelle, html);
  await filme(html, ziel, 2, [900, 1000, 2000, 2800, 2200],
    { fps: 15, farben: 64, breite: 800 });
  melde(ziel);
}

async function handout() {
  // Das Deck selbst bleibt, wie es ist: die Zeile kommt nur in eine Kopie.
  const text = fs.readFileSync(path.join(WURZEL, "examples/energy-converters.typ"), "utf8");
  const neu = text.replace("#show: presentation.with(", "#show: presentation.with(handout: 3,");
  if (neu === text) throw new Error("energy-converters.typ: presentation.with nicht gefunden");
  const quelle = path.join(TMP, "handout.typ"), pdf = path.join(TMP, "handout.pdf");
  fs.cpSync(path.join(WURZEL, "examples/energy-converters"),
    path.join(TMP, "energy-converters"), { recursive: true });
  fs.writeFileSync(quelle, neu);
  typst(TMP, quelle, pdf);
  // Seite 1 hat Schreiblinien und Notizen, Seite 3 den Blick ins Auto.
  for (const s of ["1", "3"])
    lauf("pdftoppm", "-r", "100", "-png", "-singlefile", "-f", s, "-l", s, pdf, path.join(TMP, "h" + s));
  const ziel = path.join(WURZEL, "assets/handout.png");
  lauf("magick", path.join(TMP, "h1.png"), path.join(TMP, "h3.png"),
    "-gravity", "north", "-crop", "100%x83%+0+0", "+repage",
    "-bordercolor", "#c9ccd1", "-border", "1", "-bordercolor", "#eceef1", "-border", "16",
    "+append", "-strip", "+dither", "-colors", "255", "PNG8:" + ziel);
  melde(ziel);
}

Promise.all([modell(), deck(), handout()])
  .then(() => 0, e => { console.error(String(e.stderr || e.stack || e)); return 1; })
  .then(code => { fs.rmSync(TMP, { recursive: true, force: true }); process.exit(code); });
