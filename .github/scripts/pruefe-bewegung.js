// pruefe-bewegung.js — was sich zugleich bewegt, muss zusammen ankommen.
//
// Flug, Kamera, Leinwand, Folienwechsel und eingebettete Rahmen rechnen alle an
// denselben Rechtecken. Einzeln stimmten sie; zusammen maß einer den Stand, den
// der andere gerade verließ. Dazu Links, die der Zeiger nicht erreichte, der
// Sprung über Schritte einer Brücke und die Übersicht mit cue-Punkten.
//
//   node .github/scripts/pruefe-bewegung.js [--browser /pfad] [--nur flug]
//
// Gemessen wird, wo es geht, ohne Uhr: Unmittelbar nach dem Tastendruck, noch
// in derselben Aufgabe, werden alle Animationen angehalten und auf den
// Zeitpunkt gestellt, um den es geht. Eine langsame Maschine misst dasselbe.
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };
const NUR = arg("--nur", "");

const DECK = `#import "@preview/typstage:0.7.0": *
#show: presentation.with(transition: sys.inputs.wechsel)

== Links
#link("https://example.org/")[#text(30pt)[GRUND]]
#anim[#link("https://example.org/")[#text(30pt)[SCHRITT]]]
#anim[a]

== Kamera und Rahmen
#pin(<s>, box(width: 200pt, height: 80pt, fill: aqua)[Detail])
#embed(html: "<body><p>Rahmen</p>", width: 300pt, height: 120pt)
#camera(<s>, at: 2)
#anim(at: 3)[c]

== Kette auf der Leinwand
#stagger(morph: true, spacing: 40pt, $ 3x+5=20 $, $ 3x=15 $, $ x=5 $, $ x+1=6 $, $ x+2=7 $, $ x+3=8 $,
  $ x+4=9 $, $ x+5=10 $, $ x+6=11 $, $ x+7=12 $, $ x+8=13 $, $ x+9=14 $)

== Kamera und Flug
#place(top + left, dx: 200pt, dy: 40pt, pin(<k>, box(width: 240pt, height: 120pt, fill: luma(240))))
#place(top + left, dx: 210pt, dy: 50pt, morph(<f>, $ a^2+b^2 $, at: "2"))
#place(top + left, dx: 210pt, dy: 120pt, morph(<f>, $ b^2+a^2 $, at: "3"))
#place(top + left, dx: 230pt, dy: 50pt, morph(<f>, $ a^2+b^2+c^2 $, at: "4"))
#place(top + left, dx: 210pt, dy: 120pt, morph(<f>, $ c^2+a^2 $, at: "5-"))
#place(top + left, dx: 210pt, dy: 85pt, anim(at: "1-")[Nachbar])
#camera(<k>, at: "4-")

== Bruecke
#embed(html: "<body><script>window.L=[];addEventListener('message',e=>{if(e.data.jobs)L.push(...e.data.jobs.map(j=>j.x))});parent.postMessage({typstage:1,ready:1},'*')</script>", bridge: "b", width: 300pt, height: 100pt)
#bridge-job("b", (x: "eins"), at: "2")
#bridge-job("b", (x: "zwei"), at: "3")
#bridge-job("b", (x: "drei"), at: "4")

== Leinwand mit Rahmen
#anim[Erste]
#v(330pt)
#anim[Unten]
#embed(html: "<body><p>Rahmen", width: 300pt, height: 120pt, at: 3)

== Punkte
#cue("g", [- eins], [- zwei], [- drei])

== Wechsel A
#anim[Eins] #anim[Zwei]
#pin(<w>, box(width: 200pt, height: 80pt, fill: aqua)[Detail])
#camera(<w>, at: 1)

== Wechsel B
#anim[Eins]

== Wechsel C
#anim(at: "1-")[Eins]

== Kurzer Flug vor stehender Kamera
#place(top + left, dx: 200pt, dy: 40pt, pin(<l>, box(width: 240pt, height: 120pt, fill: luma(240))))
#camera(<l>, at: "2-", duration: 1400)
#place(top + left, dx: 210pt, dy: 50pt, morph(<m>, $ a^2+b^2 $, duration: 300, at: "3"))
#place(top + left, dx: 210pt, dy: 120pt, morph(<m>, $ b^2+a^2 $, duration: 300, at: "4-"))

== #link("https://example.org/")[KOPF]
#anim[Erste]
#v(330pt)
#anim[Unten]
`;

