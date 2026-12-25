// pruefe-tinte.js — Hand und Tasten am Pult: ein Zug, ein Strich, ein Befehl.
//
// Zwei Fenster, das echte Paar aus Vortrag und Sprecheransicht. Geprüft wird,
// was eine Hand dort anrichtet, ohne es zu wollen: der Ballen neben dem Stift,
// der Klick auf ein Werkzeug, der dem Pfeil danach den Fokus stiehlt, Cmd+R,
// das die Stunde auf null stellt. Und dass `z` nach einem Neuladen in beiden
// Fenstern dieselbe Zeichnung zurückholt.
//
//   node .github/scripts/pruefe-tinte.js [--browser /pfad] [--nur korb]
//
// Kürzel, Finger und Stift sind nachgebaute Ereignisse: Ein echtes Cmd+R lüde
// das Fenster neu, und zwei Zeiger zugleich hat das Protokoll nicht. Der Klick
// auf das Werkzeug ist echt, denn nur ein echter setzt den Fokus.
const { starte, schlaf, chromePfad } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };
const NUR = arg("--nur", "");

const DECK = `#import "@preview/typstage:0.7.0": *
#show: presentation.with()

== Eins
#anim[a] #anim[b] #anim[c]
#embed(html: "<body><p>Rahmen</p>", width: 200pt, height: 80pt)

== Zwei
#for n in ("a", "b") {
  embed(bridge: n, width: 200pt, height: 60pt, html: "<body><script>window.S=[];addEventListener('message',e=>{if(e.data.spiegel)S.push(e.data.stand.v)});function sag(b,v){parent.postMessage({typstage:1,spiegel:b,stand:{v:v}},'*')}parent.postMessage({typstage:1,ready:1,spiegel:1},'*')</script>")
}
`;

const HELFER = `
window.ort = function () { var s = typstage.pruef.stand(); return (s.folie + 1) + "." + s.aufFolie; };
// Ein Kürzel; zurück kommt, ob es jemand genommen hat.
window.druck = function (k, mehr, wo) {
  var o = { key: k, bubbles: true, cancelable: true };
  for (var x in mehr) o[x] = mehr[x];
  var d = wo || document, e = new d.defaultView.KeyboardEvent("keydown", o);
  d.body.dispatchEvent(e);
  return e.defaultPrevented;
};
window.zeig = function (typ, nr, art, x, y) {
  var b = document.getElementById("ts-stage"), r = b.getBoundingClientRect();
  b.dispatchEvent(new PointerEvent("pointer" + typ, { pointerId: nr, pointerType: art,
    button: typ === "move" ? -1 : 0, buttons: typ === "up" ? 0 : 1, bubbles: true, cancelable: true,
    clientX: r.left + x * r.width, clientY: r.top + y * r.height }));
};
window.striche = function () {
  return typstage.sprecher.striche(0).map(function (s) {
    return s.punkte.map(function (p) { return p.x.toFixed(1) + "/" + p.y.toFixed(1); }).join(" "); });
};
window.modus = function () { return document.documentElement.dataset.tsModus; };
`;

