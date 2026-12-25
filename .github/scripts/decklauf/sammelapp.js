// =============================================================================
// sammelapp.js — die Mac-App beim Sammeln, nachgestellt
// =============================================================================
// Helfer fuer `weiche({ ablage: true, helfer: SAMMELAPP + ... })`. Die Attrappe
// antwortet auf `tu: "sammeln"` wie `app/Sources/Schueler.swift`; `gib` und `lage`
// spielen die iPads. Den echten Server prueft `app/pruefe.sh`.
// Ein echter Code aus `qrBits` der App, mit seinem einen Modul Rand.
const CODE = { n: 27, bits: (`
000000000000000000000000000
011111110101000010011111110
010000010110111000010000010
010111010111100111010111010
010111010001001010010111010
010111010101111010010111010
010000010001010000010000010
011111110101010101011111110
000000000000100110000000000
010011111101011000100101110
010101000000000110111111100
000001010001110100000010010
001000000100101001001011110
011001111100011010101100010
010111101010001101101100100
011010010001111011011111110
010000001010001110110101010
010101010101011011111111100
000000000101010001000101100
011111110111101111010111010
010000010101001111000111010
010111010100010001111100110
010111010111001000001011010
010111010001000101011001110
010000010001001000111110110
011111110110100101010110010
000000000000000000000000000
`).replace(/\s/g, "") };

const SAMMELAPP = `
var QR = ${JSON.stringify(CODE)};
var APPS = { ruf: [], adressen: ["192.168.178.123:8139", "10.0.0.7:8139"], warte: 10, nr: 0, lauf: "", offen: 0, fehler: "" };
var bruecke0 = bruecke;
bruecke = function (m) {
  if (m.tu === "datei" && DATEI.da) return datei(m);
  if (m.tu !== "sammeln") return bruecke0(m);
  m = JSON.parse(JSON.stringify(m));
  APPS.ruf.push(m);
  var a = { ok: m.lauf === APPS.lauf && APPS.offen > 0 }, neu = m.was === "oeffne";
  if (neu && APPS.fehler) a = { fehler: APPS.fehler };
  else if (neu || m.was === "neuercode" && a.ok) {
    if (!neu || m.seit !== APPS.seit || !APPS.offen) APPS.lauf = "lauf" + ++APPS.nr;
    if (neu) APPS.seit = m.seit;
    APPS.offen = 1;
    a = { ok: true, lauf: APPS.lauf, code: "K7M4QX", adressen: APPS.adressen, qr: QR, i: 0, warnung: "" };
  } else if (m.was === "beende" && a.ok) APPS.offen = 0;
  else if (m.was === "adresse" && a.ok) a = { ok: true, qr: QR, i: m.i };
  return new Promise(function (r) { setTimeout(function () { r(a); }, APPS.warte); });
};
// Die gewaehlte CSV-Datei wie in \`app/Sources/Dateileser.swift\`: \`dateiText\` und \`dateiStoer\`
// spielen, was die App beim Nachsehen findet.
var DATEI = { da: 1, ordner: "a", zeit: 0, ruf: [], nr: 0, lauf: "", name: "messung.csv", dateien: {}, warte: 10 };
var starten = bruecke;
bruecke = function (m) {
  return m.tu !== "start" || !DATEI.da ? starten(m) : starten(m).then(function (a) { DATEI.lauf = ""; return Object.assign({ dateien: Object.assign({}, DATEI.dateien) }, a); });
};
function datei(m) {
  m = JSON.parse(JSON.stringify(m));
  DATEI.ruf.push(m);
  var a = { ok: true };
  if (m.was === "waehle" && !DATEI.name) a = { ab: true };
  else if (m.was === "waehle" || m.was === "weiter") {
    if (m.was === "waehle") DATEI.dateien[m.id] = DATEI.name;
    a = DATEI.dateien[m.id] ? { ok: true, lauf: DATEI.lauf = "datei" + ++DATEI.nr, name: DATEI.dateien[m.id],
      ort: ("00000" + Array.from(DATEI.ordner + DATEI.dateien[m.id]).reduce(function (h, c) { return Math.imul(h, 31) + c.charCodeAt(0) >>> 0; }, 7).toString(36)).slice(-6) } : { fehler: "nichts" };
  } else if (m.was === "beende" && m.lauf === DATEI.lauf) DATEI.lauf = "";
  return new Promise(function (r) { setTimeout(function () { r(a); }, DATEI.warte); });
}
function dateiText(t, fest) { nimm("datei", { lauf: DATEI.lauf, text: t, fest: fest !== false, zeit: DATEI.zeit || Math.floor(Date.now() / 1000) }); }
function dateiStoer(f) { nimm("datei", Object.assign({ lauf: DATEI.lauf }, f ? { fehler: f } : { wieder: true })); }
function rufe(was) { return APPS.ruf.filter(function (m) { return m.was === was; }); }
function letzter(was) { return rufe(was).pop() || {}; }
function nimm(art, d) { return frames.S.typstage.app.nimm(art, Object.assign({ lauf: APPS.lauf }, d)); }
// Eine Abgabe, zurueck kommt der Grund aus der Quittung.
function gib(g, n, werte, ger, mehr) {
  var roh = {}; werte.forEach(function (w, i) { roh[i + 1] = w; });
  ger = ger || "geraet0" + g;
  var war = rufe("quittung").length;
  nimm("abgabe", Object.assign({ id: ger + "-1", n: n, ger: ger, g: g, roh: roh }, mehr));
  var q = rufe("quittung").slice(war);
  return q.length !== 1 ? q.length + " Quittungen" : q[0].grund || "da";
}
function lage(o) { nimm("lage", Object.assign({ adressen: APPS.adressen, qr: QR, i: 0, da: 0, belegt: [], warnung: "" }, o)); }
`;

module.exports = { SAMMELAPP };
