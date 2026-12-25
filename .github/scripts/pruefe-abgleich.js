// pruefe-abgleich.js — Bühne und Pult müssen dasselbe meinen, auch danach.
//
// "Danach" heißt: nach einem Neuladen, nach dem Einfrieren, nach dem Schwarz.
// Im geraden Lauf stimmten die Fenster immer; auseinander liefen sie, wenn
// eines von beiden etwas nicht wusste, was das andere wusste -- und dann stand
// im Saal eine andere Folie als am Pult, fehlten genannte cue-Punkte, oder ein
// Video sprach aus dem Dunkeln.
//
//   node .github/scripts/pruefe-abgleich.js [--browser /pfad] [--nur frost]
//
// Gefahren wird durch die Weiche der App und nicht über `window.opener`, damit
// auch zwei Pulte an einer Bühne laufen: siehe `decklauf/weiche.js`.
const { weiche, urteil, schlaf, WURZEL } = require("./decklauf/weiche.js");
const fs = require("fs"), path = require("path");

const arg = (n, v) => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : v; };
const NUR = arg("--nur", "");

const DECK = `#import "@preview/typstage:0.7.0": *
#show: presentation.with(title: [Abgleich],
  room: (sounds: (a: "airhorn.mp3"), clock: (sound: "airhorn.mp3")))

== Schritte
#anim[a] #anim[b] #anim[c] #anim[d]

== Punkte
#cue("g", [- eins], [- zwei], [- drei])

== Mehr
#cue("h", [- vier], [- fünf], [- sechs])

== Feld
#textbox("feld", width: 60%, height: 100pt)

== Kurz
#video("demo.mp4", height: 120pt, end: 0.5, loop: false)
#anim[a] #anim[b] #anim[c]

== Lang
#video("demo.mp4", height: 120pt, loop: true)
#anim[a] #anim[b] #anim[c]

== Spaeter
#anim[a] #anim[b]
#video("demo.mp4", height: 120pt, at: "4-", loop: true)

== Ton
#audio("airhorn.mp3", autoplay: true, loop: true)
#anim[a]

== Rahmen
#embed(html: "<body><p>Rahmen</p></body>", width: 300pt, height: 120pt)

== Leinwand
#anim[oben]
#v(330pt)
#anim[#rect(width: 100pt, height: 30pt, fill: red)]

== Ende
Ende
`;

const HELFER = `
function punkte(w, folie) {
  return [].filter.call(frames[w].typstage.slides[folie - 1].querySelectorAll(".ts-el[data-ad]"),
    function (e) { return +frames[w].getComputedStyle(e).opacity > 0.9; })
    .map(function (e) { return e.dataset.adNr; }).join("");
}
function video(folie) { return frames.S.typstage.slides[folie - 1].querySelector("video,audio"); }
function uhrOrt(w) {
  var u = frames[w].document.getElementById("ts-clock");
  return u.dataset.art + " " + Math.round(parseFloat(u.style.left)) + "/" + Math.round(parseFloat(u.style.top));
}
`;

