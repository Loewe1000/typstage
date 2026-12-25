#!/usr/bin/env node
// Rechnen Papier und Browser die Werte einer Klasse gleich?
//
//   node .github/scripts/pruefe-rechnung.js [--datei rechnung.js]
//
// `src/rechnung.typ` und der Abschnitt zwischen `// <rechnung>` und
// `// </rechnung>` der Laufzeit bekommen dieselben Eingaben. Verglichen wird
// bitweise: gelesene Zahlen, Rundung, Achsenteilung, beide Ausgleichsgeraden,
// und die Zeichenlisten aller drei Arten in allen Zuständen.
//
//   R1  40 Grenzfälle und 3000 erzeugte
//   R2  Zeichenlisten
//   R3  Sollwerte von Hand: gegen denselben Fehler auf beiden Seiten
//   R4  Verdecktes steht in keiner Liste
"use strict";
const fs = require("fs"), os = require("os"), path = require("path");
const { execFileSync } = require("child_process");
const WURZEL = path.resolve(__dirname, "..", "..");
const VERSION = /^version *= *"([^"]+)"/m.exec(fs.readFileSync(path.join(WURZEL, "typst.toml"), "utf8"))[1];
const i = process.argv.indexOf("--datei");
const DATEI = i > 0 ? process.argv[i + 1] : path.join(WURZEL, "assets", `typstage-${VERSION}.js`);
let fehler = 0, zahl = 0;
const soll = (gut, was, mehr) => {
  zahl++;
  if (!gut) fehler++;
  console.log((gut ? "  ok    " : "  FEHLT ") + was + (gut || mehr === undefined ? "" : "  -- " + String(mehr).slice(0, 500)));
};

const quelle = fs.readFileSync(DATEI, "utf8").split("// <rechnung>")[1]?.split("// </rechnung>")[0];
if (!quelle) { console.log("  FEHLT der Abschnitt <rechnung> in " + DATEI); process.exit(1); }
const JSR = new Function(quelle + "; return { daZahl, daFest, daDrei, daSkala, daAusgleich, daListe };")();

// ── Fälle ──────────────────────────────────────────────────────────────────
let s = 7;
const zufall = () => (s = (s * 48271) % 2147483647) / 2147483647;
const PAARE = [
  [["0,10", "2,2"], ["0,21", "4,5"], ["0,30", "6,6"], ["0,50", "11,1"]], [], [["2", "3"]],
  [["2", "3"], ["2", "4"]], [["0", "0"], ["0", "1"]], [["-1,5", "−2"], ["3.25", "+7"]],
  [["1", "9,995"], ["1000000", "0,005"]], [["999999999", "999999999,999999"], ["-999999999", "0,000001"]],
  Array(6).fill(0).map((_, k) => ["0,1", String(k)]), Array(6).fill(["7", "0,1"]), Array(3).fill(0).map((_, k) => [String(k + 1), "0"]),
  [["0,000001", "0,000002"], ["0,000003", "0,000001"]], [["1", "0,5"], ["2", "0,5"], ["3", "0,5"]],
];
const ZAHLEN = ["", " 12 ", "1,5", "1.5", "-0", "−0,0", "+3", "007", "1,", ",5", "1e3", "12a", "1.000,5", "٣", "1234567890",
  "0,0000001", "-7,25", "−7,25", "1 000", "--1", "0,1", "0,15", "0,25", "0,005", "2,675", "1,005", "99,95", "0,095", "9,995", "-0,5"];
for (let k = 0; k < 3000; k++) {
  const n = 1 + Math.floor(zufall() * 30), g = 10 ** Math.floor(zufall() * 7 - 2), d = Math.floor(zufall() * 4);
  PAARE.push(Array.from({ length: n }, () => [(zufall() * g).toFixed(d).replace(".", ","), ((zufall() - (k % 3 ? 0 : 0.5)) * g * 3).toFixed(d)]));
}

