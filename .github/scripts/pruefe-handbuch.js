// pruefe-handbuch.js — sagen die Handbücher über das Paket, was stimmt?
//
//   node .github/scripts/pruefe-handbuch.js
//
// `pruefe-beispiele.py` übersetzt jedes Beispiel. Ob der Satz daneben stimmt,
// sieht es nicht: „// Schritt 1" stand lange neben einem Stichpunkt, der auf
// Schritt 2 kommt, und neun Themes kamen in keinem der beiden Handbücher vor.
//
//  1  Jedes Theme steht in beiden Handbüchern und im README.
//  2  Jede Ausfuhr aus `lib.typ` steht im README und in den Handbüchern, dort
//     im Text oder in der Referenz.
//  3  Die Adresse eines Schritts heißt `#slide-3-2`, nicht mehr `#12`.
//  4  Das englische Handbuch führt auf die englische Beispielübersicht.
//  5  Eine Zahl hinter einem Beispiel -- `// Schritt 3`, `// step 3`, `// 3` --
//     ist der Schritt, auf dem das Stück im Browser wirklich erscheint.
//  6  Ein Element in einem anderen wartet auf das äußere.
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const lies = (p) => fs.readFileSync(path.join(WURZEL, p), "utf8");
const BUECHER = ["docs/content.typ", "docs/content-en.typ"];

const fehler = [];
let anzahl = 0;
function soll(gut, was, mehr) {
  anzahl++;
  if (!gut) fehler.push(was + (mehr === undefined ? "" : " -- " + JSON.stringify(mehr)));
  console.log((gut ? "  ok    " : "  FEHLT ") + was);
}
const kommtVor = (name, text) => new RegExp(`(?<![\\w-])${name}(?![\\w-])`).test(text);