(async () => {
  const klagen = [];
  let w;
  try {
    w = await weiche({
      name: "abgleich", deck: DECK, helfer: HELFER, nur: NUR, browser: arg("--browser"),
      dateien: {
        "/demo.mp4": ["video/mp4", fs.readFileSync(path.join(WURZEL, "examples/demo.mp4"))],
        "/airhorn.mp3": ["audio/mpeg", fs.readFileSync(path.join(WURZEL, "examples/medien/airhorn.mp3"))]
      }
    });
    const { ev, gleich, bleibt, neu, faelle } = w, t = w.tasten;
    const W = "ArrowRight", Z = "ArrowLeft";
    const gepaart = (wo) => gleich("Saal und Pult", `ort("S") + " " + ort("A")`, wo + " " + wo);

    for (const n of [1, 2]) {
      await faelle("frost: vor und zurück", n, async () => {
        await t("A", [W, W, "e", W, W, Z, Z]);
        await bleibt("der eingefrorene Saal", `ort("S")`, "2.2");
        await t("A", ["e"]);
        await schlaf(600);
        await gepaart("2.2");
      });
      await faelle("frost: Pult neu geladen", n, async () => {
        await t("A", [W, W, "e", W, W, W]);
        await neu("A");
        await gleich("das Pult nach dem Neuladen", `ort("A")`, "2.5");
        await t("A", ["e"]);
        await schlaf(600);
        await gepaart("2.5");
      });
      await faelle("frost: der Saal blättert selbst", n, async () => {
        await t("A", [W, W, "e", W, W, W]);
        await t("S", [W]);
        await gleich("das Pult", `ort("A")`, "2.3");
        await t("A", ["e"]);
        await schlaf(600);
        await gepaart("2.3");
      });
      await faelle("frost: zwei cue-Folien", n, async () => {
        await ev(`geh("A", 3, 1)`); await schlaf(500);
        await t("A", ["e", "3", "1", "2", W, "2"]);
        await bleibt("Punkte im eingefrorenen Saal", `punkte("S", 3)`, "");
        await t("A", ["e"]);
        await gleich("Punkte der zweiten Folie", `punkte("S", 4)`, "2");
        await ev(`geh("A", 3, 4)`);
        await gleich("Punkte der ersten Folie", `punkte("S", 3)`, "123");
        // Und rückwärts in der genannten Reihenfolge.
        await t("A", [Z, Z]);
        await gleich("nach zweimal zurück", `punkte("S", 3)`, "3");
      });
      await faelle("frost: andere Punkte auf demselben Schritt", n, async () => {
        await ev(`geh("A", 3, 1)`); await schlaf(400);
        await t("A", ["1", "e", Z, "3"]);
        await bleibt("Punkte im eingefrorenen Saal", `punkte("S", 3)`, "1");
        await t("A", ["e"]);
        await gleich("Punkte nach dem Auftauen", `punkte("S", 3)`, "3");
      });
      await faelle("cue: Bühne neu geladen", n, async () => {
        await ev(`geh("A", 3, 1)`); await schlaf(400);
        await t("A", ["3", "1"]);
        await gleich("Punkte im Saal", `punkte("S", 3)`, "13");
        await neu("S");
        await gleich("Punkte im Saal danach", `punkte("S", 3)`, "13");
        await t("A", ["2"]);
        await gleich("alle drei", `punkte("S", 3)`, "123");
      });
      await faelle("cue: Pult neu geladen", n, async () => {
        await ev(`geh("A", 3, 1)`); await schlaf(400);
        await t("A", ["3", "1"]);
        await neu("A");
        await gleich("Punkte am Pult", `punkte("A", 3)`, "13");
        await t("A", ["2"]);
        await gleich("Punkte im Saal", `punkte("S", 3)`, "123");
        await gepaart("3.4");
      });
      await faelle("cue: Bühne eingefroren neu geladen", n, async () => {
        await ev(`geh("A", 3, 1)`); await schlaf(400);
        await t("A", ["2", "e", "3"]);
        await neu("S");
        await gleich("das eingefrorene Bild", `punkte("S", 3)`, "2");
        await t("A", ["e"]);
        await gleich("nach dem Auftauen", `punkte("S", 3)`, "23");
      });
      await faelle("uhr: angeheftet, Bühne neu geladen", n, async () => {
        await t("A", ["3"]);
        await gleich("Uhr im Saal", `uhrOrt("S")`, "fest 72/78");
        // So lange hält das Pult nach einem eigenen Befehl an seinem Stand fest.
        await schlaf(1800);
        await neu("S");
        await gleich("Uhr im Saal danach", `uhrOrt("S")`, "fest 72/78");
        await gleich("Uhr am Pult danach", `uhrOrt("A")`, "fest 72/78");
      });
      await faelle("uhr: verschoben, Pult neu geladen", n, async () => {
        // Ein Pult in seiner wirklichen Größe. Im Rahmen von 760x430 blieb der
        // Folie so wenig Platz, dass sie das ganze Fenster nahm, und nur darum
        // war die Uhr dort groß genug für einen Zug aus der Mitte.
        await ev(`frames.A.frameElement.style.cssText += ";width:1180px;height:820px"`);
        await schlaf(300);
        await t("A", ["3"]);
        await schlaf(300);
        // Ein Zug aus der Mitte, über das Ereignis und nicht über die Maus: in
        // welchem Rahmen sie liegt, ist hier nicht die Frage.
        await ev(`(function () {
          var u = frames.A.document.getElementById("ts-clock"), r = u.getBoundingClientRect(),
              s = frames.A.document.getElementById("ts-stage").getBoundingClientRect();
          function p(art, x, y) { u.dispatchEvent(new (frames.A.PointerEvent)(art,
            { pointerId: 1, clientX: x, clientY: y, button: 0, bubbles: true, cancelable: true })); }
          var x = r.left + r.width / 2, y = r.top + r.height / 2;
          p("pointerdown", x, y); p("pointermove", x - s.width * 0.5, y - s.height * 0.6);
          p("pointerup", x - s.width * 0.5, y - s.height * 0.6);
        })()`);
        await gleich("Uhr im Saal", `uhrOrt("S")`, "fest 22/18");
        await schlaf(1800);
        if (n > 1) {
          await gleich("Uhr am zweiten Pult", `uhrOrt("B")`, "fest 22/18");
          await t("B", ["b", "b"]);
          await bleibt("Uhr, nachdem das zweite etwas sendet", `uhrOrt("S")`, "fest 22/18");
        }
        await neu("A");
        await gleich("Uhr am neuen Pult", `uhrOrt("A")`, "fest 22/18");
        await t("A", ["b", "b"]);
        await bleibt("Uhr im Saal", `uhrOrt("S")`, "fest 22/18");
      });
    }

    await faelle("uhr: angeheftet ohne Pult", 1, async () => {
      // Kein Pult, keine Weiche: die Bühne führt sie selbst.
      await ev(`document.querySelector("iframe[name=A]").remove(); PULTE = [];
        frames.S.typstage = null; frames.S.location.reload()`);
      await gleich("Bühne", `!!frames.S.typstage`, true, 15000);
      await ev(`frames.S.opener = null`);
      await t("S", ["3"]);
      await gleich("Uhr", `uhrOrt("S")`, "fest 72/78");
      await ev(`frames.S.typstage = null; frames.S.location.reload()`);
      await gleich("Bühne", `!!frames.S.typstage`, true, 15000);
      await gleich("Uhr nach dem Neuladen", `uhrOrt("S")`, "fest 72/78");
    });
    await faelle("uhr: klingelt nach dem Verlängern wieder", 1, async () => {
      await ev(`frames.S.eval("window.kl = 0; document.getElementById('ts-clock-sound')"
        + ".addEventListener('play', function () { kl++; }); typstage.pruef.uhr(1000)")`);
      await t("A", ["1"]); await schlaf(400);
      for (const ms of [59000, 61000]) { await ev(`frames.S.typstage.pruef.uhr(1000 + ${ms})`); await schlaf(200); }
      await gleich("Klingeln nach einer Minute", `frames.S.kl`, 1);
      // Ausklingen lassen: ein Ton, der noch läuft, meldet kein zweites `play`.
      await gleich("der Ton ist aus", `frames.S.document.getElementById("ts-clock-sound").paused`, true);
      await ev(`taste("A", "ArrowRight", { shiftKey: true })`); await schlaf(400);
      for (const ms of [119000, 122000]) { await ev(`frames.S.typstage.pruef.uhr(1000 + ${ms})`); await schlaf(200); }
      await gleich("Klingeln nach der zweiten", `frames.S.kl`, 2);
      await ev(`frames.S.typstage.pruef.uhr(200000)`);
      await bleibt("danach", `frames.S.kl`, 2, 400);
    });
    await faelle("uhr: cue-Ziffer beendet die Vollbilduhr", 1, async () => {
      await ev(`geh("A", 3, 1)`); await schlaf(300);
      await ev(`frames.A.typstage.pruef && taste("A", "r")`);
      await t("A", ["t"]);
      await ev(`(function () { var f = frames.A.document.activeElement;
        f.dispatchEvent(new (frames.A.KeyboardEvent)("keydown", { key: "Enter", bubbles: true, cancelable: true })); })()`);
      await gleich("Vollbilduhr", `!!frames.S.typstage.pruef.clock()`, true);
      await t("A", ["2"]);
      await gleich("Punkt im Saal", `punkte("S", 3)`, "2");
      await gleich("Vollbilduhr danach", `!!frames.S.typstage.pruef.clock()`, false);
      await gleich("die Stunde läuft", `frames.A.typstage.sprecher.zeit() > 0`, true);
    });
    await faelle("textfeld: eingefroren neu geladen", 1, async () => {
      const text = `frames.S.typstage.slides[4].querySelector(".ts-tb-ansicht").textContent`;
      const schreib = (s) => ev(`(function () {
        var el = frames.A.typstage.slides[4].querySelector(".ts-textbox");
        el.click(); var f = el.querySelector("textarea"); f.value = ${JSON.stringify(s)};
        f.dispatchEvent(new (frames.A.Event)("input", { bubbles: true }));
        f.dispatchEvent(new (frames.A.KeyboardEvent)("keydown", { key: "Escape", bubbles: true, cancelable: true }));
      })()`);
      await ev(`geh("A", 5, 1)`); await schlaf(400);
      await schreib("neu");
      await gleich("Text im Saal", text, "neu");
      await t("A", ["e"]);
      await schreib("neu GEHEIM");
      await bleibt("Text im Frost", text, "neu");
      await neu("S");
      await gleich("Text im Frost nach dem Neuladen", text, "neu");
      await t("A", ["e"]);
      await gleich("Text nach dem Auftauen", text, "neu GEHEIM");
      await neu("S");
      await gleich("und nach noch einem Neuladen", text, "neu GEHEIM");
    });

    // ── Medien ───────────────────────────────────────────────────────────────
    const steht = (f) => `video(${f}).paused`;
    await faelle("medien: beendet und angehalten bleibt so", 1, async () => {
      await ev(`geh("A", 6, 1)`);
      await gleich("das kurze Video ist zu Ende", `video(6).currentTime > 0.4 && video(6).paused`, true, 6000);
      await t("A", [W]);
      await bleibt("steht nach dem nächsten Schritt", steht(6), true);
      await ev(`geh("A", 7, 1)`);
      await gleich("steht", steht(7), false);
      await t("A", ["k"]);
      await gleich("mit k angehalten, steht", steht(7), true);
      await t("A", [W]);
      await bleibt("steht nach dem nächsten Schritt", steht(7), true);
      // Wer wiederkommt, will es wieder sehen.
      await ev(`geh("A", 11, 1)`); await schlaf(300);
      await ev(`geh("A", 7, 1)`);
      await gleich("nach dem Wiederkommen steht", steht(7), false);
    });
    await faelle("medien: verdeckt läuft nichts", 1, async () => {
      await ev(`geh("A", 8, 1)`);
      await bleibt("steht verdeckt", steht(8), true);
      await t("A", [W, W, W]);
      await gleich("steht aufgedeckt", steht(8), false);
      await t("A", [Z]);
      await gleich("steht wieder verdeckt", steht(8), true);
      await t("A", [W]);
      await gleich("steht wieder aufgedeckt", steht(8), false);
    });
    for (const n of [1, 2]) await faelle("medien: schwarz, weiter, hell", n, async () => {
      await ev(`geh("A", 6, 4)`); await schlaf(300);
      await t("A", ["b"]); await schlaf(200);
      await t("A", [W]);
      await bleibt("im Dunkeln steht", steht(7), true);
      await t("A", ["b"]);
      await gleich("im Hellen steht", steht(7), false);
      await t("A", ["b", W, W, W, W]);
      await bleibt("im Dunkeln weitergeblättert", `ort("S")`, "8.1", 300);
      await t("A", ["b"]);
      await bleibt("das Video der verlassenen Folie steht", steht(7), true);
    });
    await faelle("medien: Ton im Dunkeln", 1, async () => {
      await ev(`geh("A", 8, 1)`); await schlaf(300);
      await t("A", ["b"]);
      await ev(`geh("A", 9, 1)`);
      await bleibt("im Dunkeln steht", steht(9), true);
      await t("A", ["b"]);
      await gleich("im Hellen steht", steht(9), false);
    });
    for (const n of [1, 2]) await faelle("medien: im Dunkeln etwas anderes gedrückt", n, async () => {
      await ev(`geh("A", 7, 1)`);
      await gleich("steht", steht(7), false);
      await t("A", ["b"]);
      await gleich("im Dunkeln steht", steht(7), true);
      await t(n > 1 ? "B" : "A", ["3"]);
      await schlaf(300);
      await t("A", ["e", "e", "b"]);
      await gleich("danach steht", steht(7), false);
    });

    // ── Ein Fenster für sich ─────────────────────────────────────────────────
    await faelle("rahmen: Tasten nach einem Klick hinein", 1, async () => {
      const imRahmen = (w, k, mehr) => ev(`(function () {
        var f = frames.${w}.typstage.slides[9].querySelector("iframe").contentWindow;
        var o = { key: ${JSON.stringify(k)}, bubbles: true, cancelable: true };
        var m = ${JSON.stringify(mehr || {})}; for (var x in m) o[x] = m[x];
        var e = new f.KeyboardEvent("keydown", o);
        f.document.body.dispatchEvent(e); return e.defaultPrevented; })()`);
      await ev(`geh("A", 10, 1)`); await schlaf(500);
      await imRahmen("S", "a");
      await gleich("Klang", `frames.S.typstage.pruef.klang().mal`, 1);
      await imRahmen("S", "a", { repeat: true });
      await bleibt("Klang bei gehaltener Taste", `frames.S.typstage.pruef.klang().mal`, 1, 200);
      await imRahmen("S", "3");
      await gleich("Uhr von der Bühne aus", `(frames.S.typstage.pruef.clock() || {}).duration`, 180);
      await imRahmen("A", "5");
      await gleich("Uhr vom Pult aus", `(frames.S.typstage.pruef.clock() || {}).duration`, 300);
      if (await imRahmen("S", "q")) w.klage("eine Taste, die niemand braucht, "
        + "wird dem eingebetteten Dokument weggenommen");
    });
    await faelle("adresse: replaceState verweigert", 1, async () => {
      // Safari wirft nach rund hundert Aufrufen in zehn Sekunden.
      await ev(`frames.S.eval("window.echt = history.replaceState; history.replaceState = "
        + "function () { throw new DOMException('zu oft', 'SecurityError'); }")`);
      await t("S", [W, W]);
      await gepaart("2.2");
      await ev(`frames.S.eval("history.replaceState = echt")`);
      await gleich("die Adresse danach", `frames.S.location.hash`, "#slide-2-2");
    });
    await faelle("leinwand: Standbild wie die Bühne", 1, async () => {
      await ev(`geh("S", 11, 3)`); await schlaf(500);
      // Dasselbe Rechteck, einmal auf der Bühne und einmal im Standbild, in
      // Prozent des jeweiligen Kastens; dazu der Kopf.
      const mass = await ev(`JSON.stringify((function () {
        var d = frames.S.document, T = frames.S.typstage;
        var m = T.sprecher.bild(10, 3), h = d.createElement("div");
        h.style.cssText = "position:fixed;left:0;top:0;width:480px";
        h.appendChild(m);
        d.body.appendChild(h);
        function lage(wurzel, kasten) {
          var k = kasten.getBoundingClientRect(), aus = {};
          var el = [].filter.call(wurzel.querySelectorAll(".ts-el"),
            function (e) { return +e.dataset.at.split("-")[0] === 3; })[0];
          [["rechteck", el], ["kopf", wurzel.querySelector(".ts-kopf svg")],
           ["grund", wurzel.querySelector(".ts-bg svg") || wurzel.querySelector("svg")]]
            .forEach(function (p) {
              if (!p[1]) { aus[p[0]] = "fehlt"; return; }
              var r = p[1].getBoundingClientRect();
              aus[p[0]] = [(r.left - k.left) / k.width, (r.top - k.top) / k.height,
                r.width / k.width, r.height / k.height]
                .map(function (z) { return Math.round(z * 100); }).join("/");
            });
          return aus;
        }
        var aus = { buehne: lage(T.slides[10], d.getElementById("ts-stage")), bild: lage(m, m) };
        h.remove();
        return aus;
      })())`);
      const { buehne, bild } = JSON.parse(mass);
      if (buehne.kopf === "fehlt" || / /.test(buehne.rechteck)) w.klage("das Probedeck hat keine Leinwand");
      for (const k in buehne) if (buehne[k] !== bild[k]) w.klage(k
        + " liegt auf der Bühne bei " + buehne[k] + ", im Standbild bei " + bild[k]);
    });
  } catch (e) {
    klagen.push("abgebrochen: " + (e.stderr ? String(e.stderr) : e.stack));
  } finally {
    if (w) { klagen.unshift(...w.klagen); await w.ende(); }
  }
  urteil("Abgleich", klagen,
    "Bühne und Pulte meinen dasselbe, nach Neuladen, Frost und Schwarz");
})();