const W = { gruppe: "Gruppe {}", aelter: "+ {} ältere", von: "{} von {}", wert: "1 Wert", werte: "{} Werte", da: "eingetragen", aus: "{} ausgeblendet" };
const feld = (n, mehr) => ({ n, l: n, e: "", min: null, max: null, ganz: false, zaehl: false, achse: null, ...mehr });
const zaehl = (n) => feld(n, { ganz: true, zaehl: true, min: 0, max: 99999 });
const wurf = { n: "wurf", f: ["1", "2", "3", "4", "5", "6"].map(zaehl), g: ["1", "2", "3", "4", "5", "6", "7"], gz: 7, m: false, s: 80, k: ",", w: W };
const ohm = { n: "ohm", f: [feld("I"), feld("U")], g: null, gz: null, m: true, s: null, k: ",", w: W };
const wahl = { n: "wahl", f: ["dafür", "dagegen", "unsicher"].map(zaehl), g: null, gz: null, m: false, s: null, k: ".", w: W };
const namen = { n: "team", f: [feld("a"), feld("b")], g: ["Rot", "Blau", "Grün"], gz: null, m: true, s: null, k: ",", w: W };
const gleich = { n: "temp", f: [feld("a"), feld("b"), feld("c")], g: ["Rot", "Blau"], gz: null, m: false, s: null, k: ",", w: W };
const neun = { ...wahl, n: "neun", f: "abcdefghi".split("").map(zaehl) };
const tab = (def, zeilen, summe) => ({ w: 369.5, h: 280, g: 16.8, kap: 0.647, x0: 90.123, y0: 31.92, x1: 369.5, y1: 280, kopf: 31.92, zeile: 27.561, zeilen,
  sx: def.f.map((_, j) => Math.round(90123 + 279377 * (j + 1) / def.f.length - 6720) / 1000), nx: def.m ? 6.72 : null, summe });
const bk = { w: 369.5, h: 280, g: 16.8, kap: 0.647, x0: 50.4, y0: 23.52, x1: 361.1, y1: 236.32, yn: 271.6, prozent: false, bezug: null, achse: null };
const pt = { ...bk, yt: 249.76, x: 0, y: 1, fit: null, ax: null, ay: null };
const eintrag = (nr, g, werte, felder, mehr) => ({ r: 1, nr, ...(g === null ? {} : { g }), roh: Object.fromEntries(felder.map((f, j) => [f, werte[j]]).filter((x) => x[1] !== null)), st: "ok", ...mehr });
const WURF = [[12, 14, 9, 15, 13, 17], [13, 11, 16, 12, 15, 13], [14, 13, 13, 12, 14, 14], [80, 0, 0, 0, 0, 0], [12, 12, 14, 14, 13, 15]];
const we = {};
WURF.forEach((z, k) => { we["g:" + (k + 1)] = eintrag(5 - k, String(k + 1), z.map(String), ["1", "2", "3", "4", "5", "6"], k === 3 ? { st: "aus" } : {}); });
we["g:6"] = eintrag(9, "6", ["3", null, "4", null, null, null], ["1", "2", "3", "4", "5", "6"]);
we["g:99"] = eintrag(10, "99", ["1", "1", "1", "1", "1", "1"], ["1", "2", "3", "4", "5", "6"]);
we["g:7"] = { r: 3, weg: true, g: "7", nr: 4 };
const reihe = (paare, k = 0) => Object.fromEntries(paare.map((q, j) => ["aaaaaa-" + (j + k), eintrag(j + 1, null, q, ["I", "U"])]));
const OHM = [["0,10", "2,2"], ["0,21", "4,5"], ["0,30", "6,6"], ["0,50", "11,1"]];
const ausreisser = { ...reihe(OHM), "zzzzzz-1": eintrag(9, null, ["0,40", "88"], ["I", "U"]) };
const fallend = reihe([["1", "-2"], ["2", "-4,5"], ["3", "-7"], ["4,5", "-9"]]);
const LISTEN = [], SECHS = ["1", "2", "3", "4", "5", "6"];
const auf = (name, art, def, geo, stand) => {
  for (const papier of [false, true]) for (const gezeigt of [false, true]) {
    LISTEN.push({ name: `${name}${gezeigt ? ", gezeigt" : ""}${papier ? ", Papier" : ""}`, art, def, geo, s: { ...stand, gezeigt }, papier });
  }
};
auf("Würfeltabelle leer", "tab", wurf, tab(wurf, 7, true), {});
auf("Würfeltabelle", "tab", wurf, tab(wurf, 7, true), { eintraege: we });
auf("Würfeltabelle, Gruppen 1–2, heute 4", "tab", wurf, tab(wurf, 7, true), { eintraege: we, heute: 4, ansicht: { bis: 2 } });
for (const n of [0, 1, 8, 9, 13, 14, 40]) {
  auf(`Messreihe mit ${n} Zeilen`, "tab", ohm, tab(ohm, 8, false), { eintraege: reihe(Array.from({ length: n }, (_, k) => [`0,${k + 10}`, `${k}.5`])) });
}
auf("Messreihe in Teams", "tab", namen, tab(namen, 5, false), { ansicht: { bis: 1 }, eintraege: {
  "a-1": eintrag(1, "Blau", ["1", "2"], ["a", "b"]), "a-2": eintrag(2, "Rot", ["-1,5", "+2"], ["a", "b"]), "a-3": eintrag(3, null, ["4", "5"], ["a", "b"]), "a-4": eintrag(4, "Weg", ["4", "5"], ["a", "b"]) } });
