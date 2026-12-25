// pruefe-malen.js — runde Linien, Textmarker, Radierer, Rückgängig
//
// Gezeichnet wird mit echten Zeigern am Pult, gemessen am Dokument der Klasse, an
// den Linien in Bühne und Pult und, beim Textmarker, an den Bildpunkten: Schrift
// unter ihm muss so dunkel (auf dunklem Grund so hell) bleiben, wie sie war.
//
//   node .github/scripts/pruefe-malen.js [--browser /pfad] [--nur rund]
const { weiche, urteil, schlaf } = require("./decklauf/weiche.js");
const { pngLesen } = require("./decklauf/zeigerdeck.js");
const arg = (n, sonst) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : sonst; };

// Ein Kasten in einer Farbe, die sonst nirgends steht: An ihm misst sich „Schrift“.
const deck = (thema, tinte) => `#import "@preview/typstage:0.7.0": *
#set text(lang: "de")
#show: presentation.with(title: [Malen], theme: "legacy.${thema}")

== Eins
#rect(width: 200pt, height: 24pt, fill: rgb("${tinte}"))
#gap("eins", width: 200pt)[a]
#place(dx: 40pt, dy: 60pt, rect(width: 100pt, height: 30pt, fill: rgb("${tinte}")))
#ink-area("fl", width: 60%, height: 5cm, fill: none)

== Zwei
Text

== Drei
#rect(width: 60pt, height: 24pt)
#pause
#ink-area("spaet", width: 60%, height: 5cm, fill: none)
`;

const HELFER = `
function D(w) { return frames[w || "A"].document; }
function q(s, w) { return D(w).querySelector(s); }
function K(w) { return frames[w || "S"].typstage.pruef.klasse(); }
function l(w) { return K(w).dok.striche; }
function stamm(i) { return i.replace(/\\.[0-9]+$/, ""); }
function namen(w) { return l(w).map(function (s) { return stamm(s.i); }).join(); }
function inhalt(w) { return JSON.stringify(l(w).map(function (s) { return [stamm(s.i), s.p, s.ab || 0]; })); }
function mitte(k) { var r = q('.ts-sp-fk[data-k="' + k + '"]').getBoundingClientRect(), o = frames.A.frameElement.getBoundingClientRect(); return [r.left + o.left + r.width / 2, r.top + o.top + r.height / 2]; }
function leuchtet() { return [...D().querySelectorAll(".ts-sp-leiste [aria-pressed=true]")].map(function (e) { return e.dataset.k; }).join(); }
function wahl(t) { return [...D().querySelectorAll("#ts-sp-blatt button")].find(function (b) { return b.getClientRects().length && (b.getAttribute("aria-label") || b.textContent) === t; }); }
function buehne(w) { var r = q("#ts-stage", w).getBoundingClientRect(), o = frames[w || "A"].frameElement.getBoundingClientRect(); return [r.left + o.left, r.top + o.top, r.width, r.height]; }
function kasten(sel, w) { var r = q(sel, w).getBoundingClientRect(), o = frames[w].frameElement.getBoundingClientRect(); return [r.left + o.left, r.top + o.top, r.width, r.height]; }
// Die Linien, wie sie gemalt sind, je Fenster und Ebene.
function linien(w, ort) { return [...D(w).querySelectorAll((ort || "#ts-ink") + " :is(polyline,path)")].map(function (n) { return n.getAttribute("points") || n.getAttribute("d"); }).join("|"); }
// Punkte eines Strichs in Punkt der Bühne.
function punkte(s) { var x = 0, y = 0, a = []; for (var i = 0; i < s.p.length; i += 2) { x += s.p[i]; y += s.p[i + 1]; a.push([x / 10, y / 10]); } return a; }
function knick(a) { var m = 0; for (var i = 1; i < a.length - 1; i++) { var u = [a[i][0] - a[i-1][0], a[i][1] - a[i-1][1]], v = [a[i+1][0] - a[i][0], a[i+1][1] - a[i][1]];
  m = Math.max(m, Math.abs(Math.atan2(u[0] * v[1] - u[1] * v[0], u[0] * v[0] + u[1] * v[1])) * 57.2958); } return m; }
function weit(p, a) { var m = 1e9; for (var i = 0; i < a.length - 1; i++) { var x = a[i+1][0] - a[i][0], y = a[i+1][1] - a[i][1], n = x * x + y * y,
  t = n ? Math.max(0, Math.min(1, ((p[0] - a[i][0]) * x + (p[1] - a[i][1]) * y) / n)) : 0; m = Math.min(m, Math.hypot(p[0] - a[i][0] - t * x, p[1] - a[i][1] - t * y)); } return m; }
function abstand(a, b) { return Math.max.apply(null, a.map(function (p) { return weit(p, b); })); }
function zahlen(t) { return t.trim().split(/[ML ]+/).filter(Boolean).map(function (p) { return p.split(",").map(Number); }); }
`;