// ── Text gegen Quelle ─────────────────────────────────────────────────────
// Die Schlüssel eines Dictionarys auf oberster Ebene: zwei Zeichen eingerückt.
function themenAus(datei, name) {
  const t = lies(datei), an = t.indexOf(`\n#let ${name} = (`);
  if (an < 0) throw new Error(`${datei} ohne ${name}`);
  return [...t.slice(an, t.indexOf("\n)", an)).matchAll(/^  ([a-z]+): (?:schul-)?theme\(/gm)].map((m) => m[1]);
}
const themen = [...themenAus("src/themes.typ", "themes"), ...themenAus("src/looks.typ", "schul-themes")];
if (themen.length < 14) throw new Error("zu wenige Themes gelesen: " + themen);

const lib = lies("src/lib.typ").replace(/\/\/.*/g, "");
const ausfuhren = [...lib.matchAll(/#import "([^"]+)":\s*(\([^()]*\)|[^\n]+)/g)]
  .flatMap((m) => [...m[2].matchAll(/[a-z][a-z0-9-]*/g)].map((n) => [n[0], m[1]]));

for (const datei of [...BUECHER, "README.md"]) {
  const text = lies(datei);
  // Als Code geschrieben: „atlas" und „default" sind auch gewöhnliche Wörter.
  const fehlt = themen.filter((n) => !new RegExp("`(themes\\.)?" + n + "`").test(text) && !text.includes(`"${n}"`)
    && !text.includes(`themes.${n}`));
  soll(!fehlt.length, `${datei}: alle ${themen.length} Themes kommen vor`, fehlt);
  // Ein ganzes Modul in der Referenz nennt, was darin steht.
  const module = [...text.matchAll(/#show-module\(read\("\.\.\/src\/([^"]+)"\)([^]*?)\n\n/g)]
    .filter((m) => !m[2].includes("only:")).map((m) => m[1]);
  const ohne = ausfuhren.filter(([n, m]) => !kommtVor(n, text) && !module.includes(m)).map(([n]) => n);
  soll(!ohne.length, `${datei}: jede Ausfuhr kommt vor`, ohne);
  // Ausgenommen der Satz, der die alte Schreibweise als alte nennt.
  const alt = text.split("\n").filter((z) => /`#\d+`/.test(z) && !/0\.1\.2/.test(z));
  soll(!alt.length, `${datei}: keine Schrittadresse in der alten Schreibweise`, alt);
}
const ziel = (lies("docs/manual-en.typ").match(/name: "Examples", url: "([^"]+)"/) || [])[1] || "";
soll(ziel.endsWith("/beispiele/en.html"), "das englische Handbuch führt auf die englischen Beispiele", ziel);

// ── Schrittzahlen gegen den Browser ───────────────────────────────────────
const ZAHL = /\/\/\s*(?:(?:Schritt|step)\s+)?(\d+)\s*$/;
const INNEN = /#anim\(at: 3\)\[.*#anim\(at: 1\)/;
function beispiele(buch) {
  return [...lies(buch).matchAll(/```typ\n([^]*?)```/g)].map((m) => {
    const code = m[1].replace(/^ {2}/gm, (e) => (/^\S/m.test(m[1].trimEnd()) ? e : ""));
    return { code, innen: INNEN.test(code),
             zahlen: code.split("\n").map((z) => ZAHL.exec(z)).filter(Boolean).map((z) => +z[1]) };
  }).filter((b) => b.zahlen.length || b.innen);
}

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-handbuch-"));
  let b;
  try {
    const paket = path.join(tmp, "pkg", "preview", "typstage");
    fs.mkdirSync(paket, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(paket, "0.6.0"), "dir");
    b = await starte(chromePfad());
    for (const buch of BUECHER) {
      const liste = beispiele(buch);
      soll(liste.filter((e) => e.zahlen.length).length >= 4 && liste.some((e) => e.innen),
        `${buch}: Beispiele mit Schrittzahlen gefunden`, liste.length);
      // Eine leere Folie dazwischen: gleiche Morph-Namen zweier Beispiele
      // stünden sonst auf Nachbarfolien und bildeten eine Kette.
      let deck = '#import "@preview/typstage:0.6.0": *\n#show: presentation.with()\n';
      for (const e of liste) deck += "\n== Dazwischen\n" + (/^== /m.test(e.code) ? "" : "== Beispiel\n") + e.code + "\n";
      fs.writeFileSync(path.join(tmp, "deck.typ"), deck);
      execFileSync("typst", ["compile", "--features", "html", "--format", "html",
        "--package-path", path.join(tmp, "pkg"), path.join(tmp, "deck.typ"), path.join(tmp, "deck.html")], { stdio: "pipe" });
      await b.navigiere("file://" + path.join(tmp, "deck.html"));
      await schlaf(1500);
      for (const [i, e] of liste.entries()) {
        const n = 2 * i + 1;
        const schritte = JSON.parse(await b.ev(`(async () => {
          const s = typstage.slides[${n}], els = [...s.querySelectorAll(".ts-el")], erste = els.map(() => 0);
          for (let k = 0; k < typstage.steps.length; k++) {
            if (typstage.steps[k].slide !== ${n}) continue;
            typstage.goto(k, true);
            await new Promise((r) => setTimeout(r, 120));
            els.forEach((el, i) => {
              let o = 1;
              for (let p = el; p && p !== s; p = p.parentElement) o *= +getComputedStyle(p).opacity;
              if (!erste[i] && o > .5 && getComputedStyle(el).visibility !== "hidden") erste[i] = typstage.steps[k].step;
            });
          }
          return JSON.stringify(erste);
        })()`));
        const zeile = e.code.split("\n").find((z) => ZAHL.test(z) || INNEN.test(z)).trim().slice(0, 50);
        if (e.innen) soll(schritte.length === 2 && schritte.every((x) => x === 3),
          `${buch}: das innere wartet auf das äußere`, schritte);
        // Gezählt wird, was erst später erscheint; was von Anfang an steht,
        // trägt im Handbuch keine Zahl. Ein Stück in einer Kachel erscheint
        // mit ihr und zählt nicht doppelt.
        const da = schritte.filter((x) => x > 1);
        const gemessen = da.filter((x, i) => da.indexOf(x) === i);
        if (e.zahlen.length) soll(JSON.stringify(gemessen) === JSON.stringify(e.zahlen),
          `${buch}: Schritte zu „${zeile}“`, { handbuch: e.zahlen, browser: gemessen });
      }
    }
  } finally {
    if (b) await b.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  console.log(fehler.length ? `\n${fehler.length} von ${anzahl} fehlgeschlagen:\n- ` + fehler.join("\n- ")
                            : `\nalle ${anzahl} Punkte in Ordnung`);
  process.exit(fehler.length ? 1 : 0);
})().catch((e) => { console.error(e.stderr ? String(e.stderr) : e); process.exit(1); });