auf("Handzeichen", "tab", wahl, tab(wahl, 1, false), { eintraege: { e: eintrag(1, null, ["12", "7", "0"], ["dafür", "dagegen", "unsicher"]) } });
for (const [n, mehr] of [["", {}], [", Anteil", { prozent: true, bezug: 1 / 6 }], [", Bezug", { bezug: 1 / 6 }], [", feste Achse", { achse: [0, 60] }], [", fester Anteil", { prozent: true, achse: [0, 15], bezug: 1 / 6 }]]) {
  auf("Balken" + n + ", leer", "balken", wurf, { ...bk, ...mehr }, {});
  auf("Balken" + n, "balken", wurf, { ...bk, ...mehr }, { eintraege: we });
  auf("Balken" + n + ", umgestellt", "balken", wurf, { ...bk, ...mehr }, { eintraege: we, heute: 6, ansicht: { prozent: !mehr.prozent, bis: 3 } });
}
auf("Balken Handzeichen", "balken", wahl, bk, { eintraege: { e: eintrag(1, null, ["12", "7", "0"], ["dafür", "dagegen", "unsicher"]) } });
auf("Balken nur Nullen", "balken", wahl, { ...bk, prozent: true }, { eintraege: { e: eintrag(1, null, ["0", "0", "0"], ["dafür", "dagegen", "unsicher"]) } });
auf("neun Balken", "balken", neun, { ...bk, prozent: true }, { eintraege: { e: eintrag(1, null, "123456789".split(""), "abcdefghi".split("")) } });
auf("Balken negativ", "balken", gleich, bk, { eintraege: { "g:Rot": eintrag(1, "Rot", ["-3,5", "2", "0,25"], ["a", "b", "c"]), "g:Blau": eintrag(2, "Blau", ["-1", "4", "0"], ["a", "b", "c"]) } });
for (const [n, mehr] of [["", {}], [", linear", { fit: "linear" }], [", proportional", { fit: "proportional" }], [", feste Achsen", { ax: [0, 0.6], ay: [0, 12], fit: "proportional" }], [", enge Achsen", { ax: [0.15, 0.35], ay: [3, 6], fit: "linear" }]]) {
  for (const [m, e] of [["leer", {}], ["ein Punkt", reihe(OHM.slice(0, 1))], ["Ohm", reihe(OHM)], ["Ausreißer", ausreisser], ["fallend", fallend],
    ["null", reihe([["0", "0"]])], ["gleiches x", reihe([["2", "1"], ["2", "3"]])]]) {
    auf(`Punkte${n}, ${m}`, "punkte", ohm, { ...pt, ...mehr }, { eintraege: e, ansicht: { gerade: true } });
  }
}
{
  const e = JSON.parse(JSON.stringify(ausreisser)); e["zzzzzz-1"].st = "aus";
  auf("Ausreißer ausgeblendet", "punkte", ohm, { ...pt, fit: "proportional", ax: [0, 0.6], ay: [0, 12] }, { eintraege: e, ansicht: { gerade: true } });
  auf("Ausreißer ausgeblendet", "tab", ohm, tab(ohm, 8, false), { eintraege: e });
}
{
  // Was die Durchsicht nach Schritt 3 fand.
  const lin = { ...pt, fit: "linear" }, g = { gerade: true };
  const lang = { ...ohm, f: [feld("I", { l: "Stromstärke I" }), feld("U", { l: "Spannung U" })] };
  const ganz = { ...ohm, f: [feld("I", { ganz: true }), feld("U")] };
  auf("sechsmal x = 0,1", "punkte", ohm, lin, { eintraege: reihe(Array.from({ length: 6 }, (_, k) => ["0,1", `${k}`])), ansicht: g });
  auf("Steigung null", "punkte", ohm, lin, { eintraege: reihe([["1", "5"], ["2", "5"], ["3", "5"]]), ansicht: g });
  auf("durch null", "punkte", ohm, lin, { eintraege: reihe([["1", "0"], ["2", "0"]]), ansicht: g });
  auf("obere Grenze 46 mal 0,1", "punkte", ohm, pt, { eintraege: reihe([["1", "5,0"], ["2", "4,9"], ["3", "4,6"]]) });
  auf("lange Namen", "punkte", lang, { ...lin, x1: 160 }, { eintraege: reihe(OHM), ansicht: g });
  auf("ganze x", "punkte", ganz, pt, { eintraege: reihe([["1", "2"], ["2", "3"]]) });
  auf("ein Handzeichen", "balken", wahl, bk, { eintraege: { e: eintrag(1, null, ["1", "2", "0"], ["dafür", "dagegen", "unsicher"]) } });
  auf("ein Handzeichen, feste Achse", "balken", wahl, { ...bk, achse: [0, 2] }, { eintraege: { e: eintrag(1, null, ["1", "2", "0"], ["dafür", "dagegen", "unsicher"]) } });
  auf("einstimmig", "balken", wahl, { ...bk, prozent: true }, { eintraege: { e: eintrag(1, null, ["9", "0", "0"], ["dafür", "dagegen", "unsicher"]) } });
  const weit = { g1: "1640", g2: "1635" }, zwoelf = { ...wurf, f: Array.from({ length: 12 }, (_, k) => zaehl(String(k + 2))) }, z = zwoelf.f.map((f) => f.n);
  auf("zwölf Spalten", "tab", zwoelf, tab(zwoelf, 7, true), { eintraege: { "g:1": eintrag(1, "1", z.map(() => weit.g1), z), "g:2": eintrag(2, "2", z.map(() => weit.g2), z) } });
  auf("früher multiple", "tab", wurf, tab(wurf, 7, true), { eintraege: { ...we, "aaaaaa-1": eintrag(1, "1", ["900", "1", "1", "1", "1", "1"], SECHS), "aaaaaa-2": eintrag(1, null, ["901", "1", "1", "1", "1", "1"], SECHS) } });
  auf("früher multiple, einzeln", "tab", wahl, tab(wahl, 1, false), { eintraege: { e: eintrag(2, null, ["12", "7", "0"], ["dafür", "dagegen", "unsicher"]), "aaaaaa-1": eintrag(1, null, ["902", "7", "0"], ["dafür", "dagegen", "unsicher"]) } });
}
for (let k = 0; k < 150; k++) {
  const n = Math.floor(zufall() * 25), a = 10 ** Math.floor(zufall() * 9 - 3), b = 10 ** Math.floor(zufall() * 9 - 3), v = zufall() < 0.4 ? 0.5 : 0;
  const w = (x) => x.toFixed(Math.floor(zufall() * 5)).slice(0, 14);
  auf("erzeugt " + k, "punkte", ohm, { ...pt, fit: k % 2 ? "linear" : "proportional" },
    { eintraege: reihe(Array.from({ length: n }, () => [w((zufall() - v) * a), w((zufall() - v) * b)])), ansicht: { gerade: true } });
}