(async () => {
  const klagen = [], NUR = arg("--nur", "");
  await Promise.all([["klar", "#010203", false], ["night", "#fdfcfb", true]].map(async ([thema, tinte, dunkel]) => {
    const w = await weiche({ name: "malen", deck: deck(thema, tinte), helfer: HELFER, browser: arg("--browser"),
      nur: (n) => /^dunkel/.test(n) === dunkel && n.includes(NUR) });
    const { ev, b, gleich, bleibt, faelle, klage } = w;
    const zeiger = (type, p, art) => b.ruf("Input.dispatchMouseEvent",
      { type, x: p[0], y: p[1], button: "left", buttons: type === "mouseReleased" ? 0 : 1, clickCount: 1, pointerType: art || "mouse" });
    const taste = (k, shift) => ev(`taste("A", ${JSON.stringify(k)}, { shiftKey: ${!!shift} })`);
    const knopf = async (k) => {
      await schlaf(430);
      const m = await ev(`mitte("${k}")`);
      await zeiger("mousePressed", m); await zeiger("mouseReleased", m); await schlaf(120);
    };
    // Die Einstellungen des Werkzeugs: Blatt auf, wählen, Blatt zu.
    const stelle = async (...was) => {
      await knopf("zeichnen"); await schlaf(430);
      for (const t of was) {
        const [reihe, wert] = t;
        await ev(`[...q("#ts-sp-blatt").querySelectorAll(".ts-sp-werkreihe")][${reihe}].querySelectorAll("button")[${wert}].click()`);
      }
      await gleich("das Blatt bleibt offen", `q("#ts-sp-blatt").hidden`, false, 300);
      await taste("Escape"); await schlaf(100);
    };
    // Ein Zug durch Bruchteile der Folie. `halt` lässt ihn offen.
    const zug = async (punkte, o = {}) => {
      const r = await ev("buehne()"), P = punkte.map((p) => [r[0] + p[0] * r[2], r[1] + p[1] * r[3]]);
      await zeiger("mousePressed", P[0], o.art);
      for (let i = 1; i < P.length; i++) for (let k = 1; k <= (o.schritte || 1); k++) {
        const t = k / (o.schritte || 1);
        await zeiger("mouseMoved", [P[i - 1][0] + t * (P[i][0] - P[i - 1][0]), P[i - 1][1] + t * (P[i][1] - P[i - 1][1])], o.art);
      }
      if (o.halt) return P[P.length - 1];
      await zeiger("mouseReleased", P[P.length - 1], o.art); await schlaf(o.ruhe == null ? 250 : o.ruhe);
    };
    const auf = async (pult) => {
      await b.ruf("Emulation.setDeviceMetricsOverride", { width: 1600, height: 1200, deviceScaleFactor: 1, mobile: false });
      await ev(`frames.${pult || "A"}.frameElement.style.cssText = "position:fixed;left:0;top:440px;border:0;z-index:9;width:1000px;height:740px"`);
      await schlaf(300); await ev(`geh("A", 2, 1)`); await schlaf(600);
    };
    // Mittelwert eines kleinen Felds im Bild.
    const foto = async () => {
      const f = pngLesen(await b.bild());
      return (x, y) => { const s = [0, 0, 0]; for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) {
        f.punkt(Math.round(x) + i, Math.round(y) + j).forEach((v, c) => { s[c] += v / 9; }); } return s; };
    };
    const fern = (a, c) => Math.max(...a.map((v, i) => Math.abs(v - c[i])));

    try {
      await faelle("runde Linien", 1, async () => {
        await auf();
        const kreis = [...Array(26)].map((_, i) => [.75 + .1 * Math.cos(i * 2 * Math.PI / 25), .4 + .1 * 16 / 9 * Math.sin(i * 2 * Math.PI / 25)]);
        const ende = await zug(kreis, { halt: true }); await schlaf(200);
        const vor = await ev(`zahlen(linien("S"))`);
        await zeiger("mouseReleased", ende); await schlaf(400);
        const nach = await ev(`punkte(l()[0])`);
        const k = await ev(`knick(punkte(l()[0]))`);
        if (k > 10) klage("der Kreis hat Ecken: Knick " + k.toFixed(1) + "°");
        const mass = [841.89, 473.56], roh = kreis.map((p) => [p[0] * mass[0], p[1] * mass[1]]);
        const d = await ev(`abstand(${JSON.stringify(roh)}, punkte(l()[0]))`);
        // Der Zeiger kennt nur ganze Bildpunkte: 0,3 Punkt und ein halber davon.
        if (d > .3 + .5 * mass[0] / (await ev("buehne()"))[2] * 1.5) klage("ein Rohpunkt liegt " + d.toFixed(2) + " pt neben der Linie");
        const s = await ev(`Math.max(abstand(${JSON.stringify(vor)}, ${JSON.stringify(nach)}), abstand(${JSON.stringify(nach)}, ${JSON.stringify(vor)}))`);
        if (s > .3) klage("beim Loslassen springt die Linie um " + s.toFixed(2) + " pt");
        await gleich("Bühne und Pult malen dasselbe", `linien("S") === linien("A")`, true, 1000);
        await gleich("und das, was im Dokument steht", `abstand(zahlen(linien("S")), punkte(l()[0])) < .06`, true, 0);
        // Ecken bleiben Ecken.
        const zacken = [[.1, .85], [.15, .7], [.2, .85], [.25, .7], [.3, .85]];
        await zug(zacken); await zug([[.4, .7], [.5, .7], [.5, .85], [.4, .85], [.4, .7]]);
        for (const i of [1, 2]) {
          const p = await ev(`punkte(l()[${i}]).length`);
          if (p !== 5) klage("Zickzack und Rechteck haben fünf Punkte, Strich " + i + " hat " + p);
        }
        // Mehr Rohpunkte, als ein Strich haben darf: Er wird gröber, aber nicht kürzer.
        await ev(`(function () { for (var i = 0; i <= 2600; i++) frames.A.typstage.sprecher.malen({ n: 9, x: .1 + .8 * i / 2600, y: .5 + .002 * (i % 2) }); })()`);
        await gleich("ein sehr langer Strich", `l().length === 4 && l()[3].p.length <= 4000 && Math.abs(punkte(l()[3]).pop()[0] - .9 * 841.89) < .2`, true, 4000);
        await gleich("im Saal wie am Pult", `inhalt("S") === inhalt("A")`, true, 1500);
      });

      await faelle("Textmarker bedienen", 1, async () => {
        await auf();
        const plaetze = () => ev(`[...D().querySelectorAll(".ts-sp-leiste button")].map(function (e) { var r = e.getBoundingClientRect(); return [r.left, r.top, r.width].map(Math.round).join(); }).join(" ")`);
        const vorher = await plaetze();
        await gleich("anfangs der Stift", "leuchtet()", "stift,f0", 500);
        await knopf("marker"); await gleich("nur der Marker leuchtet", "leuchtet()", "f0,marker", 300);
        await gleich("vier Farben, eckig", `[...D().querySelectorAll(".ts-sp-leiste [data-eckig]")].length + q('.ts-sp-fk[data-k="f0"]').getAttribute("aria-label")`, "4Gelb", 0);
        if (await plaetze() !== vorher) klage("die Leiste bewegt sich, wenn der Marker angeht");
        // Schon der erste Punkt sagt, was er ist: Sonst blitzte ein deckender Strich auf.
        await ev("MIT = []");
        await zug([[.05, .9], [.3, .9]], { schritte: 4 });
        await gleich("jeder Punkt trägt m", `MIT.filter(function (x) { return x[1].kanal === "tinte" && x[0] === "A"; }).map(function (x) { return JSON.stringify(x[1]); }).filter(function (t) { return /"x":/.test(t) && !/"m":1/.test(t); }).length`, 0, 0);
        await ev("MIT = null");
        await gleich("so steht er im Dokument", `[l()[0].m, l()[0].f, l()[0].w].join()`, "1,#ffe600,20", 800);
        await gleich("in seiner eigenen Ebene", `["S", "A"].map(function (w) { return q("#ts-marker", w).querySelectorAll("polyline").length + "/" + q("#ts-ink", w).querySelectorAll("polyline").length; }).join()`, "1/0,1/0", 500);
        // Ein Tipp malt nichts, auch mit dem Stift nicht.
        await zug([[.5, .95]]); await zug([[.5, .95]], { art: "pen" });
        await gleich("ein Tipp malt nichts", "l().length", 1, 0);
        // Quer über die Lücke: Sie bleibt leer und lässt sich noch antippen.
        const g = await ev(`(function () { var r = q(".ts-slide[data-on] .ts-gap").getBoundingClientRect(), s = q("#ts-stage").getBoundingClientRect(); return [(r.left - s.left) / s.width, (r.top + r.height / 2 - s.top) / s.height, r.width / s.width]; })()`);
        await zug([[g[0] + .02, g[1]], [g[0] + g[2] - .02, g[1]]], { schritte: 4 });
        await gleich("der Zug liegt auf der Folie", `l().length + l()[1].an.slice(0, 6)`, "2folie:", 800);
        await gleich("die Lücke gilt nicht als beschrieben", `q(".ts-slide[data-on] .ts-gap", "S").hasAttribute("data-voll")`, false, 0);
        await knopf("stift"); await zug([[g[0] + g[2] / 2, g[1]]]);
        await gleich("sie geht noch auf", `q(".ts-slide[data-on] .ts-gap", "S").hasAttribute("data-auf")`, true, 1000);
        // Tasten.
        await taste("M", true); await gleich("⇧M", "leuchtet()", "f0,marker", 300);
        await taste("c"); await gleich("c läuft über seine Farben", "leuchtet()", "f1,marker", 300);
        await taste("M", true); await gleich("⇧M zurück", "leuchtet()", "stift,f0", 300);
        await knopf("radier"); await gleich("Radierer allein", "leuchtet()", "radier", 300);
        await knopf("radier"); await gleich("und zurück zum Stift", "leuchtet()", "stift,f0", 300);
        await knopf("marker"); await knopf("radier"); await knopf("f2"); await gleich("eine Farbe führt aus dem Radierer zurück", "leuchtet()", "f2,marker", 300);
        await knopf("stift"); await knopf("stift"); await gleich("Stift zweimal: der Finger zeigt", "leuchtet()", "", 300);
        // Vom Marker führt m erst zum Stift, dann zum Zeiger. Der Pencil schreibt auch dort.
        await knopf("marker"); await taste("m"); await gleich("m: vom Marker zum Stift", "leuchtet()", "stift,f0", 300); await taste("m");
        await gleich("Zeiger", "leuchtet()", "", 300);
        const davor = await ev("l().length"); await zug([[.05, .95], [.3, .95]], { art: "pen", schritte: 4 });
        await gleich("der Pencil schreibt trotzdem", `l().length - ${davor} + "/" + (l()[l().length - 1].m || 0)`, "1/0", 800);
      });

      await faelle("Stärken", 1, async () => {
        await auf();
        await stelle([0, 2], [1, 0]);
        await zug([[.1, .9], [.3, .9]]); await knopf("marker"); await zug([[.1, .8], [.3, .8]]);
        await gleich("gelten für den nächsten Strich", "l().map(function (s) { return s.w; }).join()", "5.5,12", 800);
        await gleich("gemerkt ist nur die Abweichung", `JSON.stringify(JSON.parse(frames.A.localStorage.getItem("typstage:pult:v1")).werk)`, '{"stift":2,"marker":0}', 800);
        await w.neu("A"); await zug([[.1, .7], [.3, .7]]);
        await gleich("nach dem Neuladen", "l()[2].w", 5.5, 800);
        await stelle([0, 1], [1, 1]);
        await gleich("Vorgabe: nichts gemerkt", `(JSON.parse(frames.A.localStorage.getItem("typstage:pult:v1") || "{}")).werk === undefined`, true, 800);
      });

      const farben = async (name) => {
        await faelle(name, 1, async () => {
          await auf();
          const wo = `path[fill="${tinte}"]`, sl = ".ts-slide[data-on] ";
          const an = async (sel, fenster) => { const r = await ev(`kasten(${JSON.stringify(sel)}, "${fenster || "S"}")`); return r; };
          const erst = await an(sl + ".ts-bg " + wo).catch(() => null) || await an(sl + wo);
          const fl = await ev(`(function () { var a = [...D("S").querySelectorAll('.ts-slide[data-on] ${wo}')], o = frames.S.frameElement.getBoundingClientRect(); var r = a[a.length - 1].getBoundingClientRect(); return [r.left + o.left, r.top + o.top, r.width, r.height]; })()`);
          const S = await ev(`buehne("S")`), teil = (x, y) => [(x - S[0]) / S[2], (y - S[1]) / S[3]];
          const vor = await foto();
          await knopf("marker");
          // Über den Kasten hinaus, zweimal übereinander, einmal auf der Folie, einmal auf der Fläche.
          for (const r of [erst, fl]) for (let i = 0; i < 2; i++) await zug([teil(r[0] + 10, r[1] + r[3] / 2), teil(r[0] + r[2] + 40, r[1] + r[3] / 2)], { schritte: 4 });
          await gleich("zwei auf der Folie, zwei auf der Fläche", `l().map(function (s) { return s.an[1]; }).join("")`, "ooll", 800);
          await schlaf(300);
          const nach = await foto();
          for (const [was, r] of [["Folie", erst], ["Fläche", fl]]) {
            const y = r[1] + r[3] / 2, innen = [r[0] + r[2] / 2, y], neben = [r[0] + r[2] + 25, y];
            if (fern(vor(...innen), nach(...innen)) > 25) klage(was + ": die Schrift ändert sich von " + vor(...innen).map(Math.round) + " zu " + nach(...innen).map(Math.round));
            // Gelb, malgenommen, oder ein Drittel davon aufgehellt: wie auf Papier.
            const soll = vor(...neben).map((g, i) => { const f = [255, 230, 0][i]; return dunkel ? 255 - (255 - g) * (255 - .34 * f) / 255 : g * f / 255; });
            if (fern(soll, nach(...neben)) > 5) klage(was + ": neben der Schrift steht " + nach(...neben).map(Math.round) + " statt " + soll.map(Math.round));
            // Einmal und zweimal überstrichen sieht gleich aus.
            await taste("z"); await schlaf(200);
          }
          const einmal = await foto();
          for (const [was, r] of [["Fläche", fl]]) {
            const p = [r[0] + r[2] + 25, r[1] + r[3] / 2];
            if (fern(einmal(...p), nach(...p)) < 20) klage(was + ": zwei z nehmen zwei Striche der Fläche");
          }
          // Dieselbe Farbe wie auf der Bühne: Übersicht, Vorschau, Druck.
          const F = [erst[0] + erst[2] + 25, erst[1] + erst[3] / 2], soll = nach(...F), v = teil(...F);
          await ev(`frames.S.dispatchEvent(new frames.S.Event("beforeprint"))`);
          await gleich("im Druck ein eigenes SVG mit derselben Mischung", `(function () { var n = q(".ts-drucktinte[data-marker]", "S"); return frames.S.getComputedStyle(n).mixBlendMode + q("polyline", "S").getAttribute("stroke").length; })()`, (dunkel ? "screen" : "multiply") + "7", 500);
          await ev(`frames.S.dispatchEvent(new frames.S.Event("afterprint"))`);
          await ev(`geh("A", 1, 1)`); await schlaf(900);
          const V = await an(".ts-sp-vorbild .ts-mini", "A"), f2 = await foto();
          await gleich("die Vorschau hat die Ebene", `frames.A.getComputedStyle(q(".ts-sp-vorbild .ts-tinte[data-marker]")).mixBlendMode`, dunkel ? "screen" : "multiply", 500);
          const im = f2(V[0] + v[0] * V[2], V[1] + v[1] * V[3]), da = f2(V[0] + .97 * V[2], V[1] + v[1] * V[3]);
          if (fern(im, da) < 25) klage("in der Vorschau ist der Marker nicht zu sehen, " + im.map(Math.round));
          await ev(`geh("A", 2, 1)`); await schlaf(500); await taste("o"); await schlaf(900);
          const T = await an("#ts-overview .ts-mini[data-hier]", "A"), f3 = await foto();
          if (fern(f3(T[0] + v[0] * T[2], T[1] + v[1] * T[3]), soll) > 12) klage("in der Übersicht eine andere Farbe, " + f3(T[0] + v[0] * T[2], T[1] + v[1] * T[3]).map(Math.round) + " statt " + soll.map(Math.round));
          await taste("o"); await schlaf(400);
          // Die Tafel hat ihr eigenes Papier. Es entscheidet, nicht die Folie darunter.
          await taste("B", true); await schlaf(700); await knopf("marker");
          await zug([[.2, .5], [.6, .5]], { schritte: 4 }); await schlaf(300);
          const hell = await ev(`frames.S.getComputedStyle(q("#ts-marker", "S")).mixBlendMode === (/^#[0-4]/.test(q("#ts-tafel", "S").dataset.papier) ? "screen" : "multiply")`);
          if (!hell) klage("auf der Tafel mischt er falsch");
          await taste(".");
          await gleich("schwarz deckt ihn", `frames.S.getComputedStyle(q("#ts-marker", "S")).opacity`, "0", 1200);
        });
      };
      await farben("Marker hinter der Schrift");
      await farben("dunkel: Marker hinter der Schrift");

      const drei = async () => { for (const y of [.7, .8, .9]) await zug([[.1, y], [.5, y]], { schritte: 4 }); await gleich("drei Striche", "l().length", 3, 1000); };
      await faelle("Rückgängig", 2, async () => {
        await auf(); await gleich("anfangs blass", `q('.ts-sp-fk[data-k="undo"]').disabled`, true, 300);
        await drei();
        const alle = await ev("inhalt()"), n = (await ev("namen()")).split(",");
        await knopf("radier"); await zug([[.3, .75], [.3, .85]], { schritte: 4 });
        await gleich("der mittlere ist weg", "namen()", [n[0], n[2]].join(), 800);
        await knopf("undo"); await gleich("und wieder da, an seinem Platz", "inhalt()", alle, 800);
        await gleich("überall", `inhalt("A") === inhalt() && inhalt("B") === inhalt()`, true, 1500);
        // Zwei in einem Zug sind ein Griff. Das andere Pult holt ihn zurück.
        await zug([[.3, .65], [.3, .85]], { schritte: 6 }); await gleich("zwei in einem Zug", "namen()", n[2], 800);
        await ev(`taste("B", "z")`); await gleich("ein z vom anderen Pult", "inhalt()", alle, 1200);
        // Danach Gemaltes geht zuerst.
        await zug([[.3, .75], [.3, .85]], { schritte: 4 }); await knopf("stift"); await zug([[.6, .8], [.8, .8]]);
        await taste("z"); await gleich("erst der neue Strich", "namen()", [n[0], n[2]].join(), 800);
        await taste("z"); await gleich("dann der Radierer", "inhalt()", alle, 800);
        // Leeren fragt nicht und ist auch nur ein Griff.
        await taste("x"); await gleich("x leert", "l().length", 0, 800);
        await gleich("Rückgängig geht noch", `q('.ts-sp-fk[data-k="undo"]').disabled`, false, 300);
        await w.neu("S"); await w.neu("A"); await ev(`geh("A", 2, 1)`); await schlaf(500);
        await taste("z"); await gleich("auch nach dem Neuladen", "inhalt()", alle, 1200);
        for (let i = 0; i < 3; i++) { await taste("z"); await schlaf(150); }
        await gleich("drei z nehmen drei Striche", "l().length", 0, 800);
      });

      await faelle("Rückgängig und verdeckte Tinte", 2, async () => {
        await auf(); await ev(`geh("A", 4, 1)`); await schlaf(400);
        await zug([[.2, .85], [.5, .85]]); await zug([[.2, .95], [.5, .95]]);
        await ev(`geh("A", 4, 2)`); await schlaf(400);
        const F = JSON.parse(await ev(`JSON.stringify([buehne(), kasten('[data-fl-name="spaet"]', "A")])`)), rel = (x, y) => [(F[1][0] + x * F[1][2] - F[0][0]) / F[0][2], (F[1][1] + y * F[1][3] - F[0][1]) / F[0][3]];
        await zug([rel(.2, .5), rel(.6, .5)]);
        await gleich("drei Striche, einer auf der Fläche", `l().map(function (s) { return /^flaeche/.test(s.an); }).join()`, "false,false,true", 800);
        const alle = await ev("inhalt()");
        await ev(`geh("A", 4, 1)`); await schlaf(400);
        await knopf("radier"); await zug([[.3, .8], [.3, .89]], { schritte: 4 }); await gleich("einer weg", "l().length", 2, 800);
        await ev(`geh("A", 4, 2)`); await schlaf(400);
        await taste("z"); await gleich("z holt den radierten, der verdeckte bleibt", "inhalt()", alle, 800);
        await ev(`geh("A", 4, 1)`); await schlaf(400); await taste("x"); await gleich("x lässt den verdeckten", "l().length", 1, 800);
        await ev(`geh("A", 4, 2)`); await schlaf(400); await taste("z"); await gleich("z holt beide", "inhalt()", alle, 800);
        // Andersherum: beim Radieren zu sehen, beim Rückgängig verdeckt.
        await zug([[.3, .8], [.3, .89]], { schritte: 4 }); await gleich("wieder einer weg", "l().length", 2, 800);
        await ev(`geh("A", 4, 1)`); await schlaf(400); await taste("z"); await gleich("z holt ihn auch, wenn die Fläche verdeckt ist", "inhalt()", alle, 800);
      });

      await faelle("radiert, dann geleert", 2, async () => {
        await auf(); await drei(); const alle = await ev("inhalt()");
        await knopf("radier"); await zug([[.3, .75], [.3, .85]], { schritte: 4 }); await gleich("einer weg", "l().length", 2, 800);
        await taste("x"); await gleich("alle weg", "l().length", 0, 800);
        await taste("z"); await gleich("erst das Leeren", "l().length", 2, 800);
        await taste("z"); await gleich("dann der Radierer", "inhalt()", alle, 800);
      });

      await faelle("ein Radierzug über zwei Folien", 2, async () => {
        await auf(); await zug([[.1, .8], [.5, .8]]); await ev(`geh("A", 3, 1)`); await schlaf(400); await zug([[.1, .8], [.5, .8]]);
        const alle = await ev("inhalt()"); await knopf("radier");
        const p = await zug([[.3, .7], [.3, .9]], { schritte: 5, halt: true }); await schlaf(200);
        await ev(`geh("A", 2, 1)`); await schlaf(500);
        const r = await ev("buehne()");
        for (const y of [.9, .85, .8, .75, .7]) { await zeiger("mouseMoved", [p[0], r[1] + y * r[3]]); await schlaf(30); }
        await zeiger("mouseReleased", [p[0], r[1] + .7 * r[3]]); await gleich("beide weg", "l().length", 0, 800);
        await taste("z"); await gleich("z gilt der Folie, die dasteht", `l().map(function (s) { return s.an; }).length`, 1, 800);
        await ev(`geh("A", 3, 1)`); await schlaf(400); await taste("z"); await gleich("dort der andere", "inhalt()", alle, 800);
      });

      await faelle("eingefroren, radiert, neu geladen", 2, async () => {
        await auf(); await zug([[.1, .6], [.5, .6]], { schritte: 6 }); await knopf("radier");
        const saal = await ev(`linien("S", ".ts-slide .ts-fltinte")`);
        await taste("e"); await schlaf(400); await zug([[.2, .5], [.2, .7]], { schritte: 6 });
        await gleich("am Pult weg", `l("A").length`, 0, 800);
        await w.neu("S"); await schlaf(600);
        await gleich("im Saal steht er noch", `linien("S", ".ts-slide .ts-fltinte")`, saal, 2000);
        await taste("e"); await gleich("aufgetaut nicht mehr", `linien("S", ".ts-slide .ts-fltinte")`, "", 2000);
      });

      await faelle("nach dem Stift der Finger", 1, async () => {
        await auf(); await b.ruf("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
        const finger = (type, p) => b.ruf("Input.dispatchTouchEvent", { type, touchPoints: p ? [{ x: p[0], y: p[1] }] : [] });
        const wisch = async (y) => { const r = await ev("buehne()"); await finger("touchStart", [r[0] + .6 * r[2], r[1] + y * r[3]]); for (const x of [.65, .7, .75]) await finger("touchMove", [r[0] + x * r[2], r[1] + y * r[3]]); await finger("touchEnd"); await schlaf(300); };
        try {
          await zug([[.6, .9], [.8, .9]], { art: "pen" }); await gleich("der Stift schreibt", "l().length", 1, 800);
          await wisch(.8); await bleibt("danach zeigt der Finger", "l().length", 1, 400);
          const m = await ev(`mitte("marker")`); await schlaf(430); await finger("touchStart", m); await finger("touchEnd"); await schlaf(200);
          await wisch(.8); await gleich("wer den Marker mit dem Finger nimmt, malt damit", "l().length", 2, 800);
          await zug([[.6, .7], [.8, .7]], { art: "pen" }); await gleich("wieder der Stift", "l().length", 3, 800);
          await wisch(.6); await bleibt("und der Finger zeigt", "l().length", 3, 400);
        } finally { await b.ruf("Emulation.setTouchEmulationEnabled", { enabled: false }); }
      });

      await faelle("nur die Stelle", 2, async () => {
        await auf(); await zug([[.1, .8], [.5, .8]], { schritte: 6 });
        const vorher = await ev("inhalt()"), i = await ev("l()[0].i");
        await stelle([2, 1]); await knopf("radier");
        await zug([[.3, .7], [.3, .9]], { schritte: 6 });
        await gleich("zwei Stücke, dieselbe Kennung, nichts gelöscht", `[l().length, l()[0].i, (l()[0].ab || []).length, l()[0].r > 0, K().dok.geloescht.length].join()`, `1,${i},1,true,0`, 1000);
        const mass = await ev("buehne()"), pt = mass[2] / 841.89;
        // Die Lücke ist so breit wie der Radierer samt Strich.
        const spalt = await ev(`(function () { var s = l()[0], p = punkte(s), a = s.ab[0]; return p[a][0] - p[a - 1][0]; })()`);
        const breit = 2 * (Math.max(6, .012 * mass[2]) / pt + 1.6);
        if (Math.abs(spalt - breit) * pt > 1) klage("die Lücke misst " + (spalt * pt).toFixed(1) + " px, der Radierer " + (breit * pt).toFixed(1));
        await gleich("überall gleich", `inhalt("A") === inhalt() && inhalt("B") === inhalt() && linien("S") === linien("A") && /M.*M/.test(linien("S"))`, true, 1500);
        await taste("z"); await gleich("ein z heilt den Zug", "inhalt()", vorher, 800);
        // Das Ende eines Zickzacks: Übrig bleiben weniger Punkte, und es gilt trotzdem.
        await knopf("stift"); await zug([[.6, .85], [.65, .7], [.7, .85], [.75, .7], [.8, .85]]);
        await knopf("radier"); await zug([[.8, .87], [.75, .72], [.75, .68]], { schritte: 8 });
        await gleich("ein Ende weg", `l()[1].p.length < 10 && punkte(l()[1]).pop()[0] < .745 * 841.89`, true, 1000);
        await taste("z"); await taste("z"); await gleich("zurück", "inhalt()", vorher, 1000);
        // Ein Schnitt, dann „Ganzer Strich“: Er nimmt nur das Stück unter sich.
        await zug([[.3, .7], [.3, .9]], { schritte: 6 }); await stelle([2, 0]);
        await zug([[.15, .7], [.15, .9]], { schritte: 6 });
        await gleich("ganzer Strich nimmt das Stück", `l().length + "/" + (l()[0].ab || []).length + "/" + (punkte(l()[0])[0][0] > 250)`, "1/0/true", 800);
        await zug([[.45, .7], [.45, .9]], { schritte: 6 }); await gleich("das letzte Stück ist der Strich", "l().length", 0, 800);
        for (let k = 0; k < 3; k++) { await taste("z"); await schlaf(200); }
        await gleich("drei Züge, drei z", "inhalt()", vorher, 800);
      });

      await faelle("radieren unter schlechten Bedingungen", 2, async () => {
        await auf(); await zug([[.1, .6], [.5, .6]], { schritte: 6 }); await stelle([2, 1]); await knopf("radier");
        const ganz = await ev(`JSON.stringify(l()[0])`), saal = await ev(`linien("S", ".ts-slide .ts-fltinte")`);
        // Der Strich liegt auf der Fläche. Eingefroren ändert sich dort im Saal nichts.
        await taste("e"); await schlaf(400); await zug([[.2, .5], [.2, .7]], { schritte: 6 });
        await gleich("am Pult geschnitten", `(l("A")[0].ab || []).length`, 1, 800);
        // Neu gemalt wird dort erst, wenn etwas geht: ein Strich auf der Folie und sein z.
        await ev(`[0, .1].forEach(function (x) { frames.A.typstage.sprecher.malen({ n: 5, x: .7 + x, y: .9 }); })`); await schlaf(700); await taste("z"); await schlaf(200);
        await bleibt("der eingefrorene Saal nicht", `linien("S", ".ts-slide .ts-fltinte")`, saal, 500);
        await taste("e"); await gleich("danach schon", `/M.*M/.test(linien("S", ".ts-slide .ts-fltinte"))`, true, 1500);
        // Ein spätes Ende ohne Fassung schließt die Lücke nicht.
        await ev(`frames.B.typstage.sprecher.malen({ b: "ende", strich: ${ganz} })`);
        await bleibt("ein altes Ende heilt nichts", `["S", "A", "B"].map(function (w) { return (l(w)[0].ab || []).length; }).join()`, "1,1,1", 600);
        // Ohne Leitung geschnitten: Es kommt nach.
        await ev(`leitung("A", false)`); await zug([[.4, .5], [.4, .7]], { schritte: 6 });
        await gleich("am Pult zwei Lücken", `(l("A")[0].ab || []).length`, 2, 500);
        await schlaf(3000); await ev(`leitung("A", true)`); await gleich("im Saal auch", `(l("S")[0].ab || []).length`, 2, 15000);
        // Zwei Pulte schneiden denselben Strich zugleich: Am Ende steht überall dasselbe.
        await ev(`ZEIT.A = 60; ZEIT.B = 90;`);
        const s = JSON.parse(await ev(`JSON.stringify(l()[0])`));
        const teil = (weg) => { const x = JSON.parse(JSON.stringify(s)); x.r = (x.r || 0) + 1; x.p = x.p.slice(); x.p[1] += weg; return JSON.stringify(x); };
        await ev(`frames.A.typstage.sprecher.malen({ b: "ende", strich: ${teil(20)}, gr: "aaaaaa-1", nl: "" }); frames.B.typstage.sprecher.malen({ b: "ende", strich: ${teil(40)}, gr: "bbbbbb-1", nl: "" });`);
        await schlaf(600);
        await gleich("überall dieselbe Fassung", `inhalt("A") === inhalt("S") && inhalt("B") === inhalt("S")`, true, 3000);
        // Mitten im Zug neu geladen: Was bis dahin weg war, ist weg und gültig.
        await ev(`ZEIT.A = 0; ZEIT.B = 0;`);
        await zug([[.3, .5], [.3, .65], [.3, .67]], { schritte: 5, halt: true }); await schlaf(150);
        await w.laden("A"); await w.bereit("A"); await schlaf(2200);
        await gleich("abgebrochener Zug", `inhalt("A") === inhalt("S") && (l()[0].ab || []).length >= 2`, true, 1500);
      });
      klagen.push(...w.klagen);
    } finally { await w.ende(); }
  }));
  urteil("Malen", klagen, "Linien sind rund, der Marker liegt hinter der Schrift, der Radierer trifft, z holt zurück");
})().catch((e) => { console.error(e); process.exit(1); });
