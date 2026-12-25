// =============================================================================
// weiche.js — eine Bühne und bis zu zwei Pulte, verbunden wie in der App
// =============================================================================
// Ohne App hat eine Bühne genau einen Partner. In der App sind es oft zwei, Mac
// und iPad, und dann bekommt ein Pult Antworten zu sehen, die einem anderen
// galten. Wer das prüfen will, braucht die Weiche der App: ihr Quelltext
// (`hubShim`, `speakerRelayKinds`) wird aus `app/Sources/Remote.swift` gelesen,
// und das Verteilen darunter ist das von `hubIncoming` und `remoteIncoming`.
//
// Die Fenster sind Rahmen einer Seite: S die Bühne, A und B die Pulte.
// `sessionStorage` teilen sie sich darum, und die Laufzeit muss das aushalten:
// was die Bühne sich merkt, darf ein Pult nicht für seines halten.
//
// Auf der Seite, über `ev`:
//   ZEIT.A = 25          so viele ms braucht jede Nachricht von und zu diesem Pult
//   leitung("B", false)  Abriss: nichts kommt an, nichts geht hinaus
//   ABLAGE               nur mit `ablage: true`: die Dateien der App, nachgestellt
//                        ({klassen, dok, zweit, fremd, warte, start, fehler, ruf});
//                        überlebt jedes Neuladen der Bühne
//   VERLOREN.B = "stand" diese Art kommt bei diesem Fenster nie an
//   MIT                  alles, was durch die Weiche ging, wenn es ein Feld ist
// =============================================================================
// Manche Pruefung stellt die Uhr bis zu 45 Minuten vor. Vor Mitternacht waere das
// ein neuer Tag, und die Laufzeit fragt dann zu Recht nach der Klasse. Dann zaehlt
// eine Zeitzone, in der noch Mittag ist; Chrome erbt sie.
if (new Date().getHours() >= 22) {
  const w = new Date().getUTCHours() - 12;
  process.env.TZ = "Etc/GMT" + (w < 0 ? "" : "+") + w;
}
const { starte, schlaf, chromePfad } = require("./cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path"), http = require("http");

const WURZEL = path.resolve(__dirname, "..", "..", "..");

function weicheLesen() {
  const s = fs.readFileSync(path.join(WURZEL, "app/Sources/Remote.swift"), "utf8");
  const shim = /func hubShim\(transport: String\) -> String \{\s*"""\n([\s\S]*?)\n\s*"""/.exec(s);
  const arten = /speakerRelayKinds: Set<String> = \[([^\]]*)\]/.exec(s);
  if (!shim || !arten) {
    console.log("Weiche: `hubShim` oder `speakerRelayKinds` steht nicht mehr so "
      + "in app/Sources/Remote.swift -- die Probe muss mit der App mitziehen.");
    process.exit(1);
  }
  return {
    shim: shim[1].replace("\\(transport)",
      "hub.send = function (s) { parent.weiche(window.name, s); };"),
    arten: JSON.stringify(JSON.parse("[" + arten[1] + "]"))
  };
}