// ── Typst ──────────────────────────────────────────────────────────────────
const bits = (x) => [...new Uint8Array(new Float64Array([x]).buffer)].join(",");
const TMP = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-rechnung-"));
let T;
try {
  fs.copyFileSync(path.join(WURZEL, "src", "rechnung.typ"), path.join(TMP, "rechnung.typ"));
  fs.writeFileSync(path.join(TMP, "faelle.json"), JSON.stringify({ PAARE, ZAHLEN, LISTEN }));
  fs.writeFileSync(path.join(TMP, "p.typ"), `#import "rechnung.typ": *
#let bits(x) = array(x.to-bytes()).map(str).join(",")
#let f = json("faelle.json")
#metadata((
  zahlen: f.ZAHLEN.map(r => { let x = zahl(r); if x == none { none } else {
    (bits(x), fest(x, 0, ","), fest(x, 1, ","), fest(x, 2, ","), drei(x, ","), drei(-x, ".")) } }),
  paare: f.PAARE.map(p => {
    let p = p.map(q => q.map(zahl))
    let ys = p.map(q => q.at(1))
    let s = skala(calc.min(0.0, ..ys), calc.max(0.0, ..ys))
    ("linear", "proportional").map(a => { let g = ausgleich(p, a)
      if g == none { none } else { (bits(g.m), bits(g.b), drei(g.m, ","), drei(g.b, ",")) } }) + ((s.k, bits(s.st), s.a, s.b),)
  }),
  listen: f.LISTEN.map(l => zeichenliste(l.art, l.def, l.geo, l.s, l.papier)),
))<erg>`);
  T = JSON.parse(execFileSync("typst", ["query", path.join(TMP, "p.typ"), "<erg>", "--field", "value", "--one"], { maxBuffer: 1e9 }));
} finally { fs.rmSync(TMP, { recursive: true, force: true }); }