(async () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-tinte-"));
  const klagen = [];
  let b;
  try {
    const pkg = path.join(tmp, "pkg", "preview", "typstage");
    fs.mkdirSync(pkg, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(pkg, "0.7.0"));
    fs.writeFileSync(path.join(tmp, "deck.typ"), DECK);
    execFileSync("typst", ["compile", "--format", "html", "--features", "html",
      "--package-path", path.join(tmp, "pkg"), "--root", tmp,
      path.join(tmp, "deck.typ"), path.join(tmp, "deck.html")], { stdio: ["ignore", "ignore", "pipe"] });

    b = await starte(arg("--browser", chromePfad()));
    let fall = "";
    const klage = (t) => klagen.push(fall + ": " + t);
    async function gleich(w, was, js, soll, frist) {
      let ist;
      for (let t = 0; t <= (frist == null ? 3000 : frist); t += 100) {
        ist = await w.ev(js);
        if (ist === soll) return;
        await schlaf(100);
      }
      klage(was + " ist " + JSON.stringify(ist) + ", erwartet " + JSON.stringify(soll));
    }
    const da = `!!(window.typstage && document.readyState === "complete" && typstage.kanal.verbunden())`;
    async function bereit(w) {
      for (let i = 0; i < 150 && !await w.ev(da).catch(() => false); i++) await schlaf(100);
      await w.ev(HELFER);
    }
    await b.navigiere("file://" + path.join(tmp, "deck.html"));
    for (let i = 0; i < 80 && !await b.ev("!!(window.typstage && document.body)"); i++) await schlaf(100);
    await b.taste("n");
    const p = await b.zweites();
    await bereit(b); await bereit(p);
    await schlaf(1500);

    async function probe(name, tun) {
      if (NUR && !name.includes(NUR)) return;
      fall = name;
      await p.ev(`typstage.sprecher.malen({ b: "loesch", s: 0 }); typstage.goto(1, true)`);
      await gleich(b, "der Saal zu Beginn", "ort()", "1.2");
      try { await tun(); } catch (e) { klage(e.stack.split("\n").slice(0, 2).join(" ")); }
    }

    await probe("kürzel: Bühne", async () => {
      for (const [k, m] of [["ArrowLeft", "metaKey"], ["ArrowRight", "altKey"], ["o", "metaKey"], [" ", "ctrlKey"]]) {
        if (await b.ev(`druck(${JSON.stringify(k)}, { ${m}: true })`)) klage(`${m}+${k} wird dem Browser genommen`);
      }
      await b.ev(`window.VOLL = 0; document.documentElement.requestFullscreen = function () { VOLL++; return Promise.resolve(); }; druck("f", { metaKey: true })`);
      if (await b.ev("VOLL")) klage("Cmd+F schaltet auf Vollbild");
      if (await b.ev(`!!document.getElementById("ts-overview").dataset.on`)) {
        klage("Cmd+O öffnet die Übersicht");
        await b.ev(`druck("o")`);
      }
      await gleich(b, "der Schritt danach", "ort()", "1.2", 0);
      // Im eingebetteten Rahmen gehört Cmd+C dem Kopieren.
      const imRahmen = `druck("c", { metaKey: true }, typstage.slides[0].querySelector("iframe").contentDocument)`;
      if (await b.ev(imRahmen)) klage("Cmd+C im eingebetteten Rahmen wird weggenommen");
      // AltGr meldet Ctrl und Alt zugleich und ist doch keines.
      await b.ev(`delete document.getElementById("ts-hint").dataset.on;
        druck("?", { ctrlKey: true, altKey: true, modifierAltGraph: true })`);
      await gleich(b, "Hilfe mit AltGr", `document.getElementById("ts-hint").dataset.on`, "1", 0);
    });

    await probe("kürzel: Pult", async () => {
      await p.ev(`druck("ArrowRight")`); await schlaf(1200);
      const zeit = await p.ev("typstage.sprecher.zeit()"), farbe = await p.ev("typstage.sprecher.farbe()");
      if (!zeit) klage("die Stunde läuft nicht, die Probe misst nichts");
      await p.ev(`["r", "b", "c", "e", "m"].forEach(function (k) { druck(k, { metaKey: true }); druck(k, { ctrlKey: true }); })`);
      // Zweimal gedrückt höbe sich auf; darum auch einmal.
      await p.ev(`["r", "b", "c", "e", "m"].forEach(function (k) { druck(k, { metaKey: true }); })`);
      const nach = JSON.parse(await p.ev(`JSON.stringify([typstage.sprecher.zeit() >= ${zeit},
        !typstage.sprecher.schwarz(), typstage.sprecher.farbe() === ${JSON.stringify(farbe)},
        !typstage.sprecher.frost(), modus() === "stift"])`));
      ["Cmd+R stellt die Stunde auf null", "Cmd+B macht den Saal schwarz", "Cmd+C wechselt die Farbe",
        "Cmd+E friert ein", "Cmd+M wechselt das Werkzeug"].forEach((t, i) => { if (!nach[i]) klage(t); });
      await p.ev(`if (typstage.sprecher.schwarz()) druck("b"); if (typstage.sprecher.frost()) druck("e");
        if (modus() !== "stift") druck("m")`);
    });

    await probe("kürzel: Cmd+Z nimmt zurück", async () => {
      for (const m of ["metaKey", "ctrlKey"]) {
        await p.ev(`[1, 2].forEach(function (n) { [.2, .8].forEach(function (x) {
          typstage.sprecher.malen({ n: 8e6 + n, s: 0, f: "#f00", x: x, y: n / 4 }); }); })`);
        await gleich(b, "Striche im Saal", "striche().length", 2);
        if (!await p.ev(`druck("z", { ${m}: true })`)) klage(`${m}+z bleibt beim Browser`);
        await gleich(b, `Striche im Saal nach ${m}+z`, "striche().length", 1);
        // Mit Umschalt heißt es wiederholen, und das gibt es hier nicht.
        await p.ev(`druck("z", { ${m}: true, shiftKey: true })`);
        await schlaf(300);
        await gleich(b, `Striche im Saal nach Umschalt+${m}+z`, "striche().length", 1, 0);
        await p.ev(`typstage.sprecher.malen({ b: "loesch", s: 0 })`);
      }
    });

    // Was ein Rahmen über sich meldet, geht in dasselbe Applet im Saal. Über
    // ein anderes hat er nichts zu melden.
    await probe("spiegel: nur der eigene Rahmen", async () => {
      await p.ev(`typstage.goto(typstage.steps.length - 1, true)`);
      const R = (n) => `typstage.slides[1].querySelector('[data-bridge="${n}"] iframe')`;
      for (const w of [b, p]) for (const n of ["a", "b"]) {
        await gleich(w, "der Rahmen " + n, `${R(n)}.dataset.live`, "1");
      }
      await p.ev(`${R("a")}.contentWindow.sag("b", "fremd"); ${R("a")}.contentWindow.sag("a", "eigen")`);
      await gleich(b, "der eigene Rahmen im Saal", `${R("a")}.contentWindow.S.join()`, "eigen");
      await gleich(b, "der andere Rahmen im Saal", `${R("b")}.contentWindow.S.join()`, "", 0);
    });

    for (const [wer, w] of [["Bühne", b], ["Pult", p]]) {
      await probe("korb: " + wer + " neu geladen", async () => {
        await p.ev(`[1, 2].forEach(function (n) { [.2, .8].forEach(function (x) {
          typstage.sprecher.malen({ n: 9e6 + n, s: 0, f: "#f00", x: x, y: n / 4 }); }); })`);
        await gleich(b, "Striche im Saal", "striche().length", 2);
        await p.ev(`druck("x")`);
        await gleich(b, "Striche nach x", "striche().length", 0);
        await w.ev("typstage = null; location.reload()").catch(() => {});
        await schlaf(500);
        await bereit(w); await schlaf(2500);
        await p.ev(`druck("z")`);
        await gleich(p, "Striche am Pult nach z", "striche().length", 2);
        await gleich(b, "Striche im Saal nach z", "striche().length", 2);
      });
    }

    // Im Zickzack: Beim Loslassen wird der Strich verdichtet, und von einer
    // geraden Linie blieben nur die Enden.
    await probe("zeiger: zwei Finger", async () => {
      await p.ev(`zeig("down", 11, "touch", .1, .1); zeig("move", 11, "touch", .2, .3);
        zeig("down", 12, "touch", .9, .9); zeig("move", 12, "touch", .8, .9);
        zeig("move", 11, "touch", .3, .1); zeig("up", 12, "touch", .8, .9);
        zeig("move", 11, "touch", .4, .3); zeig("up", 11, "touch", .4, .3);`);
      await gleich(p, "der Strich", "striche().join(' | ')", "0.1/0.1 0.2/0.3 0.3/0.1 0.4/0.3", 0);
      await gleich(b, "der Strich im Saal", "striche().join(' | ')", "0.1/0.1 0.2/0.3 0.3/0.1 0.4/0.3");
    });
    await probe("zeiger: Ballen, dann Stift", async () => {
      await p.ev(`zeig("down", 21, "touch", .9, .9); zeig("move", 21, "touch", .8, .9);
        zeig("down", 22, "pen", .1, .1); zeig("move", 22, "pen", .2, .3);
        zeig("move", 21, "touch", .7, .9); zeig("up", 21, "touch", .7, .9);
        zeig("move", 22, "pen", .3, .1); zeig("up", 22, "pen", .3, .1);`);
      await gleich(p, "der Strich", "striche().join(' | ')", "0.1/0.1 0.2/0.3 0.3/0.1", 0);
      await gleich(b, "der Strich im Saal", "striche().join(' | ')", "0.1/0.1 0.2/0.3 0.3/0.1");
    });
    await probe("zeiger: Tupfer", async () => {
      // Mit dem Stift ein i-Punkt, mit Maus und Finger ein Versehen.
      for (const [art, soll] of [["mouse", 0], ["touch", 0], ["pen", 1]]) {
        await p.ev(`zeig("down", 31, "${art}", .5, .5); zeig("up", 31, "${art}", .5, .5)`);
        await gleich(p, "Tupfer mit " + art, "striche().length", soll, 0);
      }
      await gleich(b, "der Tupfer im Saal", "striche().join(' | ')", "0.5/0.5");
      // Zwei gleiche Punkte: aus einem allein malt der Browser nichts.
      await gleich(b, "und er ist zu sehen", `[...document.querySelectorAll("#ts-ink polyline")].pop()
        .getAttribute("points").trim().split(' ').length`, 2);
    });
    await probe("zeiger: geblättert mit gedrückter Taste", async () => {
      await p.ev(`typstage.goto(0, true); zeig("down", 1, "mouse", .1, .1); zeig("move", 1, "mouse", .2, .3);
        typstage.goto(typstage.steps.length - 1, true);
        zeig("move", 1, "mouse", .3, .1); zeig("move", 1, "mouse", .4, .3); zeig("up", 1, "mouse", .4, .3)`);
      const je = "typstage.sprecher.striche(0).length + '/' + typstage.sprecher.striche(1).length";
      await gleich(p, "je ein Strich auf jeder Folie", je, "1/1", 0);
      await gleich(b, "je ein Strich im Saal", je, "1/1");
      await p.ev(`typstage.sprecher.malen({ b: "loesch", s: 1 }); typstage.goto(1, true)`);
    });

    // Was gezeichnet ist, steht auch im Standbild: Vorschau und Übersicht.
    await probe("bilder: Vorschau und Übersicht", async () => {
      await p.ev(`zeig("down", 1, "mouse", .1, .1); zeig("move", 1, "mouse", .2, .3); zeig("up", 1, "mouse", .2, .3)`);
      const vor = `document.querySelectorAll(".ts-sp-vorbild .ts-tinte polyline").length`;
      const ueber = `document.querySelectorAll("#ts-overview .ts-mini")[0].querySelectorAll(".ts-tinte polyline").length`;
      await gleich(p, "Striche in der Vorschau", vor, 1);
      await gleich(b, "Striche im Saal", "striche().length", 1);
      await b.ev(`druck("o")`);
      await gleich(b, "Striche in der Übersicht", ueber, 1, 500);
      await b.ev(`druck("o")`);
      await p.ev(`druck("x")`);
      await gleich(p, "Vorschau nach x", vor, 0);
      await gleich(b, "Striche im Saal nach x", "striche().length", 0);
      await b.ev(`druck("o")`);
      await gleich(b, "Übersicht nach x", ueber, 0, 500);
      await b.ev(`druck("o")`);
    });

    await probe("werkzeug: Klick, dann Pfeil", async () => {
      const klick = async (such) => {
        const [x, y] = JSON.parse(await p.ev(`(function () { var r = document.querySelector('${such}').getBoundingClientRect();
          return JSON.stringify([r.left + r.width / 2, r.top + r.height / 2]); })()`));
        for (const type of ["mousePressed", "mouseReleased"])
          await p.ruf("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
        await schlaf(450);  // Ein Doppeltipp zählt einmal, siehe pruefe-pult-ruhe.js
      };
      // Der Stift ist ein Schalter: ein Klick legt ihn weg, der nächste nimmt ihn.
      await klick('[data-wz="stift"]');
      await gleich(p, "das Werkzeug nach dem Klick", "modus()", "zeiger", 0);
      await klick('[data-wz="stift"]');
      await p.taste("ArrowRight");
      await gleich(b, "der Saal nach dem Pfeil", "ort()", "1.3", 1000);
      await gleich(p, "das Werkzeug nach dem Pfeil", "modus()", "stift", 0);
      // Mit der Tabtaste erreicht, schaltet ihn die Leertaste, und nur ihn.
      await p.ev(`document.querySelector('[data-wz="stift"]').focus()`);
      await p.taste(" ");
      await gleich(p, "das Werkzeug mit Fokus und Leertaste", "modus()", "zeiger", 1000);
      await p.ev(`document.activeElement.blur(); druck("m")`);
      // Ein offenes Eingabefeld verliert den Fokus wie bei jedem Klick daneben.
      await p.ev(`druck("d")`);
      if (!await p.ev(`document.activeElement.tagName === "INPUT"`)) klage("das Feld für die Zieldauer öffnet nicht");
      await klick('[data-wz="stift"]');
      if (await p.ev(`document.activeElement.tagName === "INPUT"`)) klage("das Eingabefeld behält nach dem Klick den Fokus");
    });

    await probe("radierer: quer durch einen schnellen Strich", async () => {
      await p.ev(`[.1, .9].forEach(function (x) { typstage.sprecher.malen({ n: 9e6 + 5, s: 0, f: "#f00", x: x, y: .5 }); });
        document.querySelector('[data-wz="radier"]').click();
        zeig("down", 1, "mouse", .5, .6); zeig("move", 1, "mouse", .6, .6); zeig("up", 1, "mouse", .6, .6);`);
      await gleich(p, "Striche nach einem Zug daneben", "striche().length", 1, 0);
      await p.ev(`zeig("down", 1, "mouse", .4, .3); zeig("move", 1, "mouse", .4, .7); zeig("up", 1, "mouse", .4, .7);`);
      await gleich(p, "Striche nach dem Zug quer", "striche().length", 0, 0);
      await gleich(b, "Striche im Saal", "striche().length", 0);
      await p.ev(`document.querySelector('[data-wz="stift"]').click()`);
    });

    await probe("leuchtpunkt: m im selben Bild", async () => {
      const punkt = `(document.getElementById("ts-punkt") || { dataset: {} }).dataset.an || "aus"`;
      await p.ev(`druck("m"); zeig("move", 1, "mouse", .4, .4)`);
      await gleich(b, "der Punkt beim Zeigen", punkt, "1");
      await p.ev(`zeig("move", 1, "mouse", .5, .5); druck("m")`);
      await schlaf(400);
      await gleich(b, "der Punkt nach m", punkt, "aus", 0);
    });
  } catch (e) {
    klagen.push("abgebrochen: " + (e.stderr ? String(e.stderr) : e.stack));
  } finally {
    if (b) await b.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  if (klagen.length) {
    console.log("Tinte: " + klagen.length + " Beanstandung(en)");
    for (const k of klagen) console.log("  - " + k);
    process.exit(1);
  }
  console.log("Tinte: ein Zug ist ein Strich, ein Kürzel gehört dem Browser, z holt beide Seiten zurück");
})();