const seite = (arten, helfer) => `<!DOCTYPE html><meta charset="utf-8"><title>Weiche</title>
<body style="margin:0"><script>
var ARTEN = ${arten}, PULTE = location.search === "?2" ? ["A", "B"] : ["A"];
var ZEIT = { S: 0, A: 0, B: 0 }, AN = { S: true, A: true, B: true }, VERLOREN = {}, MIT = null;
localStorage.clear(); sessionStorage.clear();
function leitung(p, an) { AN[p] = an; }
function an(name, s, dt) { setTimeout(function () {
  if (!AN[name] || (VERLOREN[name] && JSON.parse(s).kanal === VERLOREN[name])) return;
  var h = frames[name] && frames[name].__tsHub; if (h && h.recv) h.recv(s); }, dt || 0); }
function weiche(von, s) {
  if (!AN[von]) return;
  var d = JSON.parse(s);
  if (MIT) MIT.push([von, d]);
  if (von === "S") { PULTE.forEach(function (p) { an(p, s, ZEIT[p]); }); return; }
  an("S", s, ZEIT[von]);
  if (ARTEN.indexOf(d.kanal) >= 0) {
    PULTE.forEach(function (p) { if (p !== von) an(p, s, ZEIT[von] + ZEIT[p]); });
  }
}
// Die Ablage der App: dieselben Fragen und Antworten wie ihre Brücke.
var ABLAGE = { klassen: [], dok: {}, zweit: {}, fremd: {}, warte: 5, start: 0, fehler: {}, ruf: [] };
function bruecke(m) {
  var A = ABLAGE, a;
  A.ruf.push(m.tu + ":" + (m.k || ""));
  // Eins nach dem anderen: Haelt die Frage nach dem Ordner \`start\` auf, wartet auch der Rest.
  if (m.tu === "start") A.auf = Date.now() + A.start;
  if (m.tu === "start") a = { fassung: 1, klassen: A.klassen.slice() };
  else if (A.fehler[m.tu + ":" + m.k]) a = { fehler: A.fehler[m.tu + ":" + m.k] };
  else if (m.tu === "lies") a = { doc: A.dok[m.k] || null, zweit: A.zweit[m.k] };
  else if (m.tu === "schreib" && A.fremd[m.k] && !m.beiseite) a = { fehler: "konflikt", doc: A.fremd[m.k] };
  else if (m.tu === "zeige" || m.tu === "teile") a = { ok: true };
  else if (m.tu === "csv") { A.csv = m; a = { ok: true, pfad: "/Users/wer/" + m.id + ".csv" }; }
  else if (m.tu === "pdf") { A.pdf = m; a = { ok: true, pfad: "/Users/wer/" + m.k + ".pdf", warnung: "Hinweis" }; }
  else {
    A.dok[m.k] = m.doc;
    var o = JSON.parse(m.doc).klasse;
    if (m.k !== "?" && !A.klassen.some(function (x) { return x.id === m.k; })) A.klassen.push(o);
    a = { ok: true };
  }
  return new Promise(function (r) { setTimeout(function () { r(a); }, Math.max(A.warte, (A.auf || 0) - Date.now())); });
}
function dok(k) { return ABLAGE.dok[k] ? JSON.parse(ABLAGE.dok[k]) : null; }
function rahmen(n) {
  var f = document.createElement("iframe");
  f.name = n; f.allow = "autoplay"; f.style.cssText = "width:760px;height:430px;border:0";
  f.src = "deck.html" + (n === "S" ? "" : "#speaker");
  document.body.appendChild(f);
}
function losgehts() { ["S"].concat(PULTE).forEach(rahmen); }
// Handgriffe, damit die Faelle lesbar bleiben.
function taste(w, k, mehr) {
  var o = { key: k, bubbles: true, cancelable: true };
  for (var x in mehr) o[x] = mehr[x];
  frames[w].document.dispatchEvent(new (frames[w].KeyboardEvent)("keydown", o));
}
function ort(w) { var s = frames[w].typstage.pruef.stand(); return (s.folie + 1) + "." + s.aufFolie; }
function geh(w, folie, schritt) {
  var t = frames[w].typstage;
  t.goto(t.steps.findIndex(function (x) { return x.slide === folie - 1 && x.step === schritt; }), true);
}
${helfer || ""}
if (!location.hash) losgehts();
</script>`;

const BRUECKE = `<script>if (window.name === "S") window.webkit = { messageHandlers: {
  typstageApp: { postMessage: function (m) { return parent.bruecke(m); } } } };</script>`;