// ── Vergleich ──────────────────────────────────────────────────────────────
const ungleich = (a, b) => JSON.stringify(a) !== JSON.stringify(b);
console.log("R1 Zahlen");
{
  const j = ZAHLEN.map((r) => { const x = JSR.daZahl(r); return x === null ? null : [bits(x), JSR.daFest(x, 0, ","), JSR.daFest(x, 1, ","), JSR.daFest(x, 2, ","), JSR.daDrei(x, ","), JSR.daDrei(-x, ".")]; });
  const k = j.findIndex((x, n) => ungleich(x, T.zahlen[n]));
  soll(k < 0, `${ZAHLEN.length} Eingaben gelesen und gerundet`, k < 0 ? "" : `${ZAHLEN[k]}: JS ${JSON.stringify(j[k])}, Typst ${JSON.stringify(T.zahlen[k])}`);
  const q = PAARE.map((p) => {
    const w = p.map((x) => x.map(JSR.daZahl)), ys = w.map((x) => x[1]), sk = JSR.daSkala(Math.min(0, ...ys), Math.max(0, ...ys));
    return [...["linear", "proportional"].map((a) => { const g = JSR.daAusgleich(w, a); return g && [bits(g.m), bits(g.b), JSR.daDrei(g.m, ","), JSR.daDrei(g.b, ",")]; }), [sk.k, bits(sk.st), sk.a + 0, sk.b + 0]];
  });
  const ab = q.map((x, n) => n).filter((n) => ungleich(q[n], T.paare[n]));
  soll(!ab.length, `${PAARE.length} Messreihen: Geraden und Achsen bitgleich`, `${ab.length} weichen ab, etwa ${JSON.stringify(PAARE[ab[0]])?.slice(0, 120)}: JS ${JSON.stringify(q[ab[0]])}, Typst ${JSON.stringify(T.paare[ab[0]])}`);
}
console.log("R2 Zeichenlisten");
const JL = LISTEN.map((l) => JSR.daListe(l.art, l.def, l.geo, l.s, l.papier));
{
  const ab = LISTEN.map((_, n) => n).filter((n) => ungleich(JL[n], T.listen[n]));
  const n = ab[0], m = n === undefined ? 0 : JL[n].findIndex((x, k) => ungleich(x, T.listen[n][k]));
  soll(!ab.length, `${LISTEN.length} Listen gleich`, n === undefined ? "" : `${ab.length} weichen ab, zuerst „${LISTEN[n].name}“ an Stelle ${m} (${JL[n].length} gegen ${T.listen[n].length}): JS ${JSON.stringify(JL[n][m])}, Typst ${JSON.stringify(T.listen[n][m])}`);
}
console.log("R3 Sollwerte von Hand");
const liste = (name, ende = ", gezeigt") => JL[LISTEN.findIndex((l) => l.name === name + ende)];
const texte = (l) => l.filter((x) => x[0] === "t").map((x) => x[4]);
soll(texte(liste("Punkte, proportional, Ohm")).includes("U = 22,1 · I"), "Ohm proportional: U = 22,1 · I");
soll(texte(liste("Punkte, linear, Ohm")).includes("U = 22,4 · I − 0,103"), "Ohm linear: U = 22,4 · I − 0,103");
soll(texte(liste("Punkte, proportional, Ausreißer")).includes("U = 79,2 · I"), "mit Ausreißer: U = 79,2 · I");
soll(texte(liste("Ausreißer ausgeblendet")).includes("U = 22,1 · I") && texte(liste("Ausreißer ausgeblendet")).includes("n = 4") && texte(liste("Ausreißer ausgeblendet")).includes("1 ausgeblendet"), "ausgeblendet: wieder 22,1, n = 4 und 1 ausgeblendet");
soll(ungleich(texte(liste("Würfeltabelle")).slice(-6), ["51", "50", "52", "53", "55", "59"]) === false, "Summen der Würfeltabelle ohne die ausgeblendete und die halbe Gruppe", texte(liste("Würfeltabelle")).slice(-6));
soll(!ungleich(liste("Würfeltabelle").filter((x) => x[0] === "t" && x[3] === "end" && x[5] === "leise" && x[4] !== "–").map((x) => x[4]), ["3", "4"]), "die Zahlen der halben Gruppe sind blass, alle anderen nicht", liste("Würfeltabelle").filter((x) => x[5] === "leise"));
soll(texte(liste("Balken, Anteil")).includes("n = 320 (1 ausgeblendet)") && texte(liste("Balken, Anteil")).includes("18,4"), "Balken: n = 320, 59 von 320 sind 18,4 %", texte(liste("Balken, Anteil")));
soll(texte(liste("Messreihe mit 40 Zeilen")).includes("+ 28 ältere"), "40 Zeilen: + 28 ältere", texte(liste("Messreihe mit 40 Zeilen")).slice(0, 4));
soll(liste("Punkte, feste Achsen, Ausreißer").some((x) => x[0] === "a" && x[3] === "o"), "ein Punkt außerhalb der festen Achse wird ein Pfeil");
soll(!texte(liste("Punkte, feste Achsen, Ohm")).includes("15"), "feste Achse 0 bis 12: keine 15 darüber");
soll(texte(liste("Würfeltabelle, Gruppen 1–2, heute 4")).includes("12") && !texte(liste("Würfeltabelle, Gruppen 1–2, heute 4")).includes("80"), "bis Gruppe 2: die vierte bleibt verdeckt");
soll(!liste("sechsmal x = 0,1").some((x) => x[5] === "gerade" || x[5] === "gleichung"), "lauter gleiche x: keine Gerade, auch nicht aus Rundungsresten", texte(liste("sechsmal x = 0,1")));
soll(texte(liste("Steigung null")).includes("U = 5,00") && texte(liste("durch null")).includes("U = 0"), "Steigung null: U = 5,00 und U = 0", [texte(liste("Steigung null")).pop(), texte(liste("durch null"))]);
soll(!LISTEN.some((l, n) => l.art !== "tab" && (l.art === "balken" ? !l.geo.achse : !l.geo.ax && !l.geo.ay) && JL[n].some((x) => x[0] === "a")), "eine automatische Achse lässt nie einen Pfeil stehen",
  LISTEN.filter((l, n) => !l.geo.achse && !l.geo.ax && JL[n].some((x) => x[0] === "a")).map((l) => l.name));
{
  const z = liste("lange Namen").find((x) => x[5] === "gleichung");
  soll(z && z[4] === "U = 22,4 · I − 0,103" && z[6] < 16.8 && [...z[4]].length * z[6] * 0.56 <= 160 - 50.4 - 11.9, "lange Namen: die Gleichung nimmt die Feldnamen und bleibt im Zeichenfeld", z);
  const achse = (n) => liste(n).filter((x) => x[5] === "achse" && x[0] === "t").map((x) => x[4]).join(" ");
  soll(!/,|\./.test(achse("ein Handzeichen") + achse("ein Handzeichen, feste Achse")), "ganze Zahlen: keine halben Stimmen an der Achse", achse("ein Handzeichen"));
  soll(/^0 1 2 /.test(achse("ganze x")), "auch nicht unter der Punktwolke", achse("ganze x"));
  soll(achse("einstimmig").endsWith("100\u00a0%"), "Anteile enden bei 100 %", achse("einstimmig"));
  const t = liste("zwölf Spalten").filter((x) => x[0] === "t" && x[3] === "end"), sp = (369.5 - 90.123) / 12;
  soll(t.length === 36 && t.every((x) => x[4].length * x[6] * 0.56 <= sp - 0.3 * x[6]) && new Set(t.map((x) => x[6])).size === 1, "zwölf Spalten: vierstellige Zahlen laufen nicht ineinander, alle gleich groß", t[0]);
  soll(!texte(liste("früher multiple")).some((x) => /^90/.test(x)) && !texte(liste("früher multiple, einzeln")).includes("902"), "Reste aus einer Zeit mit multiple stehen nicht auf der Zeile einer Gruppe");
  const h = liste("Würfeltabelle", "").filter((x) => x[0] === "h");
  soll(h.length === 24 && new Set(h.map((x) => x[1])).size === 6, "verdeckt steht ein Haken in jeder ausgefüllten Zelle, nicht einer mitten in einer Spalte", h.length);
  soll(texte(liste("Balken Handzeichen", "")).includes("eingetragen"), "verdecktes Diagramm mit einem Eintrag: „eingetragen“");
}
console.log("R4 verdeckt");
{
  const erlaubt = /^(\d+|Gruppe \d+|\+ \d+ ältere|\d+ von \d+|1 Wert|eingetragen|\d+ Werte|Rot|Blau|Grün|\d+\u00a0%)$/;
  const schlecht = LISTEN.map((l, n) => [l, JL[n]]).filter(([l]) => !l.s.gezeigt)
    .filter(([l, L]) => L.some((x) => "rpa".includes(x[0]) || (x[0] === "l" && x[5] === "gerade")
      || (x[0] === "t" && x[5] !== "achse" && (!erlaubt.test(x[4]) || !["leise", "stand"].includes(x[5])))));
  soll(!schlecht.length, "keine Zahl, kein Balken, kein Punkt, keine Gerade", schlecht[0] && schlecht[0][0].name + " " + JSON.stringify(schlecht[0][1]));
  // Dieselbe Liste wie ohne jeden Wert: Auf Papier verrät auch die Achse nichts.
  const leer = LISTEN.map((l, n) => [l, JL[n]]).filter(([l]) => !l.s.gezeigt && l.papier)
    .filter(([l, L]) => ungleich(L, JSR.daListe(l.art, l.def, l.geo, {}, true)));
  soll(!leer.length, "auf Papier ist Verdecktes gleich leer", leer[0] && leer[0][0].name);
}
console.log(`\n${zahl} Angaben, ${fehler} Fehler`);
process.exit(fehler ? 1 : 0);
