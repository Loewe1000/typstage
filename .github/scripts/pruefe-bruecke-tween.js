// pruefe-bruecke-tween.js — gilt auf einem Schritt, was er setzt, auch wenn die
// Bewegung des vorigen noch läuft?
//
//   node .github/scripts/pruefe-bruecke-tween.js
//   node .github/scripts/pruefe-bruecke-tween.js --live   # mit dem echten
//                                      GeoGebra und Desmos, braucht Internet
//
// Geprüft werden die Bootskripte beider Rechner im echten Deck. Nur was sonst
// aus dem Netz käme, ersetzt hier ein Zahlenspeicher mit derselben
// Schnittstelle: Wer wann welchen Wert schreibt, entscheidet allein das
// Bootskript, und das ist das echte.
//
//  1  Ein `set` auf Schritt 3 gilt, obwohl der Tween von Schritt 2 noch läuft.
//  2  Dasselbe über einen Befehl (`ggb-run`) und einen ganzen Ausdruck.
//  3  Ein Tween, den der nächste Schritt nicht berührt, läuft zu Ende und
//     springt nicht -- obwohl sein Endwert dort noch einmal gesetzt wird.
//  4  Zwei Tweens desselben Wertes kommen beim zweiten Ziel an.
//  5  Ein entfernter Ausdruck bleibt entfernt (Desmos).
//  6  Dasselbe nach einem Sprung von Schritt 1 auf 3. Da kommen beide Schritte
//     in einer Nachricht, und der Tween von Schritt 2 ist schon vorbei.
//  7  Ein Tween auf dem letzten Schritt bringt keinen Klick mit, bei dem nichts
//     geschieht; kommt danach noch etwas, bleibt sein Endwert als Auftrag stehen.
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const LIVE = process.argv.includes("--live");

const DECK = `#import "@preview/typstage:0.6.0": *
#show: presentation.with(transition: "none")
== GeoGebra
#geogebra(height: 150pt)
#ggb-run("a=1", "b=1", "c=1", "d=1")
#ggb-tween("a", at: 2, to: 3, duration: 1500)
#ggb-tween("b", at: 2, to: 3, duration: 1500)
#ggb-tween("c", at: 2, to: 3, duration: 1500)
#ggb-tween("d", at: 2, to: 3, duration: 1500)
#ggb-set((a: 0), at: 3)
#ggb-run("b=0", at: 3)
#ggb-tween("d", at: 3, to: 5, duration: 900)
#anim(at: 3)[drei]
== Desmos
#desmos(api-key: demo-key, height: 150pt,
  expressions: (a: "a=1", b: "b=1", c: "c=1", d: "d=1", e: "e=1"))
#dsm-tween("a", at: 2, to: 3, duration: 1500)
#dsm-tween("b", at: 2, to: 3, duration: 1500)
#dsm-tween("c", at: 2, to: 3, duration: 1500)
#dsm-tween("d", at: 2, to: 3, duration: 1500)
#dsm-tween("e", at: 2, to: 3, duration: 1500)
#dsm-set((a: "a=0"), at: 3)
#dsm-expr((id: "b", latex: "b=0"), at: 3)
#dsm-tween("d", at: 3, to: 5, duration: 900)
#dsm-remove("e", at: 3)
#anim(at: 3)[drei]
`;

// Nur die Schritte zählen: Tween zuletzt, zwei hintereinander, Text danach.
const LETZTER = `#import "@preview/typstage:0.6.0": *
#show: presentation.with(transition: "none")
` + [["geogebra", "ggb"], ["desmos", "dsm"]].map(([rahmen, k]) => ["", `#${k}-tween("a", at: 3, to: 4)`, "#pause\n#pause\nText"]
  .map((danach) => `== ${k}\n#${rahmen}(${k === "dsm" ? "api-key: demo-key, " : ""}height: 150pt)\n#${k}-tween("a", at: 2, to: 3)\n${danach}\n`).join("")).join("");

// Der Zahlenspeicher. Was er nicht kennt, tut nichts.
const NICHTS = `new Proxy({},{get:(z,k)=>k in z?z[k]:k==="then"?undefined:()=>undefined})`;
const GGB = `window.GGBApplet=function(p){this.inject=function(){
  var w={},a=${NICHTS};
  a.getValue=n=>w[n];a.setValue=(n,v)=>{w[n]=v};
  a.evalCommand=c=>{var t=/^(\\w+)=(-?[\\d.]+)$/.exec(c);if(t)w[t[1]]=+t[2];return true};
  a.getBase64=f=>setTimeout(()=>f(JSON.stringify(w)),0);
  a.setBase64=(b,f)=>{for(var k in w)delete w[k];Object.assign(w,JSON.parse(b));setTimeout(f,0)};
  window.ggbApplet=a;setTimeout(()=>p.appletOnLoad(a),0)}};`;
const DSM = `window.Desmos={GraphingCalculator:function(){
  var e={},c=${NICHTS};
  c.setExpression=o=>{e[o.id]=Object.assign(e[o.id]||{},o)};
  c.setExpressions=l=>l.forEach(c.setExpression);
  c.removeExpression=o=>{delete e[o.id]};
  c.getExpressions=()=>Object.values(e);
  c.getState=()=>JSON.stringify(e);
  c.setState=s=>{for(var k in e)delete e[k];Object.assign(e,JSON.parse(s))};
  return c}};`;