/// Setzt das Deck, startet Server und Browser und gibt zurück, womit eine Probe
/// arbeitet. `opt`: name, deck (Typst), helfer (JS für die Seite), dateien
/// ({"/x.mp4": [typ, Buffer]}), ablage (Brücke der App dazu), browser,
/// nur (Teil eines Namens oder eine Funktion, die ihn bejaht).
async function weiche(opt) {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-" + opt.name + "-"));
  const klagen = [], w = { klagen, fall: "" };
  let b = null, server = null;
  w.ende = async () => {
    if (b) await b.ende();
    if (server) { if (server.closeAllConnections) server.closeAllConnections(); server.close(); }
    fs.rmSync(tmp, { recursive: true, force: true });
  };
  try {
    const app = weicheLesen();
    const pkg = path.join(tmp, "pkg", "preview", "typstage");
    fs.mkdirSync(pkg, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(pkg, "0.6.0"));
    fs.writeFileSync(path.join(tmp, "deck.typ"), opt.deck);
    execFileSync("typst", ["compile", "--format", "html", "--features", "html",
      "--package-path", path.join(tmp, "pkg"), "--root", tmp,
      path.join(tmp, "deck.typ"), path.join(tmp, "deck.html")], { stdio: ["ignore", "ignore", "pipe"] });
    const deck = fs.readFileSync(path.join(tmp, "deck.html"), "utf8")
      .replace(/<head[^>]*>/, m => m + "<script>" + app.shim + "</script>" + (opt.ablage ? BRUECKE : ""));
    // Eine Probe darf das Deck unterwegs austauschen: `w.dateien["/deck.html"][1]`.
    w.dateien = {
      "/": ["text/html", seite(app.arten, opt.helfer)], "/deck.html": ["text/html; charset=utf-8", deck],
      ...opt.dateien
    };
    server = http.createServer((q, r) => {
      const d = w.dateien[q.url.split("?")[0]];
      if (!d) { r.statusCode = 404; r.end(); return; }
      let k = Buffer.from(d[1]);
      r.setHeader("Content-Type", d[0]); r.setHeader("Accept-Ranges", "bytes");
      const m = /bytes=(\d+)-(\d*)/.exec(q.headers.range || "");
      if (m) {
        const z = m[2] ? +m[2] : k.length - 1;
        r.statusCode = 206;
        r.setHeader("Content-Range", `bytes ${m[1]}-${z}/${k.length}`);
        k = k.subarray(+m[1], z + 1);
      }
      r.end(k);
    });
    await new Promise(r => server.listen(0, "127.0.0.1", r));
    const url = "http://127.0.0.1:" + server.address().port + "/";

    w.b = b = await starte(opt.browser || chromePfad());
    const ev = w.ev = (js) => b.ev(js);
    w.klage = (t) => klagen.push(w.fall + ": " + t);
    // Warten, bis etwas stimmt, höchstens `frist`: der letzte Wert zählt.
    w.gleich = async (was, js, soll, frist) => {
      let ist;
      for (let t = 0; t <= (frist == null ? 3000 : frist); t += 100) {
        ist = await ev(js);
        if (ist === soll) return true;
        await schlaf(100);
      }
      w.klage(was + " ist " + JSON.stringify(ist) + ", erwartet " + JSON.stringify(soll));
      return false;
    };
    // Und bleibt es dabei? Für alles, was NICHT geschehen darf.
    w.bleibt = async (was, js, soll, dauer) => {
      await schlaf(dauer || 700);
      await w.gleich(was, js, soll, 0);
    };
    w.bereit = async (fenster) => {
      await w.gleich("Fenster " + fenster, `!!(frames.${fenster}.typstage
        && frames.${fenster}.document.readyState === "complete"
        && frames.${fenster}.typstage.kanal.verbunden())`, true, 15000);
      await schlaf(300);
    };
    w.laden = (fenster) =>
      ev(`frames.${fenster}.typstage = null; frames.${fenster}.location.reload()`);
    w.neu = async (fenster) => {
      await w.laden(fenster);
      await w.bereit(fenster);
      // Zwei Schläge: der erste stellt vor, der zweite gleicht ab.
      await schlaf(2200);
    };
    w.tasten = async (fenster, tasten) => {
      for (const k of tasten) {
        await ev(`taste("${fenster}", ${JSON.stringify(k)})`);
        await schlaf(120);
      }
    };
    // `vorher` läuft auf der Seite, bevor ein Fenster aufgeht.
    w.faelle = async (name, pulte, tun, vorher) => {
      if (typeof opt.nur === "function" ? !opt.nur(name) : !name.includes(opt.nur || "")) return;
      w.fall = name + (pulte > 1 ? " (zwei Pulte)" : "");
      await b.navigiere("about:blank");
      await b.navigiere(url + (pulte > 1 ? "?2" : "") + (vorher ? "#warte" : ""));
      if (vorher) {
        await w.gleich("die Seite", `typeof losgehts`, "function", 5000);
        await ev(vorher + "; losgehts()");
      }
      await schlaf(400);
      // Ein echter Klick, damit der Browser Ton erlaubt. Neben die Rahmen.
      for (const type of ["mousePressed", "mouseReleased"]) {
        await b.ruf("Input.dispatchMouseEvent", { type, x: 1590, y: 890, button: "left", clickCount: 1 });
      }
      for (const f of ["S", "A", "B"].slice(0, pulte + 1)) await w.bereit(f);
      await schlaf(700);
      const bisher = klagen.length;
      try { await tun(); } catch (e) { w.klage(e.stack.split("\n").slice(0, 2).join(" ")); }
      const fehler = await ev(`JSON.stringify(["S","A","B"]
        .filter(function (f) { return frames[f] && frames[f].typstage; })
        .map(function (f) { return frames[f].typstage.pruef.fehler(); }).flat())`);
      if (fehler !== "[]") klagen.push(w.fall + ": Meldungen der Laufzeit " + fehler);
      console.log((klagen.length === bisher ? "  gut  " : "  ROT  ") + w.fall);
    };
  } catch (e) {
    await w.ende();
    throw e;
  }
  return w;
}

/// Das Ende einer Probe: Klagen drucken, sonst den Satz `gut`.
function urteil(titel, klagen, gut) {
  if (!klagen.length) { console.log(titel + ": " + gut); return; }
  console.log(titel + ": " + klagen.length + " Beanstandung(en)");
  for (const k of klagen) console.log("  - " + k);
  process.exitCode = 1;
}

module.exports = { weiche, urteil, schlaf, WURZEL };
