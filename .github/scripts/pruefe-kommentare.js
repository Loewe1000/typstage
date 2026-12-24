// pruefe-kommentare.js — die ausgelieferte Laufzeit ist der Quelltext ohne Kommentare
//
// `src/config.typ` nimmt beim Übersetzen ganze Kommentarzeilen und die Einrückung
// aus JS und CSS. Das macht ein regulärer Ausdruck, und der kennt keine
// Template-Literale: Eine Zeile darin, die mit `//` beginnt, wäre für ihn auch
// ein Kommentar, und ihre Einrückung, die zum Inhalt gehört, fiele weg. Hier
// zerlegt ein Parser beide Fassungen, und sie müssen dieselbe Folge von Zeichen
// ergeben, samt der Zeilenumbrüche, an denen JavaScript Semikola einsetzt.
//
//   node .github/scripts/pruefe-kommentare.js
//
// Der Parser ist acorn, das node in sich trägt; er liegt hinter
// `--expose-internals`, darum ruft sich das Skript einmal selbst.
const { spawnSync, execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");
if (!process.execArgv.includes("--expose-internals")) {
  process.exit(spawnSync(process.execPath, ["--expose-internals", __filename], { stdio: "inherit" }).status);
}
const acorn = require("internal/deps/acorn/acorn/dist/acorn");
const WURZEL = path.resolve(__dirname, "..", "..");
const VERSION = /^version *= *"(.*)"/m.exec(fs.readFileSync(path.join(WURZEL, "typst.toml"), "utf8"))[1];

let angaben = 0;
const fehler = [];
const soll = (gut, was) => { angaben++; if (!gut) fehler.push(was); };

// Die Zeichenfolge eines Skripts. `umbruch`: steht davor ein Zeilenende?
function zeichen(quelle, name) {
  const liste = [], kommentare = [];
  try {
    acorn.parse(quelle, { ecmaVersion: "latest", onToken: liste, onComment: kommentare });
  } catch (e) { fehler.push(name + ": lässt sich nicht lesen, " + e.message); return null; }
  let ende = 0;
  return { kommentare, folge: liste.map((t) => {
    const w = t.value && t.value.pattern !== undefined ? t.value.pattern + "/" + t.value.flags : t.value;
    const e = [t.type.label, w === undefined ? "" : String(w), ende === 0 || /\n/.test(quelle.slice(ende, t.start))];
    ende = t.end;
    return { e, pos: t.start };
  }) };
}
const zeile = (q, pos) => q.slice(0, pos).split("\n").length;

function vergleicheJs(name, quelle, raus) {
  const a = zeichen(quelle, name + " (Quelle)"), b = zeichen(raus, name + " (ausgeliefert)");
  if (!a || !b) return;
  soll(a.folge.length > 200, name + ": die Quelle ist leer?");
  const i = a.folge.findIndex((t, i) => !b.folge[i] || t.e.join("\0") !== b.folge[i].e.join("\0"));
  soll(i < 0 && a.folge.length === b.folge.length, name + ": weicht ab bei Zeile "
    + (i < 0 ? "?" : zeile(quelle, a.folge[i].pos)) + ", " + JSON.stringify(i < 0 ? [] : [a.folge[i].e, (b.folge[i] || {}).e]).slice(0, 300));
  // Und die Kommentare sind wirklich fort: keine Zeile, die nur einer ist.
  const rest = b.kommentare.filter((k) => k.type === "Line" && /(^|\n)[ \t]*$/.test(raus.slice(0, k.start)));
  soll(!rest.length, name + ": " + rest.length + " Kommentarzeilen stehen noch da");
  soll(!/^[ \t]/m.test(raus), name + ": eingerückte Zeilen stehen noch da");
}
// Sieht der Vergleich eine Einrückung, die zum Inhalt gehört? Sonst wäre oben
// alles gleich, ohne dass es etwas hieße.
for (const probe of ["a = `x\n  y`;", "a = 'x\\\n  y';", "a = `x${1}\n\ty`;"]) {
  const [a, b] = [probe, probe.replace(/^[ \t]+/gm, "")].map((q) => JSON.stringify(zeichen(q, "Probe").folge.map((t) => t.e)));
  soll(a !== b, "der Vergleich übersieht die Einrückung in " + JSON.stringify(probe));
}

// Ein Stilblatt in Stücke, wie die Norm es liest: Zeichenketten und `url(…)`
// ganz, Kommentare als solche. Zurück kommt es ohne Kommentare, Leerzeilen und
// Einrückung; ein Umbruch in einer Zeichenkette wird zum Zeichen, damit die
// Einrückung dahinter als Inhalt zählt.
function cssOhne(q) {
  let kommentarzeilen = 0;
  const t = q.replace(/"(?:[^"\\\n]|\\[\s\S])*"|'(?:[^'\\\n]|\\[\s\S])*'|url\([^"')]*\)|\/\*[\s\S]*?\*\//g, (m, pos) => {
    if (!m.startsWith("/*")) return m.replace(/\n/g, "\u2424");
    if (/(^|\n)[ \t]*$/.test(q.slice(0, pos)) && /^[ \t]*(\n|$)/.test(q.slice(pos + m.length))) kommentarzeilen++;
    return "";
  });
  return { text: t.split("\n").map((z) => z.trim()).filter(Boolean).join("\n"), kommentarzeilen };
}

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-kommentare-"));
try {
  // ── Was das Paket herausgibt, Datei für Datei ─────────────────────────────
  const lies = (f) => fs.readFileSync(path.join(WURZEL, "assets", f), "utf8");
  const BOOT = ["geogebra-boot.js", "desmos-boot.js", "model-boot.js"];
  const pk = path.join(tmp, "pk", "preview", "typstage");
  fs.mkdirSync(pk, { recursive: true });
  fs.symlinkSync(WURZEL, path.join(pk, VERSION));
  const typst = (datei, inhalt, ...a) => {
    fs.writeFileSync(path.join(tmp, datei), inhalt);
    return execFileSync("typst", [...a.slice(0, 1), "--package-path", path.join(tmp, "pk"), "--root", tmp, ...a.slice(1)],
      { encoding: "utf8", maxBuffer: 1e9, stdio: ["ignore", "pipe", "pipe"] });
  };
  const P = `@preview/typstage:${VERSION}`;
  const deck = (assets) => `#import "${P}": *
#show: presentation.with(title: [Kommentare]${assets})
== A
#geogebra(<g>, height: 3cm)
== B
#desmos(<d>, api-key: demo-key, height: 3cm)
== C
#model(<m>, shape((0, 0), (1, 0), (0, 1), fill: red), height: 3cm)
`;
  const auf = (t) => t.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, "&");
  const dateien = JSON.parse(typst("f.typ", `#import "${P}": runtime-files\n#metadata(runtime-files) <f>`,
    "query", path.join(tmp, "f.typ"), "<f>", "--field", "value", "--one"));
  soll(dateien.map((d) => d.name).join() === `typstage-${VERSION}.css,typstage-${VERSION}.js`, "runtime-files: andere Namen");
  const css = dateien[0].content, js = dateien[1].content;

  vergleicheJs("typstage.js", lies(`typstage-${VERSION}.js`), js);
  const ca = cssOhne(lies(`typstage-${VERSION}.css`)), cb = cssOhne(css);
  soll(ca.text === cb.text, "typstage.css: das Stilblatt ist nicht dasselbe");
  // Die eine erste Zeile ist der Verweis auf die Quelle; sie bleibt.
  soll(!/^[ \t]/m.test(css), "typstage.css: eingerückte Zeilen stehen noch da");
  soll(cssOhne('a{content:"x\\\n  y"}').text !== cssOhne('a{content:"x\\\ny"}').text, "der Vergleich übersieht die Einrückung in einer CSS-Zeichenkette");
  soll(cb.kommentarzeilen <= 1, "typstage.css: " + cb.kommentarzeilen + " Kommentarzeilen stehen noch da");
  for (const [n, t] of [["css", css], ["js", js]]) {
    soll(t.startsWith(`/*! typstage ${VERSION}, MIT.`), n + ": die Kopfzeile fehlt");
    soll(!/<\/(script|style)/i.test(t), n + ": beendet sein eigenes Element");
  }

  // ── Und was wirklich im Deck steht ────────────────────────────────────────
  const html = (name, assets) => {
    typst(name + ".typ", deck(assets), "compile", "--features", "html", "--format", "html",
      path.join(tmp, name + ".typ"), path.join(tmp, name + ".html"));
    return fs.readFileSync(path.join(tmp, name + ".html"), "utf8");
  };
  const drin = html("drin", ""), daneben = html("daneben", `, assets: "split"`);
  soll(drin.includes(`<script>${js}</script>`), "das Deck trägt eine andere Laufzeit als runtime-files");
  soll(drin.includes(`<style>${css}</style>`), "das Deck trägt ein anderes Stilblatt als runtime-files");
  soll(!daneben.includes("/*! typstage") && daneben.includes(`typstage-${VERSION}.js"`), "assets: \"split\" bettet etwas ein");

  // Die Bootskripte gibt `lib.typ` nicht her. Die Eingabe über stdin liegt für
  // Typst in der Wurzel, und dort ist `/src` das Paket selbst.
  const boot = JSON.parse(execFileSync("typst", ["query", "--root", WURZEL, "-", "<b>", "--field", "value", "--one"], {
    encoding: "utf8", maxBuffer: 1e9, stdio: ["pipe", "pipe", "pipe"],
    input: `#import "/src/applet.typ": boot as a\n#import "/src/desmos.typ": boot as b\n#import "/src/model.typ": boot as c\n#metadata((a, b, c)) <b>`,
  }));
  const rahmen = [...drin.matchAll(/srcdoc="([^"]*)"/g)].map((m) => auf(m[1])).join("\n");
  BOOT.forEach((datei, i) => {
    vergleicheJs(datei, lies(datei), boot[i]);
    // Im Rahmen steht es wörtlich, bis auf die Platzhalter von `desmos.typ`.
    let ab = 0;
    for (const stueck of boot[i].split(/__[A-Z]+__/)) {
      const wo = rahmen.indexOf(stueck, ab);
      soll(wo >= 0, datei + ": steht nicht so im Rahmen des Decks, ab " + JSON.stringify(stueck.slice(0, 60)));
      if (wo >= 0) ab = wo;
    }
  });
  const kb = (n) => (Buffer.byteLength(n) / 1000).toFixed(1) + " KB";
  console.log(`ausgeliefert: JS ${kb(js)} von ${kb(lies(`typstage-${VERSION}.js`))}, CSS ${kb(css)} von ${kb(lies(`typstage-${VERSION}.css`))}`);
} finally { fs.rmSync(tmp, { recursive: true, force: true }); }
console.log(`${angaben} Angaben, ${fehler.length} Fehler`);
for (const f of fehler) console.log("  FEHLER " + f);
process.exit(fehler.length ? 1 : 0);
