// pruefe-pult-teiler.js — lässt sich die Folie am Pult kleiner ziehen?
//
// Die Sprecheransicht teilt sich zwischen der laufenden Folie und der Notiz.
// Wer viel notiert, will die Folie kleiner und die Notiz größer -- und zwar im
// Vortrag, nicht im Stilblatt. Dafür liegt genau ein Griff an der Naht: im
// Querformat senkrecht zwischen beiden, hochkant und am Handy waagerecht.
//
//   node .github/scripts/pruefe-pult-teiler.js [--browser /pfad]
//
// Eigens im Browser: ob die Bühne nach dem Ziehen noch in ihren Platz passt, sagt
// keine Datei. Genau daran ist die Ansicht schon einmal gescheitert (siehe
// `pult.js`, Punkt 1).
//
// Geprüft wird in jeder Form:
//   1. Es gibt EINEN Griff; er ist ein `separator` und mit der Tastatur zu
//      erreichen. Ein Griff, den nur die Maus findet, ist keiner.
//   2. Ziehen verschiebt die Naht um das, was gezogen wurde, und zwar in die
//      Richtung, in die gezogen wird: eine Kante folgt dem Finger. Was die Folie
//      verliert, gewinnt die Notiz. Die Leiste bewegt sich dabei nie.
//   3. Die Bühne passt danach noch in ihren Platz und behält ihr Seitenmaß.
//   4. Die Aufteilung übersteht ein Neuladen.
//   5. Pfeiltasten gehen dieselbe Richtung und blättern nicht; Doppelklick setzt
//      zurück; an den Anschlägen bleibt beides brauchbar: quer 45 bis 70 Prozent
//      für die Folie, hochkant 60 bis 100 Prozent ihrer vorgesehenen Größe.
//   6. Ein Deck ohne Notizen und das Handy im Querformat bekommen keinen Griff.
const { starte, schlaf } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");

const WURZEL = path.resolve(__dirname, "..", "..");
const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };
const CHROME = arg("--browser",
  require("./decklauf/cdp.js").chromePfad());

const MIT_NOTIZ = `#import "@preview/typstage:0.6.0": *
#show: presentation.with(theme: themes.lesson, title: [Teiler])

== Erste Folie
Ein Satz.
#speaker-note[
  Eine lange Notiz, damit die Kachel etwas zu zeigen hat. Sie geht über
  mehrere Zeilen, weil genau das der Anlass für den Griff ist: wer viel
  notiert, will die Folie kleiner sehen und die Notiz größer.
]
== Zweite Folie
Noch ein Satz.
#speaker-note[Auch hier steht etwas.]
`;

const OHNE_NOTIZ = `#import "@preview/typstage:0.6.0": *
#show: presentation.with(theme: themes.lesson, title: [Ohne])

== Erste Folie
Ein Satz.
== Zweite Folie
Noch einer.
`;

// Folie, Notiz, Leiste, Griff und ob die Bühne in ihren Platz passt.
const mass = `(function(){
  function r(s) { var e = document.querySelector(s), a = e && e.getBoundingClientRect();
    return a && a.width ? { x: a.left, y: a.top, b: a.width, h: a.height } : null; }
  var g = [].filter.call(document.querySelectorAll('.ts-sp-teiler,[role=separator]'), function (e) { return e.getBoundingClientRect().height > 0; });
  var p = r('.ts-sp-platz'), s = r('#ts-stage');
  return JSON.stringify({ folie: p, notiz: r('.ts-sp-notizkasten'), leiste: JSON.stringify(r('.ts-sp-leiste')), griff: r('.ts-sp-teiler'), griffe: g.length,
    rolle: g[0] && g[0].getAttribute('role'), lage: g[0] && g[0].getAttribute('aria-orientation'), tab: g[0] ? g[0].tabIndex : -1,
    raus: Math.round(Math.max(0, s.x + s.b - p.x - p.b, s.y + s.h - p.y - p.h, p.x - s.x, p.y - s.y)), mass: +(s.b / s.h).toFixed(3) });
})()`;

