// pruefe-rahmen-medium.js — bedient die Mediensteuerung auch einen
// eingebetteten Rahmen, der sich dafür angemeldet hat?
//
//   node .github/scripts/pruefe-rahmen-medium.js [bedienen | fuehrung]
//
// Zwei kleine Testrahmen im echten Deck, beide Fenster echt. `spiegel` bringt
// wie blockstage den Saal selbst nach und wird darum am Pult geführt, `saal`
// spiegelt sich nicht und wird im Saal geführt. Jeder Rahmen schreibt mit,
// welchen Befehl er bekam: Ein Druck muss genau ein Befehl in genau einem
// Fenster sein.
const { starte, schlaf } = require("./decklauf/cdp.js");
const { execFileSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path");
const assert = require("assert");
const WURZEL = path.resolve(__dirname, "..", "..");
const CHROME = process.env.CHROME || (process.platform === "darwin"
  ? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" : "google-chrome");

const rahmen = (name, spiegel, ende) => `<script>
var S = { l: false, n: 0 }, log = [];
function melde() { parent.postMessage({ typstage: 1, medium: { titel: "Programm ${name}", laeuft: S.l,
  stelle: S.n, ende: ${ende}, schritt: "ein Block" } }, "*"); }
function neu() { melde(); ${spiegel ? `if (parent.typstage.rolle === "speaker")
  parent.postMessage({ typstage: 1, spiegel: "${name}", stand: { l: S.l, n: S.n } }, "*");` : ""} }
addEventListener("message", function (e) {
  var d = e.data;
  if (!d || d.typstage !== 1) return;
  if (d.spiegel) { S = d.stand; melde(); return; }
  if (d.medium === undefined) return;
  log.push(d.medium + (d.wert == null ? "" : ":" + d.wert));
  if (d.medium === "play") S.l = true;
  if (d.medium === "pause") S.l = false;
  if (d.medium === "vor") S.n++;
  if (d.medium === "zurueck") S.n = Math.max(0, S.n - 1);
  if (d.medium === "stelle") S.n = d.wert;
  neu();
});
var z = 0, ruf = setInterval(function () {
  if (z++ > 100 || frameElement.dataset.live === "1") { clearInterval(ruf); melde(); return; }
  parent.postMessage({ typstage: 1, ready: 1${spiegel ? ", spiegel: 1" : ""} }, "*");
}, 50);
</script>`;
const still = `<script>var log = [];
addEventListener("message", function (e) { if (e.data && e.data.medium !== undefined) log.push(e.data.medium); });
parent.postMessage({ typstage: 1, ready: 1 }, "*");</script>`;

const DECK = `#import "@preview/typstage:0.7.0": *
#show: presentation.with(transition: "none")
== Spiegel
#embed(html: read("spiegel.html"), bridge: "spiegel", width: 200pt, height: 100pt)
== Saal
#embed(html: read("saal.html"), bridge: "saal", width: 200pt, height: 100pt)
== Still
#embed(html: read("still.html"), bridge: "still", width: 200pt, height: 100pt)
== Verdeckt
#embed(html: read("spaet.html"), bridge: "spaet", width: 200pt, height: 100pt, at: "2")
#anim(at: 3)[drei]
`;

// Zwei Teile, jeder mit eigenem Browser: bedienen, und wer wann führt.
async function teil(was) {
  const zeilen = [], console = { log: z => zeilen.push(z) };
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "typstage-rahmen-"));
  let b, pult;
  try {
    const pkg = path.join(tmp, "pkg/preview/typstage");
    fs.mkdirSync(pkg, { recursive: true });
    fs.symlinkSync(WURZEL, path.join(pkg, "0.7.0"));
    fs.writeFileSync(path.join(tmp, "spiegel.html"), rahmen("spiegel", true, "null"));
    fs.writeFileSync(path.join(tmp, "saal.html"), rahmen("saal", false, "12"));
    fs.writeFileSync(path.join(tmp, "spaet.html"), rahmen("spaet", false, "12"));
    fs.writeFileSync(path.join(tmp, "still.html"), still);
    fs.writeFileSync(path.join(tmp, "deck.typ"), DECK);
    execFileSync("typst", ["compile", "--features", "html", "--format", "html", "--package-path",
      path.join(tmp, "pkg"), "--root", tmp, path.join(tmp, "deck.typ"), path.join(tmp, "deck.html")],
      { stdio: "pipe" });

    b = await starte(CHROME);
    await b.navigiere("file://" + path.join(tmp, "deck.html"));
    const fenster = (name, wo) => `${wo}.document.querySelector('[data-bridge="${name}"] iframe').contentWindow`;
    const log = async (name, wo) => {
      await schlaf(350);
      const w = fenster(name, wo || "window");
      return (await b.ev(`${w}.log.splice(0).join(",")`));
    };
    const stand = (name, wo) => b.ev(`JSON.stringify(${fenster(name, wo || "window")}.S)`);
    async function bis(js, was) {
      for (let i = 0; i < 80; i++) { if (await b.ev(js)) return; await schlaf(100); }
      assert.fail(was);
    }
    const gleich = (ist, soll, was) => { if (ist !== soll) assert.fail(was + ": " + JSON.stringify(ist) + " statt " + JSON.stringify(soll)); console.log("  ok  " + was); };
    const da = name => bis(`!!document.querySelector('[data-bridge="${name}"] iframe')?.tsMedium`, name + " meldet sich an");

    await bis("!!window.typstage", "Laufzeit steht");
    if (was === "fuehrung") { await fuehrung(); return zeilen; }
    console.log("Ohne Pult");
    await b.ev("typstage.goto(0, true)"); // die Titelfolie, falls es eine gibt
    await b.ev(`typstage.goto(typstage.steps.findIndex(s => typstage.slides[s.slide].querySelector('[data-bridge="spiegel"]')), true)`);
    await da("spiegel");
    await b.taste("k"); gleich(await log("spiegel"), "play", "k startet");
    await b.taste("l"); await b.taste("l"); await b.taste("j");
    gleich(await log("spiegel"), "vor,vor,zurueck", "l und j sind je ein Schritt");
    await b.taste("k"); gleich(await log("spiegel"), "pause", "k hält an");
    await b.taste("k"); await log("spiegel");
    await b.taste("b"); gleich(await log("spiegel"), "pause", "Schwarz hält an");
    await b.taste("b"); gleich(await log("spiegel"), "play", "hell läuft weiter");
    await b.taste("k"); await log("spiegel");
    await b.taste("b"); await b.taste("b");
    gleich(await log("spiegel"), "", "was vorher stand, bleibt nach Schwarz stehen");
    await b.taste("k"); await schlaf(100); await b.taste("b"); await schlaf(100); await b.taste("k"); await schlaf(100);
    await b.taste("k"); await schlaf(100); await b.taste("b");
    gleich(await log("spiegel"), "play,pause,play,pause", "wer im Dunkeln selbst anhält, will es stehen lassen");
    await b.taste("k"); await log("spiegel");
    await b.taste("ArrowRight"); gleich(await log("spiegel"), "pause", "Folie verlassen hält an");
    await da("saal");
    await b.taste("l"); gleich(await log("spiegel"), "", "nur die sichtbare Folie bekommt Befehle");
    gleich(await log("saal"), "vor", "der Rahmen der neuen Folie bekommt sie");
    await b.taste("ArrowRight"); await schlaf(300);
    await b.taste("k"); gleich(await log("still"), "", "ein Rahmen ohne Anmeldung bekommt nichts");
    await b.taste("ArrowRight"); await schlaf(300); await b.taste("k");
    gleich(await log("spaet"), "", "ein verdeckter Rahmen bekommt nichts");
    await b.taste("ArrowRight"); await schlaf(300); await b.taste("k");
    gleich(await log("spaet"), "play", "aufgedeckt schon");
    await b.taste("ArrowLeft"); gleich(await log("spaet"), "pause", "wieder verdeckt hält er an");

    console.log("Mit Pult, der Rahmen spiegelt sich");
    await b.taste("Home"); await schlaf(200);
    await b.ev(`typstage.goto(typstage.steps.findIndex(s => typstage.slides[s.slide].querySelector('[data-bridge="spiegel"]')), true)`);
    await b.ruf("Runtime.evaluate", { expression: "window.__p=window.open(location.href.split('#')[0]+'#speaker')", userGesture: true });
    await bis(`!!__p?.typstage && !!__p.document.querySelector('[data-bridge="spiegel"] iframe')?.tsMedium`, "Pult steht");
    pult = await b.zweites();
    await schlaf(900);
    const knopf = id => b.ev(`__p.document.querySelector('[data-k="${id}"]').click()`);
    const name = id => b.ev(`__p.document.querySelector('[data-k="${id}"]').title`);
    await log("spiegel"); await log("spiegel", "__p");
    const beide = async (soll, was) => {
      gleich((await log("spiegel", "__p")) + "|" + (await log("spiegel")), soll + "|", was + ": nur das Pult führt aus");
      gleich(await stand("spiegel"), await stand("spiegel", "__p"), was + ": der Saal steht gleich");
    };
    await pult.taste("k"); await beide("play", "k am Pult");
    await pult.taste("l"); await pult.taste("l"); await beide("vor,vor", "l l am Pult");
    await knopf("mvor"); await knopf("mvor"); await knopf("mzurueck"); await beide("vor,vor,zurueck", "Knöpfe am Pult");
    await knopf("mspiel"); await beide("pause", "der mittlere Knopf");
    await b.taste("k"); await beide("play", "k im Saal");
    await b.taste("l"); await beide("vor", "l im Saal");
    await b.taste("b"); await beide("pause", "Schwarz im Saal");
    await b.taste("b"); await beide("play", "hell im Saal");
    await pult.taste("b"); await beide("pause", "Schwarz am Pult");
    await pult.taste("b"); await beide("play", "hell am Pult");
    gleich(await name("mvor"), "+ ein Block  (l)", "die Sprungweite steht am Knopf vor");
    gleich(await name("mzurueck"), "\u2212 ein Block  (j)", "und am Knopf zurück");
    await b.ev(`__p.typstage.pult.blatt('medien')`); await schlaf(400);
    gleich(await b.ev(`__p.document.querySelectorAll('.ts-sp-medium').length`), 1, "eine Zeile im Blatt Medien");
    gleich(await b.ev(`(z => [z.querySelector('span').textContent, z.querySelector('input').hidden, z.querySelector('output').textContent].join('|'))(__p.document.querySelector('.ts-sp-medium'))`),
      "Programm spiegel|true|" + JSON.parse(await stand("spiegel")).n, "ohne Ende keine Leiste, nur die Stelle");

    console.log("Mit Pult, der Rahmen spiegelt sich nicht");
    await b.ev(`__p.typstage.pult.blatt(false)`);
    await pult.taste("ArrowRight"); await schlaf(900);
    await log("saal"); await log("saal", "__p");
    await pult.taste("l"); await knopf("mvor");
    gleich((await log("saal", "__p")) + "|" + (await log("saal")), "|vor,vor", "ihn führt der Saal");
    await b.ev(`__p.typstage.pult.blatt('medien')`); await schlaf(400);
    const ziel = "__p.document.querySelector('.ts-sp-medium input')";
    gleich(await b.ev(`${ziel}.max + "|" + ${ziel}.hidden`), "12|false", "mit Ende hat er eine Leiste");
    await b.ev(`(s => { s.value = '7'; s.dispatchEvent(new __p.Event('input', { bubbles: true })); })(${ziel})`);
    await schlaf(400);
    gleich(await log("saal"), "stelle:7", "die Leiste setzt die Stelle");

    console.log("Das Pult ist zu");
    await pult.taste("ArrowLeft"); await schlaf(900);
    await log("spiegel");
    await pult.ende(); pult = null; await b.ev("__p.close()"); await schlaf(600);
    await b.taste("l"); gleich(await log("spiegel"), "vor", "dann führt wieder der Saal");
    return zeilen;

    async function fuehrung() {
      const zu = (name, wo) => b.ev(`(t => t.goto(t.steps.findIndex(s => t.slides[s.slide].querySelector('[data-bridge="${name}"]')), true))(${wo || "window"}.typstage)`);
      const laeuft = async (wo) => JSON.parse(await stand("spiegel", wo)).l;
      const tippe = async (wer, t) => { await wer.taste(t); await schlaf(350); };
      const spiegelDa = wo => bis(`!!${wo}?.typstage && !!${wo}.document.querySelector('[data-bridge="spiegel"] iframe')?.tsMedium`, "Rahmen meldet sich in " + wo);
      const auf = async () => {
        await b.ruf("Runtime.evaluate", { expression: "window.__p=window.open(location.href.split('#')[0]+'#speaker')", userGesture: true });
        await spiegelDa("__p"); pult = await b.zweites(); await schlaf(900);
      };
      const klick = async id => { await b.ev(`__p.document.querySelector('[data-k="${id}"]').click()`); await schlaf(350); };

      console.log("Das Pult kommt dazu, während es läuft");
      await zu("spiegel"); await da("spiegel");
      await tippe(b, "k"); await auf();
      gleich(await laeuft("window"), true, "im Saal läuft es weiter");
      gleich(await b.ev(`__p.document.querySelector('[data-k="mspiel"]').dataset.zeichen`), "pause", "der Knopf am Pult zeigt das");
      await tippe(b, "b"); gleich(await laeuft("window"), false, "Schwarz hält es an");
      await tippe(b, "b"); gleich(await laeuft("window"), true, "hell läuft es weiter");
      await klick("mspiel"); gleich(await laeuft("window"), false, "der Knopf am Pult hält es an");
      gleich(await laeuft("__p"), false, "und startet keinen zweiten Lauf");
      await b.ev(`__p.document.querySelector('[data-bridge="spiegel"] iframe').contentWindow.postMessage({ typstage: 1, medium: "play" }, "*")`);
      await schlaf(400);
      gleich(await laeuft("window"), true, "eine Hand am Rahmen des Pults übernimmt");
      await log("spiegel"); await log("spiegel", "__p");
      await tippe(b, "l"); gleich((await log("spiegel", "__p")) + "|" + (await log("spiegel")), "vor|", "ab da führt das Pult");

      console.log("Im Dunkeln");
      await tippe(pult, "b"); await klick("mspiel"); await klick("mspiel"); await tippe(pult, "b");
      gleich(await laeuft("window"), false, "am Knopf angehalten bleibt nach dem Hellschalten stehen");
      await klick("mspiel"); await tippe(b, "b");
      gleich(await laeuft("__p"), false, "Schwarz hält das Pult an");
      await b.navigiere("file://" + path.join(tmp, "deck.html") + "#" + (await b.ev("typstage.state() + 1")));
      await bis("!!window.typstage && typstage.kanal.verbunden()", "der Saal ist wieder da");
      await spiegelDa("window"); await schlaf(1200);
      // `__p` ging mit dem alten Saal verloren, das Pult selbst nicht.
      const amPult = js => pult.ev(js);
      const pl = () => amPult(`document.querySelector('[data-bridge="spiegel"] iframe').contentWindow.S.l`);
      await tippe(b, "b"); gleich(await pl(), true, "der Saal lud im Dunkeln neu: hell läuft es weiter");

      console.log("Eingefroren");
      await tippe(pult, "e"); await tippe(pult, "ArrowRight"); await schlaf(300);
      gleich(await laeuft("window"), true, "Weiterblättern am Pult hält den Saal nicht an");
      await tippe(pult, "ArrowLeft"); await tippe(b, "b");
      gleich(await laeuft("window"), false, "zurückgeblättert hält Schwarz ihn trotzdem an");
      await tippe(b, "b"); await tippe(pult, "e"); await schlaf(400);
      await tippe(pult, "ArrowRight"); await tippe(pult, "ArrowLeft"); await schlaf(300);
      await log("spiegel"); await pult.ev(`document.querySelector('[data-bridge="spiegel"] iframe').contentWindow.log.splice(0)`);
      const vorher = await pl();
      await pult.taste("k"); await pult.taste("k"); await schlaf(900);
      gleich(await pl(), vorher, "k k ganz schnell hebt sich auf");
      await b.taste("k"); await b.taste("b"); await schlaf(900);
      gleich((await pl()) + "|" + (await laeuft("window")), "false|false", "k und gleich Schwarz: es bleibt still");
      await tippe(b, "b"); await tippe(b, "k"); await schlaf(700);
      gleich(await pl(), false, "wieder angehalten");
      await tippe(pult, "ArrowRight"); await schlaf(900); await log("saal");
      await tippe(pult, "ArrowLeft"); await pult.taste("ArrowRight"); await pult.taste("k"); await schlaf(700);
      gleich(await log("saal"), "play", "k gleich nach dem Blättern erreicht den Saal");
      await b.taste("k"); await schlaf(300);

      console.log("Zweimal neu geladen im Dunkeln");
      const neuLaden = async () => {
        await b.navigiere("file://" + path.join(tmp, "deck.html") + "#" + (await b.ev("typstage.state() + 1")));
        await b.ruf("Page.reload", {}); await schlaf(500);
        await bis("!!window.typstage && typstage.kanal.verbunden()", "der Saal ist wieder da"); await spiegelDa("window"); await schlaf(1200);
      };
      await tippe(pult, "ArrowLeft"); await schlaf(500);
      if (!(await pl())) await tippe(pult, "k");
      gleich(await pl(), true, "es läuft"); await schlaf(700);
      await tippe(b, "b"); await neuLaden(); await neuLaden(); await tippe(b, "b"); await schlaf(300);
      gleich(await pl(), true, "auch nach dem zweiten Laden läuft es weiter"); await schlaf(700);
      await tippe(b, "b"); await b.taste("k"); await schlaf(700); await b.taste("k"); await schlaf(700);
      await neuLaden(); await tippe(b, "b"); await schlaf(300);
      gleich(await pl(), false, "im Dunkeln angehalten bleibt es auch nach dem Laden stehen");

      console.log("Zwei Pulte");
      // Das zweite stellt die Probe nach, wie die App es anliefert: Nachrichten
      // des Pults mit eigener Kennung, über eine Leitung ohne `closed`.
      // Das echte Fenster muss zu sein, sonst meldet es sich dazwischen.
      await pult.ev("setTimeout(() => window.close(), 50), 1"); await schlaf(400);
      await pult.ende(); pult = null;
      await b.navigiere("file://" + path.join(tmp, "deck.html"));
      await bis("!!window.typstage", "Laufzeit steht");
      await zu("spiegel"); await da("spiegel");
      await b.ev(`(() => {
        const c = new MessageChannel(); window.raus = [];
        c.port1.postMessage = m => { if (m.kanal === "medien") raus.push(m.fuer + ":" + m.action + (m.still ? " still" : "")); };
        window.opener = c.port1;
        window.sag = (wer, tat, paused) => window.dispatchEvent(new MessageEvent("message", { source: c.port1, data: {
          typstage: 1, kanal: "rahmenstand", deck: location.pathname + "|" + typstage.slides.length + "." + typstage.steps.length, wer, neu: 1, tat: tat ? "r0" : "",
          items: [{ id: "r0", rahmen: 1, spiegel: true, time: 0, start: 0, duration: 0, paused, schritt: "ein Block", title: "x" }] } }));
      })()`);
      const raus = async () => { await schlaf(200); return b.ev("raus.splice(0).join(',')"); };
      await b.ev(`sag("mac", 0, true); sag("mac", 1, false); sag("ipad", 0, true)`);
      gleich(await b.ev("typstage.kanal.verbunden()"), true, "die Leitung steht");
      await b.taste("k"); gleich(await raus(), "mac:pause", "ein neues, ruhendes Pult nimmt dem laufenden nichts weg");
      await b.ev(`sag("mac", 1, true); sag("mac", 1, false)`); await schlaf(700);
      await b.taste("b"); gleich(await raus(), "mac:pause", "Schwarz trifft das laufende");
      await b.ev(`sag("mac", 1, true)`);
      await b.taste("b"); gleich(await raus(), "mac:play", "und hell auch");
      await b.ev(`sag("mac", 1, false)`); await schlaf(700);
      await b.ev(`sag("ipad", 1, false)`); gleich(await raus(), "mac:pause still", "das alte hält still an, wenn ein anderes übernimmt");
      await b.ev(`sag("mac", 0, true)`);
      await b.taste("k"); gleich(await raus(), "ipad:pause", "wer zuletzt etwas tat, führt");
      await schlaf(5300); await log("spiegel");
      await b.taste("l"); gleich((await raus()) + "|" + (await log("spiegel")), "|vor", "schweigen alle, führt der Saal");
      await b.ev(`sag("ipad", 0, false)`); gleich(await raus(), "ipad:pause still", "ein aufgewachtes Pult nimmt ihm nichts weg");

      console.log("Anmeldung");
      await zu("saal"); await da("saal");
      await b.ev(`document.querySelector('[data-bridge="saal"] iframe').srcdoc = "<p>andere Seite</p>"`);
      await bis(`!document.querySelector('[data-bridge="saal"] iframe').tsMedium`, "eine neue Seite im Rahmen löscht die Anmeldung");
      console.log("  ok  eine neue Seite im Rahmen löscht die Anmeldung");
    }
  } catch (e) {
    e.message = zeilen.concat("FEHLER: " + e.message).join("\n"); throw e;
  } finally {
    if (pult) await pult.ende();
    if (b) await b.ende();
    fs.rmSync(tmp, { recursive: true, force: true });
  }
}
Promise.allSettled(["bedienen", "fuehrung"].filter(t => !process.argv[2] || t === process.argv[2]).map(teil)).then(l => {
  l.forEach(e => console.log(e.status === "fulfilled" ? e.value.join("\n") : e.reason.message));
  if (l.some(e => e.status !== "fulfilled")) process.exitCode = 1;
  else console.log("PASS: eingebettete Rahmen in der Mediensteuerung");
});