const fehler = [];
let anzahl = 0;
function soll(gut, was, wert) {
  anzahl++;
  if (!gut) fehler.push(was + " -- " + JSON.stringify(wert));
  console.log((gut ? "  ok    " : "  FEHLT ") + was);
}

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-tween-"));
  let b;
  try {
    const paket = path.join(tmp, "pkg", "preview", "typstage");
    fs.mkdirSync(paket, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(paket, "0.6.0"), "dir");
    const baue = (name, quelle, rahmen) => {
      const ziel = path.join(tmp, name + ".html");
      fs.writeFileSync(path.join(tmp, name + ".typ"), quelle);
      execFileSync("typst", ["compile", "--features", "html", "--format", "html",
        "--package-path", path.join(tmp, "pkg"), "--root", tmp,
        path.join(tmp, name + ".typ"), ziel], { stdio: "pipe" });
      if (LIVE) return ziel;
      let ersetzt = 0;
      const html = fs.readFileSync(ziel, "utf8")
        .replace(/&lt;script src=&quot;[^&]*(deployggb|calculator)\.js[^]*?&gt;|<script src=&quot;[^&]*(deployggb|calculator)\.js[^]*?>/g,
          (alt, m1, m2) => { ersetzt++;
            return "<script>" + ((m1 || m2) === "deployggb" ? GGB : DSM)
              .replace(/&/g, "&amp;").replace(/"/g, "&quot;"); });
      if (ersetzt !== rahmen) throw new Error(`${rahmen} Rechner erwartet, ${ersetzt} ersetzt`);
      fs.writeFileSync(ziel, html);
      return ziel;
    };
    const deck = baue("deck", DECK, 2), letzter = baue("letzter", LETZTER, 6);

    b = await starte(chromePfad());
    await b.navigiere("file://" + deck);
    await schlaf(1500);
    const F = (n) => `typstage.slides[${n}].querySelector("iframe")`;
    const LIES = [
      (n, k) => `${F(n)}.contentWindow.ggbApplet.getValue("${k}")`,
      (n, k) => `(function(){var e=${F(n)}.contentWindow.tsDesmos.getExpressions()
        .filter(function(e){return e.id==="${k}"})[0];
        return e?parseFloat((e.latex||"").split("=")[1]):null})()`
    ];
    for (const [i, name] of ["GeoGebra", "Desmos"].entries()) {
      const lies = (k) => b.ev(LIES[i](i, k));
      await b.ev(`location.hash="#slide-${i + 1}"`);
      for (let k = 0; k < 80 && !(await b.ev(`${F(i)}.dataset.live==="1"`)); k++) await schlaf(250);
      await schlaf(LIVE ? 2500 : 600);
      await b.taste("ArrowRight");
      await schlaf(500);
      const mitten = await lies("a");
      soll(mitten > 1 && mitten < 3, `${name}: der Tween ist unterwegs, als geblättert wird`, mitten);
      await b.taste("ArrowRight");
      await schlaf(150);
      const c = await lies("c");
      soll(c > 1 && c < 3, `${name}: ein unberührter Tween springt beim Blättern nicht ans Ziel`, c);
      await schlaf(2200);
      soll(await lies("a") === 0, `${name}: \`set\` auf Schritt 3 gilt`, await lies("a"));
      soll(await lies("b") === 0, `${name}: ein Befehl auf Schritt 3 gilt`, await lies("b"));
      soll(await lies("c") === 3, `${name}: der unberührte Tween kommt an`, await lies("c"));
      soll(await lies("d") === 5, `${name}: der zweite Tween desselben Wertes kommt an`, await lies("d"));
      if (i === 1) soll(await lies("e") === null, "Desmos: ein entfernter Ausdruck bleibt entfernt", await lies("e"));

      const erster = (s) => `typstage.steps.findIndex((x) => x.slide === ${i} && x.step === ${s})`;
      for (const sanft of [true, false]) {
        const wie = `${name}, ${sanft ? "geblättert" : "gesprungen"} von 1 auf 3`;
        await b.ev(`typstage.goto(${erster(1)}, true)`);
        await schlaf(LIVE ? 2500 : 500);
        await b.ev(`typstage.goto(${erster(3)}, ${!sanft})`);
        await schlaf(150);
        soll(await lies("c") === 3, `${wie}: der übersprungene Tween steht am Ziel`, await lies("c"));
        await schlaf(2000);
        for (const [k, wert] of [["a", 0], ["b", 0], ["c", 3], ["d", 5]]) {
          soll(await lies(k) === wert, `${wie}: ${k} ist ${wert}`, await lies(k));
        }
      }
    }
    await b.navigiere("file://" + letzter);
    await schlaf(1500);
    const viele = await b.ev(`typstage.slides.map((f) => f.dataset.steps).join(" ")`);
    soll(viele === "2 3 3 2 3 3", "ein Tween auf dem letzten Schritt bringt keinen leeren Klick mit", viele);
  } finally {
    if (b) await b.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  console.log(fehler.length ? `\n${fehler.length} von ${anzahl} fehlgeschlagen:\n- ` + fehler.join("\n- ")
                            : `\nalle ${anzahl} Punkte in Ordnung`);
  process.exit(fehler.length ? 1 : 0);
})().catch((e) => { console.error(e.stderr ? String(e.stderr) : e); process.exit(1); });