// Handgriffe, in die Seite gelegt.
const HELFER = `
window.LINKS = 0;
addEventListener("click", function (e) {
  if (e.target.closest && e.target.closest("a")) { LINKS++; e.preventDefault(); }
}, true);
window.ort = function () { var s = typstage.pruef.stand(); return (s.folie + 1) + "." + s.aufFolie; };
window.index = function (f, s) {
  return typstage.steps.findIndex(function (x) { return x.slide === f - 1 && x.step === s; });
};
window.geh = function (f, s, sanft) { typstage.goto(index(f, s), !sanft); };
window.kasten = function (e) { var r = e.getBoundingClientRect();
  return [r.left, r.top, r.width, r.height].map(Math.round); };
window.anhalten = function (t) {
  document.getAnimations().forEach(function (a) {
    try { a.pause(); a.currentTime = Math.min(t, a.effect.getComputedTiming().endTime); } catch (e) {}
  });
};
// Wie weit ankommende Geister bei der Landung neben ihrer Glyphe stehen.
window.landung = function () {
  var fly = document.getElementById("ts-fly"), ende = 0;
  fly.getAnimations({ subtree: true }).forEach(function (a) {
    if (a.effect.target.classList.contains("ts-ghost"))
      ende = Math.max(ende, a.effect.getComputedTiming().endTime);
  });
  anhalten(ende);
  var n = 0, weit = 0;
  [].forEach.call(fly.querySelectorAll(".ts-ghost"), function (g) {
    if (!g.tsQuelle) return;
    n++;
    var a = g.getBoundingClientRect(), b = g.tsQuelle.getBoundingClientRect();
    weit = Math.max(weit, Math.abs(a.left - b.left), Math.abs(a.top - b.top),
      Math.abs(a.right - b.right), Math.abs(a.bottom - b.bottom));
  });
  document.getAnimations().forEach(function (a) { try { a.play(); } catch (e) {} });
  return { n: n, weit: Math.round(weit) };
};
window.lagen = function (f) {
  return [].map.call(typstage.slides[f - 1].querySelectorAll(".ts-el"), function (e) {
    return [e.style.left, e.style.top].map(function (z) { return Math.round(parseFloat(z)); }).join("/");
  }).join(" ");
};
window.rahmen = function (f) {
  var r = typstage.slides[f - 1].querySelector("iframe");
  return JSON.stringify([kasten(r).slice(2), kasten(r.closest(".ts-el")).slice(2)]);
};
`;

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-bewegung-"));
  const klagen = [];
  let b;
  try {
    const pkg = path.join(tmp, "pkg", "preview", "typstage");
    fs.mkdirSync(pkg, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(pkg, "0.7.0"));
    fs.writeFileSync(path.join(tmp, "deck.typ"), DECK);
    for (const wechsel of ["slide", "fade", "flip", "cube"]) {
      execFileSync("typst", ["compile", "--format", "html", "--features", "html",
        "--package-path", path.join(tmp, "pkg"), "--root", tmp, "--input", "wechsel=" + wechsel,
        path.join(tmp, "deck.typ"), path.join(tmp, wechsel + ".html")],
        { stdio: ["ignore", "ignore", "pipe"] });
    }
    b = await starte(arg("--browser", chromePfad()));
    let fall = "";
    const klage = (t) => klagen.push(fall + ": " + t);
    const ev = (js) => b.ev(js);
    const evj = async (js) => JSON.parse(await b.ev("Promise.resolve(" + js + ").then(JSON.stringify)"));
    async function laden(wechsel) {
      await b.navigiere("file://" + path.join(tmp, wechsel + ".html"));
      const da = `location.pathname.endsWith("/${wechsel}.html") && !!(window.typstage && document.readyState === "complete")`;
      for (let i = 0; i < 80 && !await ev(da); i++) await schlaf(100);
      await ev(HELFER);
      await schlaf(300);
    }
    async function probe(name, wechsel, tun) {
      if (NUR && !name.includes(NUR)) return;
      fall = name;
      await laden(wechsel);
      try { await tun(); } catch (e) { klage(e.stack.split("\n").slice(0, 2).join(" ")); }
    }
    const mitte = (such) => evj(`(function () {
      var a = [].filter.call(typstage.slides[0].querySelectorAll("${such}"), function (x) {
        return x.getBoundingClientRect().width > 10; })[0];
      var r = a.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; })()`);

    // ── Links ───────────────────────────────────────────────────────────────
    const maus = async ([x, y]) => {
      for (const type of ["mousePressed", "mouseReleased"])
        await b.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
      await schlaf(200);
    };
    const tipp = async ([x, y]) => {
      await b.ruf("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
      await b.ruf("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] });
      await schlaf(500);
    };
    await probe("link: Maus", "slide", async () => {
      await ev("geh(1, 2)"); await schlaf(200);
      for (const [was, wo] of [["im Grund", ".ts-bg a"], ["aufgedeckt", ".ts-el a"]]) {
        await ev("LINKS = 0");
        await maus(await mitte(wo));
        const [l, o] = await evj("[LINKS, ort()]");
        if (l !== 1 || o !== "1.2") klage(`Klick auf den Link ${was}: ${l} Mal gefolgt, danach auf ${o} statt 1.2`);
      }
      // Was noch nicht da ist, darf keinen Klick fangen.
      await ev("geh(1, 1)"); await schlaf(200);
      await ev("LINKS = 0");
      await maus(await mitte(".ts-el a"));
      if (await ev("LINKS")) klage("ein noch verdeckter Link fängt den Klick");
    });
    await probe("link: Tipp", "slide", async () => {
      await b.ruf("Emulation.setTouchEmulationEnabled", { enabled: true });
      await ev("geh(1, 2)"); await schlaf(200);
      for (const [was, wo] of [["im Grund", ".ts-bg a"], ["aufgedeckt", ".ts-el a"]]) {
        await ev("LINKS = 0");
        await tipp(await mitte(wo));
        const [l, o] = await evj("[LINKS, ort()]");
        if (l !== 1 || o !== "1.2") klage(`Tipp auf den Link ${was}: ${l} Mal gefolgt, danach auf ${o} statt 1.2`);
      }
      await tipp([1200, 700]);
      const o = await ev("ort()");
      if (o !== "1.3") klage("ein Tipp daneben blättert nicht mehr: " + o);
      await b.ruf("Emulation.setTouchEmulationEnabled", { enabled: false });
    });

    // Eine Kachel der Übersicht trägt dieselben Links als Abschrift. Dort gilt
    // der Klick dem Sprung, sonst ginge vor der Klasse ein neuer Tab auf.
    await probe("link: Übersicht", "slide", async () => {
      for (const [f, s, wo] of [[1, 2, ".ts-el a"], [12, 1, ".ts-kopf a"]]) {
        await ev(`geh(${f}, ${s})`); await schlaf(200);
        await b.taste("o"); await schlaf(500);
        const ort = await evj(`(function () {
          var a = document.querySelectorAll("#ts-overview .ts-mini")[${f - 1}].querySelector("${wo}");
          if (!a) return null;
          a.scrollIntoView({ block: "center" });
          var r = a.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; })()`);
        if (!ort) { klage(`Folie ${f}: die Kachel hat kein ${wo}, die Probe misst nichts`); continue; }
        await ev("LINKS = 0");
        await maus(ort);
        const [l, offen] = await evj(`[LINKS, !!document.querySelector("#ts-overview[data-on]")]`);
        if (l) klage(`Folie ${f}: der Klick auf die Kachel folgt dem Link (${wo})`);
        if (offen) { klage(`Folie ${f}: der Klick auf die Kachel springt nicht`); await b.taste("o"); }
      }
    });

    // ── Rahmen ──────────────────────────────────────────────────────────────
    const passt = async (was, f, breit, hoch) => {
      const [r, k] = JSON.parse(await ev(`rahmen(${f})`));
      if (Math.abs(r[0] - k[0]) > 2 || Math.abs(r[1] - k[1]) > 2)
        klage(`${was}: Rahmen ${r.join("×")} im Kasten ${k.join("×")}`);
    };
    await probe("rahmen: Kamera", "slide", async () => {
      await ev("geh(2, 1)"); await schlaf(200);
      await passt("vor der Fahrt", 2);
      await ev("geh(2, 2)"); await schlaf(200);
      // Neu gestellt wird bei jeder neuen Größe der Bühne.
      await ev(`dispatchEvent(new Event("pageshow"))`); await schlaf(500);
      await passt("herangefahren und neu vermessen", 2);
      await ev("geh(2, 1)"); await schlaf(200);
      await passt("zurück auf der ganzen Folie", 2);
    });
    await probe("rahmen: Leinwand", "slide", async () => {
      await ev("geh(6, 3)"); await schlaf(300);
      if (!await ev(`parseFloat(typstage.slides[5].querySelector(".ts-ov").style.height) > 105`))
        klage("das Probedeck hat keine Leinwand");
      await passt("auf der Leinwand", 6);
    });

    // ── Flug ────────────────────────────────────────────────────────────────
    const landet = async (was, js) => {
      const m = await evj(`(function () { ${js}; return landung(); })()`);
      if (!m.n) klage(was + ": es fliegt nichts");
      else if (m.weit > 2) klage(`${was}: landet ${m.weit} px neben seinem Ziel`);
      await schlaf(1500);
    };
    await probe("flug: Leinwand", "slide", async () => {
      const n = await ev("typstage.steps.filter(function (x) { return x.slide === 2; }).length");
      await ev("geh(3, 2)"); await schlaf(300);
      for (let s = 3; s <= n; s++) await landet(`Schritt ${s}`, `geh(3, ${s}, true)`);
      for (let s = n - 1; s > 2; s--) await landet(`zurück auf ${s}`, `geh(3, ${s}, true)`);
      if (!await ev(`!!typstage.slides[2].querySelector(".ts-ov").style.width`)) klage("keine Leinwand");
    });
    await probe("flug: Kamera", "slide", async () => {
      await ev("geh(4, 2)"); await schlaf(300);
      for (const s of [3, 4, 5, 4, 3]) await landet(`auf Schritt ${s}`, `geh(4, ${s}, true)`);
      // Umgekehrt mitten im Flug: beide kommen zusammen zurück.
      await ev("geh(4, 3)"); await schlaf(300);
      const weit = await evj(`(function () {
        geh(4, 4, true); anhalten(350);
        document.getAnimations().forEach(function (a) { a.play(); });
        geh(4, 3, true);
        var ov = typstage.slides[3].querySelector(".ts-ov");
        var kam = ov.getAnimations()[0], g = document.querySelector("#ts-fly .ts-ghost").getAnimations()[0];
        return [kam.effect.getComputedTiming().endTime, g.currentTime]; })()`);
      if (Math.abs(weit[0] - weit[1]) > 60)
        klage(`umgekehrt braucht der Flug noch ${Math.round(weit[1])} ms, die Kamera ${Math.round(weit[0])}`);
    });
    // Steht die Kamera, gibt es nichts abzuwarten: der Flug behält seine Dauer.
    await probe("flug: stehende Kamera", "slide", async () => {
      await ev("geh(11, 3)"); await schlaf(300);
      const [n, d] = await evj(`(function () { geh(11, 4, true); var g = document.querySelectorAll("#ts-fly .ts-ghost"), d = 0;
        document.getElementById("ts-fly").getAnimations({ subtree: true }).forEach(function (a) {
          d = Math.max(d, a.effect.getComputedTiming().endTime); });
        return [g.length, d]; })()`);
      if (!n) klage("es fliegt nichts, die Probe misst nichts");
      if (d > 600) klage(`ein Flug von 300 ms dauert ${Math.round(d)} ms`);
      await schlaf(1500);
    });
    await probe("flug: Nachbar", "slide", async () => {
      // Im Stand herangefahren, und während die Kamera gerade fährt.
      for (const s of [4, 5]) {
        await ev(`geh(4, ${s - 1})`); await schlaf(300);
        const m = await evj(`(function () {
          var el = [].filter.call(typstage.slides[3].querySelectorAll(".ts-el"), function (e) {
            return e.querySelector("svg") && !e.classList.contains("ts-morph"); })[0];
          var vor = kasten(el);
          geh(4, ${s}, true); anhalten(0);
          var hoch = document.getElementById("ts-fly").contains(el), nach = kasten(el);
          anhalten(400);
          var p = el.parentNode, ov = getComputedStyle(typstage.slides[3].querySelector(".ts-ov")).transform;
          return { vor: vor, nach: nach, hoch: hoch, fahrt: getComputedStyle(p).transform === ov };
        })()`);
        if (!m.hoch) klage("der Nachbar zieht nicht hoch, das Probedeck misst nichts");
        if (m.vor.some((z, i) => Math.abs(z - m.nach[i]) > 2))
          klage(`auf Schritt ${s} springt er von ${m.vor} auf ${m.nach}`);
        if (!m.fahrt) klage(`auf Schritt ${s} fährt er nicht mit der Kamera`);
        await schlaf(1500);
        if (await ev(`document.getElementById("ts-fly").children.length`)) klage("nach dem Flug liegt noch etwas auf der Flugebene");
      }
    });

    // ── Brücke ──────────────────────────────────────────────────────────────
    await probe("bruecke: Sprung vorwärts", "slide", async () => {
      const L = `typstage.slides[4].querySelector("iframe").contentWindow.L`;
      await ev("geh(5, 1)"); await schlaf(500);
      await ev(`${L}.length = 0; geh(5, 4)`); await schlaf(300);
      const sprung = await ev(`${L}.join()`);
      await ev("geh(5, 1)"); await schlaf(200);
      await ev(`${L}.length = 0`);
      for (let i = 0; i < 3; i++) { await b.taste("ArrowRight"); await schlaf(200); }
      const einzeln = await ev(`${L}.join()`);
      if (einzeln !== "eins,zwei,drei") klage("einzeln kommt " + einzeln);
      if (sprung !== einzeln) klage(`der Sprung schickt „${sprung}“, einzeln kommt „${einzeln}“`);
    });

    // ── Übersicht ───────────────────────────────────────────────────────────
    await probe("übersicht: cue-Punkte", "slide", async () => {
      const zahl = `[].filter.call(M.querySelectorAll(".ts-el[data-ad]"), function (e) { return +e.style.opacity > 0.9; }).length`;
      const [ueber, vorschau, echt] = await evj(`(function () {
        var M = typstage.miniatur(6), a = ${zahl};
        M = typstage.sprecher.bild(6, 1); var c = ${zahl};
        M = typstage.slides[6]; return [a, c, ${zahl}]; })()`);
      if (ueber !== 3) klage(`die Kachel zeigt ${ueber} von 3 Punkten`);
      if (vorschau || echt) klage(`ungenannte Punkte stehen auch in der Vorschau (${vorschau}) oder auf der Folie (${echt})`);
    });

    // ── Folienwechsel ───────────────────────────────────────────────────────
    for (const wechsel of ["flip", "cube"]) {
      await probe("wechsel: " + wechsel + " schnell zurück", wechsel, async () => {
        await ev("geh(8, 2)"); await schlaf(300);
        const kam = `typstage.slides[7].querySelector(".ts-ov").style.transform`;
        const vor = await ev("lagen(8)");
        await ev("geh(8, 1)"); await schlaf(200);
        const kamVor = await ev(kam);
        for (const ms of [100, 200, 300]) {
          const nach = await ev(`(function () { geh(8, 2); geh(9, 1, true); anhalten(${ms});
            geh(8, 2, true); return lagen(8); })()`);
          if (nach !== vor) klage(`nach ${ms} ms zurück stehen die Elemente auf ${nach} statt ${vor}`);
          await schlaf(700);
        }
        // Und hinein in die Drehung: die Kamera liest dort ein \`pin\`.
        await ev("geh(7, 1)"); await schlaf(200);
        const kamNach = await ev(`(function () { geh(8, 1, true); return ${kam}; })()`);
        if (!kamVor || kamNach !== kamVor) klage(`die Kamera fährt auf ${kamNach || "nichts"} statt ${kamVor}`);
      });
    }
    await probe("wechsel: umgekehrt", "slide", async () => {
      await ev("geh(8, 2)"); await schlaf(300);
      const bild = `(function () { var c = getComputedStyle(typstage.slides[8]); return c.visibility + " " + (+c.opacity).toFixed(1); })()`;
      const [vor, nach] = await evj(`(function () { geh(8, 2); geh(9, 1, true); anhalten(150);
        document.getAnimations().forEach(function (a) { a.play(); });
        var v = ${bild}; geh(8, 2, true); return [v, ${bild}]; })()`);
      if (!/^visible 0\.[1-9]/.test(vor)) klage("die Probe misst nichts: " + vor);
      if (nach !== vor) klage(`die verlassene Folie springt von „${vor}“ auf „${nach}“`);
      await schlaf(900);
      const rest = await ev(`typstage.slides.map(function (f, i) {
        return getComputedStyle(f).visibility === "visible" ? i + 1 : ""; }).join("") + "|"
        + document.querySelectorAll(".ts-slide[data-off]").length`);
      if (rest !== "8|0") klage("danach steht " + rest + " statt nur Folie 8");
    });
    for (const [wechsel, was] of [["fade", "zIndex"], ["cube", "perspective"]]) {
      await probe("wechsel: zwei schnelle, " + wechsel, wechsel, async () => {
        await ev("geh(8, 2)"); await schlaf(300);
        const stand = `[typstage.slides[8].style.zIndex, typstage.slides[9].style.zIndex,
          document.getElementById("ts-stage").style.perspective ? 1 : 0].join()`;
        // Gelesen in dem Augenblick, in dem der erste durch ist und der zweite
        // noch läuft. Auf einer langsamen Maschine gibt es den nicht immer.
        let vor, nach, misst = false;
        for (let mal = 0; mal < 5 && !misst; mal++) {
          await ev("geh(8, 2)"); await schlaf(200);
          [vor, nach, misst] = await evj(`(async function () {
            var w = function (ms) { return new Promise(function (ok) { setTimeout(ok, ms); }); };
            geh(9, 1, true);
            var erste = typstage.slides[7].getAnimations()[0];
            await w(250);
            geh(10, 1, true);
            var zweite = typstage.slides[9].getAnimations()[0], v = ${stand};
            while (erste.playState === "running") await w(5);
            await w(30);
            return [v, ${stand}, zweite.playState === "running"];
          })()`);
        }
        if (!misst) klage("der zweite Wechsel läuft nie allein, die Probe misst nichts");
        if (vor !== nach) klage(`${was} mitten im zweiten Wechsel: erst ${vor}, dann ${nach}`);
        await schlaf(1200);
        const rest = await ev(stand);
        if (rest !== ",,0") klage("nach beiden Wechseln bleibt " + rest);
      });
    }
  } catch (e) {
    klagen.push("abgebrochen: " + (e.stderr ? String(e.stderr) : e.stack));
  } finally {
    if (b) await b.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  if (klagen.length) {
    console.log("Bewegung: " + klagen.length + " Beanstandung(en)");
    for (const k of klagen) console.log("  - " + k);
    process.exit(1);
  }
  console.log("Bewegung: Flug, Kamera, Leinwand, Wechsel und Rahmen kommen zusammen an");
})();