function bauen(quelle, name, paket) {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-teiler-"));
  fs.writeFileSync(path.join(tmp, name + ".typ"), quelle);
  execFileSync("typst", ["compile", "--format", "html", "--features", "html",
    "--package-path", paket, "--root", tmp,
    path.join(tmp, name + ".typ"), path.join(tmp, name + ".html")],
    { stdio: ["ignore", "ignore", "pipe"] });
  return path.join(tmp, name + ".html");
}

(async () => {
  const paket = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-teiler-pkg-"));
  for (const raum of ["schule", "preview"]) {
    fs.mkdirSync(path.join(paket, raum, "typstage"), { recursive: true });
    fs.symlinkSync(WURZEL, path.join(paket, raum, "typstage", "0.6.0"));
  }
  let mit, ohne;
  try {
    mit = bauen(MIT_NOTIZ, "mit", paket);
    ohne = bauen(OHNE_NOTIZ, "ohne", paket);
  } catch (e) {
    const wort = String((e.stderr || "")).split("\n")
      .find(z => z.startsWith("error:")) || "unbekannter Fehler";
    console.log("Pult-Teiler: das Probedeck übersetzt nicht -- " + wort);
    process.exit(1);
  }

  const b = await starte(CHROME);
  const klagen = [];
  const sieh = async () => JSON.parse(await b.ev(mass));
  const fenster = (w, h) => b.ruf("Emulation.setDeviceMetricsOverride", { width: w, height: h, deviceScaleFactor: 1, mobile: false });
  const laden = async () => { await b.navigiere("about:blank"); await b.navigiere("file://" + mit + "#speaker"); await schlaf(1800); };

  for (const [form, w, h] of [["quer", 1400, 900], ["hochkant", 820, 1180], ["Handy", 390, 844]]) {
    const klage = (s) => klagen.push(form + ": " + s), quer = form === "quer";
    // Woran die Naht hängt: quer die Breite der Folie, sonst ihre Höhe.
    const naht = (m) => quer ? m.folie.b : m.folie.h, rest = (m) => quer ? m.notiz.b : m.notiz.h;
    await fenster(w, h); await laden();
    await b.ev("localStorage.clear(); sessionStorage.clear()"); await laden();
    const vor = await sieh();
    if (vor.griffe !== 1) { klage(vor.griffe + " Griffe statt einem."); continue; }
    if (vor.rolle !== "separator" || vor.tab < 0) klage("der Griff ist " + vor.rolle + " mit tabindex " + vor.tab + ".");
    if (vor.lage !== (quer ? "vertical" : "horizontal")) klage("der Griff nennt sich " + vor.lage + ".");
    if (!quer && vor.griff.h < 44 || quer && vor.griff.b < 14) klage("der Griff ist nur " + vor.griff.b + "x" + vor.griff.h + ".");

    const ziehen = async (d) => {
      const g = (await sieh()).griff, x = g.x + g.b / 2, y = g.y + g.h / 2;
      const maus = (type, n) => b.ruf("Input.dispatchMouseEvent", { type, x: x + (quer ? n : 0), y: y + (quer ? 0 : n),
        button: "left", clickCount: 1, buttons: type === "mouseReleased" ? 0 : 1 });
      await maus("mousePressed", 0);
      for (let i = 1; i <= 5; i++) { await maus("mouseMoved", d * i / 5); await schlaf(40); }
      await maus("mouseReleased", d); await schlaf(400);
      return sieh();
    };
    const heil = (m, wo) => {
      if (m.raus > 2) klage(wo + " ragt die Bühne um " + m.raus + " Pixel aus ihrem Platz.");
      if (Math.abs(m.mass - vor.mass) > 0.02) klage(wo + " ist das Seitenmaß " + m.mass + " statt " + vor.mass + ".");
      if (m.leiste !== vor.leiste) klage(wo + " steht die Leiste bei " + m.leiste + " statt bei " + vor.leiste + ".");
    };

    const ZIEH = quer ? 100 : 60;
    const nach = await ziehen(-ZIEH), dF = naht(vor) - naht(nach), dN = rest(nach) - rest(vor);
    if (Math.abs(dF - ZIEH) > 6) klage("nach " + ZIEH + " Pixeln Ziehen ist die Folie um " + dF + " kleiner geworden.");
    if (Math.abs(dN - dF) > 6) klage("die Folie gab " + dF + " Pixel ab, die Notiz bekam " + dN + ".");
    heil(nach, "nach dem Ziehen");
    await laden();
    const danach = await sieh();
    if (Math.abs(naht(danach) - naht(nach)) > 2) klage("nach dem Neuladen steht die Folie wieder bei " + naht(danach) + " statt bei " + naht(nach) + ".");
    const zurueck = await ziehen(ZIEH / 2);
    if (Math.abs(naht(zurueck) - naht(danach) - ZIEH / 2) > 6) klage("zurückgezogen wächst die Folie nicht mit: " + naht(danach) + " -> " + naht(zurueck) + ".");

    const schritt = await b.ev("window.typstage.state()");
    const taste = async (k, n) => {
      await b.ev("document.querySelector('.ts-sp-teiler').focus()");
      for (let i = 0; i < n; i++) await b.taste(k);
      await schlaf(300);
      return sieh();
    };
    const mehr = await taste(quer ? "ArrowRight" : "ArrowDown", 2), weniger = await taste(quer ? "ArrowLeft" : "ArrowUp", 4);
    if (naht(mehr) <= naht(zurueck)) klage("die Pfeiltaste macht die Folie nicht größer (" + naht(zurueck) + " -> " + naht(mehr) + ").");
    if (naht(weniger) >= naht(mehr)) klage("die Pfeiltaste macht die Folie nicht kleiner (" + naht(mehr) + " -> " + naht(weniger) + ").");
    if (await b.ev("window.typstage.state()") !== schritt) klage("die Pfeiltasten am Griff blättern zusätzlich das Deck weiter.");

    const g = (await sieh()).griff;
    for (const n of [1, 2]) for (const type of ["mousePressed", "mouseReleased"]) {
      await b.ruf("Input.dispatchMouseEvent", { type, x: g.x + g.b / 2, y: g.y + g.h / 2, button: "left", clickCount: n, buttons: type === "mousePressed" ? 1 : 0 });
    }
    await schlaf(400);
    const neu = await sieh();
    if (naht(neu) !== naht(vor)) klage("der Doppelklick setzt nicht auf die Vorgabe zurück (" + naht(neu) + " statt " + naht(vor) + ").");

    const gross = await ziehen(2000), klein = await ziehen(-2000);
    heil(gross, "am einen Anschlag"); heil(klein, "am anderen Anschlag");
    const anteil = (m) => quer ? m.folie.b / (w - 24) : m.folie.h / vor.folie.h, soll = quer ? [.45, .7] : [.6, 1];
    [[klein, soll[0]], [gross, soll[1]]].forEach(([m, s]) => {
      if (Math.abs(anteil(m) - s) > .01) klage("am Anschlag nimmt die Folie " + anteil(m).toFixed(3) + " statt " + s + ".");
      if (rest(m) < 150) klage("am Anschlag bleiben der Notiz nur " + rest(m) + " Pixel.");
    });
  }

  await fenster(844, 390); await laden();
  if ((await sieh()).griff) klagen.push("am Handy im Querformat steht ein Griff; dort ist kein Platz zu verteilen.");
  await fenster(1400, 900);
  await b.navigiere("file://" + ohne + "#speaker"); await schlaf(1800);
  if ((await sieh()).griff) {
    klagen.push("ein Deck ohne Notizen zeigt trotzdem einen Griff. Dort gibt "
      + "es nichts zu teilen -- die Notiz ist ausgeblendet.");
  }

  await b.ende();
  fs.rmSync(paket, { recursive: true, force: true });

  if (klagen.length) {
    console.log("Pult-Teiler: " + klagen.length + " Beanstandung(en)");
    for (const k of klagen) console.log("  - " + k);
    process.exit(1);
  }
  console.log("Pult-Teiler: die Folie lässt sich kleiner ziehen, und es bleibt so");
})().catch(e => { console.error(e); process.exit(1); });
