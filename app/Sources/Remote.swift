// iPad als Fernbedienung.
//
// Das iPad bekommt keine eigene App, sondern die Sprecheransicht des Decks selbst:
// Safari lädt die .html über einen kleinen Server dieser App mit `#speaker`, also
// mit Notizen, nächster Folie, Uhr und Stift. Dafür muss nur der Kanal anders
// laufen. typstage koppelt Bühne und Pult über `window.opener` und `postMessage`;
// eine Weiche (`hubShim`) gibt jeder Ansicht statt des echten Gegenfensters einen
// MessagePort, dessen `postMessage` die Nachricht an die App schickt – aus den
// WebViews über einen Script-Message-Handler, vom iPad über einen WebSocket. Die
// App verteilt: was die Bühne sagt, geht an alle Pulte; was ein Pult sagt, an die
// Bühne (und Seitenwechsel und Tinte auch an die anderen Pulte).
//
// Zwei Pulte an einer Bühne sieht typstage nicht vor. Dass es trotzdem geht, liegt
// daran, dass die Bühne jede Begrüßung beantwortet und die App die Antwort an alle
// verteilt; `gehe` muss die App selbst weitergeben, weil die Bühne einen fremden
// Seitenwechsel nicht zurückmeldet.

import AppKit
import Network
import CoreImage
import SystemConfiguration

// MARK: - Die Weiche im Deck

/// Kanäle, die ein Pult auch an die anderen Pulte weitergibt: alles, was die
/// Bühne nicht von sich aus an alle zurückmeldet. Schwarz, Einfrieren und Uhr
/// (`sicht`) brauchen das nicht – die Bühne schickt ihren Stand jede Sekunde mit
/// der Begrüßung, und jedes Pult gleicht sich daran an. Nicht dabei: `hallo`
/// (nur die Bühne antwortet), `medien*`, `uhrziffer`, `klang` (Befehle an die Bühne,
/// die ein zweites Pult falsch ausführen würde), ebenso `sammelwunsch`: Was daraus wird,
/// sagt die Bühne mit `sammellage` allen Pulten. Ein `sammelwunsch` wartet auch nicht auf
/// eine fehlende Leitung (`warte`): Ein QR-Code, der erst später auf den Beamer springt, stört.
let speakerRelayKinds: Set<String> = ["gehe", "tinte", "tintestand", "textbox", "adaptiv"]

/// `transport` setzt `hub.send` (ausgehend) und ruft `hub.recv` (eingehend).
func hubShim(transport: String) -> String {
    """
    (function(){
      if (window.__tsHub) return;
      var ch = new MessageChannel(), port = ch.port1, hub = {};
      window.__tsHub = hub;
      // typstage prüft `deck` = Pfad + Folien- und Schrittzahl. Der Pfad ist auf
      // Mac und iPad verschieden; die Zahlen müssen stimmen.
      function eigenesDeck() {
        var t = window.typstage;
        return t && t.slides && t.steps
          ? location.pathname + "|" + t.slides.length + "." + t.steps.length : null;
      }
      function zahlen(d) { d = String(d); var i = d.lastIndexOf("|"); return i < 0 ? "" : d.slice(i); }
      port.postMessage = function (m) { try { hub.send(JSON.stringify(m)); } catch (e) {} };
      port.focus = function () {};
      try { window.opener = port; } catch (e) {}
      if (window.opener !== port) {
        try { Object.defineProperty(window, "opener", { value: port, configurable: true, writable: true }); } catch (e) {}
      }
      hub.recv = function (d) {
        if (typeof d === "string") { try { d = JSON.parse(d); } catch (e) { return; } }
        if (!d || d.typstage !== 1) return;
        var mein = eigenesDeck();
        if (!mein) return;
        // Zählt das Gegenüber anders, ist hier ein anderer Stand des Decks geladen:
        // nichts ausführen, es aber sagen (nur das iPad hat eine Anzeige dafür). Es zählt,
        // was die Bühne sagt; ein anderes iPad kann selbst das veraltete sein.
        var passt = zahlen(d.deck) === zahlen(mein);
        if (hub.stand && (d.kanal === "schritt" || d.kanal === "fremd")) hub.stand(passt, zahlen(d.deck));
        if (!passt) {
          // Die Bühne beantwortet den Gruß eines fremden Standes sonst gar nicht, und das
          // iPad hielte die Leitung für tot, statt den Grund zu nennen.
          if (d.kanal === "hallo") hub.send(JSON.stringify({ typstage: 1, kanal: "fremd", deck: mein }));
          return;
        }
        d.deck = mein;
        window.dispatchEvent(new MessageEvent("message", { data: d, source: port }));
      };
      \(transport)
    })();
    """
}

let nativeTransport = """
hub.send = function (s) { window.webkit.messageHandlers.typstageHub.postMessage(s); };
"""

/// Zwei große Blätterknöpfe fürs iPad: ohne Tastatur gibt es sonst keinen Weg
/// weiter, denn ein Tipp auf die Folie gehört dem Stift. Sie lösen dieselben
/// Pfeiltasten aus wie eine Tastatur, also auch die Sonderfälle (cue-Folien).
let remoteControls = """
(function(){
  function taste(k) { window.dispatchEvent(new KeyboardEvent("keydown", { key: k, bubbles: true })); }
  function knopf(text, k, titel) {
    var b = document.createElement("button");
    b.textContent = text; b.title = titel; b.setAttribute("aria-label", titel);
    b.style.cssText = "width:76px;height:60px;border:0;border-radius:16px;font:600 30px -apple-system,sans-serif;" +
      "color:#fff;background:rgba(235,94,40,.92);box-shadow:0 4px 14px rgba(0,0,0,.35);" +
      "touch-action:manipulation;-webkit-tap-highlight-color:transparent";
    b.addEventListener("pointerdown", function (e) { e.preventDefault(); e.stopPropagation(); taste(k);
      b.style.transform = "scale(.94)"; setTimeout(function(){ b.style.transform = ""; }, 120); });
    b.addEventListener("click", function (e) { e.preventDefault(); e.stopPropagation(); });
    return b;
  }
  function bau() {
    // Das Pult ab typstage 0.6 hat Zurueck und Weiter in seiner eigenen Leiste.
    var t = window.typstage;
    if (t && t.rolle === "speaker" && t.pult && t.pult.leiste) return;
    var leiste = document.createElement("div");
    leiste.style.cssText = "position:fixed;right:14px;bottom:calc(14px + env(safe-area-inset-bottom));" +
      "z-index:2147483646;display:flex;gap:10px";
    leiste.appendChild(knopf("‹", "ArrowLeft", "Zurück"));
    leiste.appendChild(knopf("›", "ArrowRight", "Weiter"));
    document.body.appendChild(leiste);
  }
  if (document.readyState !== "loading") bau(); else addEventListener("DOMContentLoaded", bau);
})();
"""

func webSocketTransport(port: UInt16, token: String) -> String {
    """
    var ws = null, wegSeit = Date.now(), versuch = 0, fremd = null, marke = null, schonDa = false, zuletzt = 0, sitzung = null, pruefen = false, geht = 0;
    // Was ohne Leitung geschrieben wird, geht nicht verloren: Fertige Striche, Texte und
    // Einträge warten hier und gehen hinaus, sobald dieselbe Bühne wieder da ist. Ein Abriss
    // fällt erst nach Sekunden auf; deshalb wartet auch, was eben noch hinausging, bis die
    // Bühne sich danach gemeldet hat. Doppelt schadet nicht, alles trägt feste Kennungen.
    // Nur Decks, deren Nachrichten eine Klasse nennen (`k`), kennen solche Kennungen.
    var wartet = [], wartetGross = 0, wartetVoll = false, ep = null, letzte = 0;
    var TEXTE = { de: {
        voll: "Zu viel ohne Verbindung geschrieben – nicht alles ist am Mac angekommen",
        geleert: "Am Mac wurde inzwischen geleert – ohne Verbindung Geschriebenes wurde nicht übernommen",
        klasse: "Ohne Verbindung Geschriebenes gehörte zu einer anderen Klasse und wurde nicht übernommen",
        spaeter: "Ohne Verbindung Geschriebenes kommt an, sobald seine Klasse wieder gewählt ist",
        ohne: "Keine Verbindung zum Mac", anders: "Am Mac läuft ein anderer Stand – dort ⌘R drücken",
        schluessel: "Am Mac gilt ein neuer Schlüssel – bitte dort neu scannen" }, en: {
        voll: "Too much written while offline – not all of it reached the Mac",
        geleert: "The Mac was cleared in the meantime – what was written offline was not taken over",
        klasse: "What was written offline belonged to another class and was not taken over",
        spaeter: "What was written offline arrives as soon as its class is chosen again",
        ohne: "No connection to the Mac", anders: "The Mac shows a different version – press ⌘R there",
        schluessel: "The Mac has a new key – please scan it again there" }, fr: {
        voll: "Trop d’écrits hors connexion – tout n’est pas arrivé au Mac",
        geleert: "Le Mac a été vidé entre-temps – ce qui a été écrit hors connexion n’a pas été repris",
        klasse: "Ce qui a été écrit hors connexion appartenait à une autre classe et n’a pas été repris",
        spaeter: "Ce qui a été écrit hors connexion arrivera dès que sa classe sera de nouveau choisie",
        ohne: "Pas de connexion au Mac", anders: "Le Mac affiche une autre version – y appuyer sur ⌘R",
        schluessel: "Le Mac a une nouvelle clé – la scanner de nouveau" } };
    // Die Sprache des Decks; steht noch keine da, Deutsch.
    function satzFuer(k) { return (TEXTE[(document.documentElement.lang || "de").slice(0, 2)] || TEXTE.en)[k]; }
    /// Was das Pult ab typstage 0.6 kann: nach einem Abriss ohne Neuladen weitermachen
    /// (`wieder`) und in seinem Kopf selbst sagen, dass die Leitung fehlt (`leiste`).
    function pult() { return window.typstage && window.typstage.pult || {}; }
    function warte(s) {
      var d; try { d = JSON.parse(s); } catch (e) { return; }
      if (d.k == null || !/^(textbox|eintrag|tinte)$/.test(d.kanal)) return;
      if (d.kanal === "tinte") {
        // Einzelne Punkte nicht: Der fertige Strich trägt sie alle.
        d.punkte = (d.punkte || []).filter(function (p) { return p && /^(ende|radier|loesch|zurueck)$/.test(p.b); });
        if (!d.punkte.length) return;
        s = JSON.stringify(d);
      }
      // Ein Textfeld schickt bei jeder Taste seinen ganzen Text: Der letzte genügt. Ebenso
      // ein Eintrag (Lücke, Tafel, Werte), solange er dieselben Angaben ändert: Bei Werten
      // zählen dazu die Gruppe (`e`) und jedes Feld einzeln. Ein „+1“ (`plus`) ersetzt kein
      // anderes; die Nummer daran sagt der Bühne, welches sie schon hat.
      function angaben(w) {
        return Object.keys(w).map(function (k) {
          return w[k] && typeof w[k] === "object" ? k + "(" + Object.keys(w[k]).sort().join() + ")" : k; });
      }
      var feld = d.kanal === "textbox" ? d.name : d.kanal === "eintrag"
        ? [d.b, d.id, d.e || ""].concat(angaben(d.w || {}), d.w && d.w.plus ? "#" + d.n : []).join("/") : null;
      if (feld !== null) wartet = wartet.filter(function (w) {
        if (w.k !== d.k || w.feld !== feld || w.kanal !== d.kanal) return true;
        wartetGross -= w.s.length;
      });
      if (wartetGross + s.length > 1e6) { wartetVoll = true; return; }
      wartet.push({ t: Date.now(), k: d.k, ep: ep, s: s, feld: feld, kanal: d.kanal, n: d.n }); wartetGross += s.length;
    }
    function angekommen() {
      wartetVoll = false;
      wartet = wartet.filter(function (w) {
        if (w.spaet || Date.now() - w.t <= 3000) return true;
        wartetGross -= w.s.length;
      });
    }
    function verwirf() { wartet = []; wartetGross = 0; wartetVoll = false; }
    // Nachreichen. Danach holt sich das Pult den Stand der Bühne, ohne neu zu laden: Ein
    // angefangener Strich, ein offenes Feld und der Text darin bleiben. Ein älteres Deck
    // kann das nicht und lädt; erst danach, denn was beim Laden noch im Puffer steht,
    // ginge verloren.
    // `neue`: eine neue Bühne, der ein altes Deck seinen eigenen Stand anbietet.
    function reicheNach(k, jetzt, neue) {
      var kann = pult().wieder, bleibt = [], da = wartet, gab = da.length;
      var satz = wartetVoll ? satzFuer("voll") : "";
      if (neue && !kann) { verwirf(); return; }
      verwirf();
      da.forEach(function (w) {
        // Eine andere Klasse, oder dieselbe nach „Leeren“ und „Laden“: Dort käme zurück,
        // was weg sein soll. Was vor dem Abriss schon ankam, braucht keinen Hinweis.
        var fremd = k !== undefined && w.k !== k ? "klasse" : w.ep && jetzt && w.ep !== jetzt ? "geleert" : "";
        // Es gehört einer Klasse, die gerade nicht dran ist (oder der Mac fragt noch):
        // Es wartet, bis sie gewählt ist.
        if (fremd === "klasse" && kann && w.k !== "" && w.k !== "?") {
          if (!w.spaet && w.t > letzte) satz = satz || satzFuer("spaeter");
          w.spaet = 1; bleibt.push(w); wartetGross += w.s.length;
          return;
        }
        if (fremd) {
          // Einer neuen Bühne bietet das Pult selbst an, was es hat; nur Werte kennt es
          // nicht, bevor die Bühne sie bestätigt.
          if (w.t > letzte && (!neue || w.spaet || w.n)) satz = satz || satzFuer(fremd);
          return;
        }
        // Inzwischen hat vielleicht auch am Mac jemand in dieses Feld geschrieben: Mit `nach`
        // legt die Bühne den unterlegenen Text beiseite, statt ihn zu überschreiben.
        ws.send(w.feld === null || (w.t <= letzte && !w.spaet && !neue) ? w.s : w.s.slice(0, -1) + ',"nach":1}');
        // Ob es ankam, zeigt sich erst; bis dahin gilt es als eben gesendet.
        if (kann) { w.spaet = 0; w.t = Date.now(); bleibt.push(w); wartetGross += w.s.length; }
      });
      wartet = bleibt;
      try { var g = JSON.parse(sessionStorage.getItem("ts-wartet") || "null"); if (g && g.p === location.pathname) sessionStorage.removeItem("ts-wartet"); } catch (e) {}
      if (kann && !umziehen()) {
        if (satz) sage(satz);
        if (!neue) kann();
        return;
      }
      if (satz) { try { sessionStorage.setItem("ts-verloren", satz); } catch (e) {} }
      if (!gab) { neu(); return; }
      geht = Date.now();
      var bis = Date.now() + 2000;
      (function leer() {
        if (ws && ws.bufferedAmount > 0 && Date.now() < bis) setTimeout(leer, 50); else setTimeout(neu, 200);
      })();
    }
    // Vor jedem Laden: Was noch keinem gehört, überlebt es und wartet danach weiter.
    hub.sichere = function () {
      if (!wartet.length || !pult().wieder) return;
      try { sessionStorage.setItem("ts-wartet", JSON.stringify({ p: location.pathname, w: wartet })); }
      catch (e) { try { sessionStorage.setItem("ts-verloren", satzFuer("voll")); } catch (x) {} }
    };
    try {
      var frueher = JSON.parse(sessionStorage.getItem("ts-wartet") || "null");
      if (frueher && frueher.p === location.pathname) frueher.w.forEach(function (w) { w.spaet = 1; wartet.push(w); wartetGross += w.s.length; });
    } catch (e) {}
    // Kommt die Bitte mit dieser Nummer noch hinaus? Dann ist sie nicht verloren.
    hub.haelt = function (n) { return !ws || !drin || wartet.some(function (w) { return w.n === n; }); };
    // Von der iPad-App: Der Mac antwortet wieder, vielleicht unter einer neuen Adresse.
    // Erst holt die alte Seite dort nach, was fehlt, dann zieht sie um.
    var wirt = location.hostname, tor = \(port), zieht = null;
    function umziehen() { return !!zieht && !wartet.some(function (w) { return w.spaet; }); }
    hub.wecke = function (url, wstor) {
      var u = null; try { u = new URL(url); } catch (e) {}
      if (u && !drin && (u.hostname !== wirt || wstor && wstor !== tor)) {
        wirt = u.hostname; tor = wstor || tor;
        if (ws) trenne();
      }
      zieht = u && u.host !== location.host ? u.href : null;
      verbinde();
    };
    hub.send = function (s) { warte(s); if (ws && ws.readyState === 1) ws.send(s); };
    function melde(an) {
      // Für die iPad-App: sie zeigt den Stand der Verbindung in ihrer Leiste.
      try { window.dispatchEvent(new CustomEvent("tshub", { detail: { verbunden: an } })); } catch (e) {}
    }
    // Offen heißt noch nicht angenommen: Erst was der Server schickt, zeigt, dass er dieses
    // iPad kennt. Trennt er mehrmals gleich nach der Anmeldung, gilt der Schlüssel nicht mehr.
    var drin = false, abgewiesen = 0;
    function zeige(text) {
      if (!marke && document.body) {
        marke = document.createElement("div");
        marke.style.cssText = "position:fixed;top:10px;left:50%;transform:translateX(-50%);z-index:2147483647;" +
          "background:#c0392b;color:#fff;font:600 14px -apple-system,sans-serif;padding:6px 14px;" +
          "border-radius:999px;pointer-events:none;display:none";
        document.body.appendChild(marke);
      }
      if (!marke) return;
      if (text) marke.textContent = text;
      marke.style.display = text ? "block" : "none";
    }
    // Laden heißt immer: über den Einstieg, der auf das gerade offene Deck weiterleitet.
    // Das eigene neu zu laden wäre falsch, sobald am Mac ein anderes vorn ist – das alte
    // gibt es dort nicht mehr. Und bis die neue Seite da ist, wird nichts mehr befolgt:
    // Ein Schritt des neuen Decks bräche sonst den Wechsel dorthin ab. Kommt die Seite
    // nicht, gilt das nach zehn Sekunden oder mit einer neuen Leitung nicht mehr.
    function verlorenes() {
      var s = null;
      try { s = sessionStorage.getItem("ts-verloren"); sessionStorage.removeItem("ts-verloren"); } catch (e) {}
      if (s) sage(s);
    }
    function sage(s) {
      zeige(s);
      setTimeout(function () { if (marke && marke.textContent === s) zeige(""); }, 12000);
    }
    function neu(url) { geht = Date.now(); hub.sichere(); location.replace(url || zieht || "/\(token)/"); }
    // Der Server gibt immer den Stand der Bühne aus: einmal neu laden bringt dieses Pult
    // also auf ihn. Hilft das nicht, passt etwas am Mac nicht zusammen; dann der Hinweis.
    hub.stand = function (passt, anderer) {
      if (passt && fremd === false) return;
      if (passt) {
        if (fremd) zeige("");
        fremd = false;
        try { sessionStorage.removeItem("ts-stand"); } catch (e) {}
        verlorenes();
        return;
      }
      if (fremd) return;
      fremd = true;
      var schon = anderer;
      try { schon = sessionStorage.getItem("ts-stand"); sessionStorage.setItem("ts-stand", anderer); } catch (e) {}
      if (schon === anderer) zeige(satzFuer("anders")); else neu();
    };
    function weg_() {
      if (!wegSeit) { wegSeit = Date.now(); letzte = zuletzt; }
      drin = false;
      melde(false); setTimeout(verbinde, 1000);
    }
    function verbinde() {
      if (ws) return;
      versuch = Date.now();
      ws = new WebSocket("ws://" + wirt + ":" + tor + "/");
      ws.onopen = function () {
        // War die Leitung schon einmal offen, hat dieses Pult vielleicht etwas verpasst
        // (Folie, Tinte, Textfelder). Das entscheidet die erste Begrüßung der Bühne.
        pruefen = schonDa;
        geht = 0; fremd = null; drin = false;
        versuch = Date.now();
        ws.send(JSON.stringify({ hub: "auth", token: "\(token)" }));
        // Schon geschrieben, bevor die erste Leitung stand.
        if (!pruefen) wartet.forEach(function (w) { if (!w.spaet) ws.send(w.s); });
      };
      ws.onmessage = function (e) {
        zuletzt = Date.now();
        if (!drin) { drin = schonDa = true; abgewiesen = 0; wegSeit = 0; zeige(""); melde(true); }
        if (zuletzt - geht < 10000) return;
        var d; try { d = JSON.parse(e.data); } catch (x) { return; }
        if (d && d.hub === "navigate") { neu(d.url); return; }
        if (d && d.sitzung != null) {
          // Dieselbe Bühne wie vorher: Das Pult übernimmt ihren Stand; sonst schickte der
          // nächste Tipp den Beamer auf die alte Folie zurück. Eine neue Bühne (Mac-App neu
          // gestartet) bekommt dagegen den Stand dieses Pults, oder sie fragt erst nach der
          // Klasse; bis dahin wartet, was ihr fehlt.
          var kl = d.kl || {}, neue = d.sitzung !== sitzung;
          if (kl.z !== "laedt") {
            if (pruefen || wartet.some(function (w) { return w.spaet && w.k === kl.k; })) {
              var lud = pruefen && !neue && !pult().wieder;
              reicheNach(d.kl ? kl.k : undefined, kl.ep, neue && pruefen);
              if (lud || umziehen()) return;
            }
            pruefen = false;
            sitzung = d.sitzung;
            ep = kl.ep || null;
            angekommen();
          }
        }
        hub.recv(d);
      };
      var offen = false;
      ws.addEventListener("open", function () { offen = true; });
      ws.onclose = function () { ws = null; if (offen && !drin) abgewiesen++; weg_(); };
    }
    // Eine tote Leitung (Mac schläft, WLAN gewechselt) meldet sich nicht von selbst.
    // Die Bühne antwortet jede Sekunde auf das `hallo` des Pults; bleibt das aus, zu.
    // Ebenso ein Aufbau, der hängt (Pakete verworfen statt abgelehnt): der Browser
    // wartete sonst über eine Minute, ohne sich zu melden.
    setInterval(function () {
      var jetzt = Date.now();
      // Nach Zeit und nicht nach Fehlversuchen: ein hängender Versuch zählt nie hoch.
      // Ein Pult mit eigener Leiste sagt selbst, dass die Leitung fehlt; nicht zweimal.
      if (wegSeit && jetzt - wegSeit > 2000) zeige(abgewiesen > 2 ? satzFuer("schluessel") : pult().leiste ? "" : satzFuer("ohne"));
      if (ws && jetzt - (ws.readyState === 1 && drin ? zuletzt : versuch) > 4000) { trenne(); weg_(); }
    }, 1000);
    function trenne() {
      // Der Abbau einer toten Leitung dauert; nicht darauf warten.
      var alt = ws; ws = null;
      alt.onclose = null; alt.onmessage = null; alt.onopen = null;
      try { alt.close(); } catch (x) {}
    }
    verbinde();
    """
}

// MARK: - Server

/// Wer die Nachrichten der iPads bekommt: die gerade laufende Präsentation.
protocol RemoteHost: AnyObject {
    var remoteFileURL: URL { get }
    /// Der Stand des Decks, den die Bühne gerade zeigt. Nicht die Datei: die kann
    /// inzwischen neu exportiert sein, und dann passte das iPad nicht mehr zur Bühne.
    var remoteHTML: Data? { get }
    func remoteIncoming(_ n: HubNachricht)
}

final class RemoteServer {
    static let preferredPort: UInt16 = 8137
    /// Was neben dem Deck ausgeliefert wird: Bilder, Video, Ton, Schriften, Skripte, Daten.
    static let erlaubt: Set<String> = ["png", "jpg", "jpeg", "gif", "webp", "avif", "svg", "ico",
        "mp4", "m4v", "mov", "webm", "mp3", "m4a", "aac", "wav", "ogg", "oga", "opus", "vtt",
        "woff", "woff2", "ttf", "otf", "css", "js", "mjs", "json", "wasm", "ggb", "glb", "gltf", "pdf"]

    /// Davon nur, was das Deck selbst nennt: So heißt auch, was nur zufällig daneben liegt,
    /// etwa eine `loesung.pdf`.
    static let nurGenannt: Set<String> = ["json", "csv", "pdf"]
    /// Was `encodeURIComponent` stehen lässt (`.alphanumerics` hieße auch: Umlaute).
    private static let unkodiert = CharacterSet(charactersIn:
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")
    /// Mehr nimmt der Server nicht an: offene HTTP-Verbindungen, WebSockets vor der Anmeldung.
    static let httpHoechstens = 64, fremdeHoechstens = 8
    /// Bis dahin muss eine Anfrage oder Anmeldung vollständig sein, in Sekunden.
    static let anmeldefrist = 5.0

    private(set) var token: String
    /// Öffentliche Kennung für Bonjour: damit findet die iPad-App diesen Mac wieder,
    /// wenn sich seine IP geändert hat. Kein Geheimnis – das ist der Token.
    let instanceID: String
    private var http: NWListener?
    private var ws: NWListener?
    private(set) var httpPort: UInt16 = 0
    private(set) var wsPort: UInt16 = 0
    private var clients: [ObjectIdentifier: (conn: NWConnection, authed: Bool)] = [:]
    /// Offene HTTP-Verbindungen; `gelesen`, sobald die Anfrage vollständig ist.
    private var anfragen: [ObjectIdentifier: (conn: NWConnection, gelesen: Bool)] = [:]
    weak var host: RemoteHost? { didSet { if oldValue !== host { navigateAll() } } }
    var onChange: (() -> Void)?
    var running: Bool { http != nil }

    var connectedCount: Int { clients.values.filter { $0.authed }.count }

    init() {
        let d = UserDefaults.standard
        if let t = d.string(forKey: "remoteToken"), !t.isEmpty { token = t } else {
            token = Self.frischerSchluessel()
            d.set(token, forKey: "remoteToken")
        }
        if let i = d.string(forKey: "remoteID"), !i.isEmpty { instanceID = i } else {
            instanceID = UUID().uuidString.prefix(8).lowercased()
            d.set(instanceID, forKey: "remoteID")
        }
    }

    private static func frischerSchluessel() -> String {
        let chars = Array("abcdefghjkmnpqrstuvwxyz23456789")
        return String((0..<10).map { _ in chars.randomElement()! })
    }

    /// Sperrt alle bisher gekoppelten iPads aus, auch die gerade verbundenen.
    func neuerSchluessel() {
        token = Self.frischerSchluessel()
        UserDefaults.standard.set(token, forKey: "remoteToken")
        clients.values.forEach { $0.conn.cancel() }
        clients.removeAll()
        anfragen.values.forEach { $0.conn.cancel() }
        onChange?()
    }

    static var macName: String { Host.current().localizedName ?? "Mac" }

    /// Eingeschaltet bleibt eingeschaltet, auch über einen Neustart: dann findet
    /// ein Lesezeichen auf dem iPad den Mac, ohne dass jemand erst das Menü öffnet.
    static var wasOn: Bool { UserDefaults.standard.bool(forKey: "remoteOn") }

    func start() {
        UserDefaults.standard.set(true, forKey: "remoteOn")
        guard http == nil else { return }
        listen(port: Self.preferredPort, websocket: false)
        listen(port: Self.preferredPort + 1, websocket: true)
    }

    func stop() {
        UserDefaults.standard.set(false, forKey: "remoteOn")
        http?.cancel(); ws?.cancel(); http = nil; ws = nil
        clients.values.forEach { $0.conn.cancel() }
        clients.removeAll()
        httpPort = 0; wsPort = 0
        onChange?()
    }

    /// Startet einen Listener. Erst auf dem festen Port (dann bleibt die Adresse
    /// auf dem iPad gleich); ist der belegt, scheitert erst `start` – dann noch
    /// einmal auf irgendeinem freien.
    private func listen(port: UInt16?, websocket: Bool) {
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        if websocket {
            let o = NWProtocolWebSocket.Options()
            o.autoReplyPing = true
            o.maximumMessageSize = 4 * 1024 * 1024
            params.defaultProtocolStack.applicationProtocols.insert(o, at: 0)
        }
        let fest = port.flatMap { NWEndpoint.Port(rawValue: $0) }
        let made = fest.map { try? NWListener(using: params, on: $0) } ?? (try? NWListener(using: params))
        guard let l = made ?? (try? NWListener(using: params)) else { return }
        if websocket { ws = l } else {
            http = l
            // Bonjour: nur die Kennung und der Name, nie der Token.
            l.service = NWListener.Service(name: Self.macName, type: "_typstage._tcp", domain: nil,
                                           txtRecord: NWTXTRecord(["id": instanceID]))
        }
        l.stateUpdateHandler = { [weak self, weak l] st in
            guard let self, let l else { return }
            switch st {
            case .ready:
                let p = l.port?.rawValue ?? 0
                if websocket { self.wsPort = p } else { self.httpPort = p }
                self.onChange?()
            case .failed:
                l.cancel()
                // Nur wenn dieser Listener noch der aktuelle ist (nicht nach stop()).
                let aktuell = websocket ? self.ws === l : self.http === l
                guard aktuell else { return }
                if websocket { self.ws = nil } else { self.http = nil }
                if port != nil { self.listen(port: nil, websocket: websocket) }
                else { self.onChange?() }
            default: break
            }
        }
        l.newConnectionHandler = { [weak self] c in
            guard let self else { return }
            if websocket { self.acceptWS(c) } else { self.acceptHTTP(c) }
        }
        l.start(queue: .main)
    }

    // MARK: Adresse

    /// Die Adresse für die Fernbedienung: dieselbe, die auch die Schülergeräte bekommen.
    static func lanAddress() -> String? { lanAdressen().first }

    static func bonjourName() -> String? {
        guard let n = SCDynamicStoreCopyLocalHostName(nil) as String? else { return nil }
        return n + ".local"
    }

    func entryURL(host h: String? = RemoteServer.lanAddress()) -> String? {
        guard let h, httpPort != 0 else { return nil }
        return "http://\(h):\(httpPort)/\(token)/"
    }

    // MARK: WebSocket

    private func acceptWS(_ c: NWConnection) {
        let id = ObjectIdentifier(c)
        guard clients.values.filter({ !$0.authed }).count < Self.fremdeHoechstens else { return c.cancel() }
        clients[id] = (c, false)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.anmeldefrist) { [weak self, weak c] in
            guard let c, let e = self?.clients[id], e.conn === c, !e.authed else { return }
            c.cancel()
        }
        c.stateUpdateHandler = { [weak self, weak c] st in
            switch st {
            case .failed, .cancelled:
                if case .failed = st { c?.cancel() }
                self?.clients[id] = nil
                self?.onChange?()
            default: break
            }
        }
        c.start(queue: .main)
        receiveWS(c)
    }

    private func receiveWS(_ c: NWConnection) {
        c.receiveMessage { [weak self] data, _, _, err in
            guard let self else { return }
            // Ohne Inhalt hat die Gegenseite geschlossen. Weiterzulesen liefe im Kreis.
            guard err == nil, data != nil else { c.cancel(); return }
            // Vor der Anmeldung nur ein kurzer Gruß.
            if (data?.count ?? 0) > 4096, self.clients[ObjectIdentifier(c)]?.authed != true { c.cancel(); return }
            if let data, let s = String(data: data, encoding: .utf8) { self.handleWS(s, from: c) }
            self.receiveWS(c)
        }
    }

    private func handleWS(_ s: String, from c: NWConnection) {
        let id = ObjectIdentifier(c)
        guard let entry = clients[id] else { return }
        if !entry.authed {
            if let d = s.data(using: .utf8),
               let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
               o["hub"] as? String == "auth", o["token"] as? String == token {
                clients[id] = (c, true)
                sende("{\"hub\":\"da\"}", an: c)
                onChange?()
            } else { c.cancel() }
            return
        }
        guard let n = HubNachricht(s, ausDemNetz: true) else { return }
        host?.remoteIncoming(n)
        // Seitenwechsel, Tinte, Textfelder auch an die anderen iPads.
        if speakerRelayKinds.contains(n.kanal) { broadcast(n.json, except: c) }
    }

    func broadcast(_ s: String, except: NWConnection? = nil) {
        for (_, e) in clients where e.authed && e.conn !== except { sende(s, an: e.conn) }
    }

    private func sende(_ s: String, an c: NWConnection) {
        let meta = NWProtocolWebSocket.Metadata(opcode: .text)
        c.send(content: Data(s.utf8), contentContext: .init(identifier: "ts", metadata: [meta]), isComplete: true,
               completion: .contentProcessed { _ in })
    }

    /// Alle iPads auf den Einstieg schicken: der leitet aufs aktuelle Deck weiter.
    func navigateAll() {
        broadcast("{\"hub\":\"navigate\",\"url\":\"/\(token)/\"}")
    }

    // MARK: HTTP

    private func acceptHTTP(_ c: NWConnection) {
        let id = ObjectIdentifier(c)
        guard anfragen.count < Self.httpHoechstens else { return c.cancel() }
        anfragen[id] = (c, false)
        c.stateUpdateHandler = { [weak self, weak c] st in
            switch st {
            case .failed: c?.cancel(); self?.anfragen[id] = nil
            case .cancelled: self?.anfragen[id] = nil
            default: break
            }
        }
        // Wer seine Anfrage nicht zu Ende bringt, hält keinen Platz besetzt.
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.anmeldefrist) { [weak self, weak c] in
            guard let c, let e = self?.anfragen[id], e.conn === c, !e.gelesen else { return }
            c.cancel()
        }
        c.start(queue: .main)
        readRequest(c, buffer: Data())
    }

    private func readRequest(_ c: NWConnection, buffer: Data) {
        c.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, done, err in
            guard let self else { return }
            var buf = buffer
            if let data { buf.append(data) }
            if let end = buf.range(of: Data("\r\n\r\n".utf8)) {
                let head = String(decoding: buf[..<end.lowerBound], as: UTF8.self)
                self.anfragen[ObjectIdentifier(c)]?.gelesen = true
                self.respond(c, head: head)
            } else if err != nil || done || buf.count > 65536 {
                c.cancel()
            } else {
                self.readRequest(c, buffer: buf)
            }
        }
    }

    private func respond(_ c: NWConnection, head: String) {
        let lines = head.components(separatedBy: "\r\n")
        let parts = lines.first?.split(separator: " ") ?? []
        guard parts.count >= 2, parts[0] == "GET" || parts[0] == "HEAD" else {
            return send(c, status: "405 Method Not Allowed", type: "text/plain", body: Data("405".utf8))
        }
        let headOnly = parts[0] == "HEAD"
        var range: String?
        var isApp = false
        for l in lines.dropFirst() {
            let low = l.lowercased()
            if low.hasPrefix("range:") { range = l.dropFirst(6).trimmingCharacters(in: .whitespaces) }
            // Die iPad-App hat eigene Knöpfe; die schwebenden Web-Knöpfe gibt es nur für Safari.
            if low.hasPrefix("user-agent:"), low.contains("typstageremote/") { isApp = true }
        }
        var path = String(parts[1])
        if let q = path.firstIndex(of: "?") { path = String(path[..<q]) }
        let comps = path.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        guard comps.first == token else {
            return send(c, status: "404 Not Found", type: "text/plain", body: Data("Nicht gefunden".utf8))
        }
        if comps.count == 2, comps[1] == "hub.json" {
            var o: [String: Any] = ["id": instanceID, "name": Self.macName, "ws": wsPort]
            if let h = host { o["deck"] = h.remoteFileURL.deletingPathExtension().lastPathComponent }
            let body = (try? JSONSerialization.data(withJSONObject: o)) ?? Data("{}".utf8)
            return send(c, status: "200 OK", type: "application/json", body: body,
                        extra: ["Cache-Control: no-store"])
        }
        guard let host else {
            return send(c, status: "200 OK", type: "text/html; charset=utf-8", body: Data(waitingPage.utf8))
        }
        let deck = host.remoteFileURL
        let dir = deck.deletingLastPathComponent().resolvingSymlinksInPath()
        if comps.count == 1 {
            let name = deck.lastPathComponent.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ""
            return send(c, status: "302 Found", type: "text/plain", body: Data(),
                        extra: ["Location: /\(token)/\(name)#speaker"])
        }
        let rel = comps.dropFirst().map { $0.removingPercentEncoding ?? $0 }.joined(separator: "/")
        let file = dir.appendingPathComponent(rel).resolvingSymlinksInPath()
        let istDeck = file.path == deck.resolvingSymlinksInPath().path
        // Neben dem Deck nur, was eine Folie einbinden kann – nicht den ganzen Ordner.
        guard istDeck || file.path.hasPrefix(dir.path + "/")
              && Self.erlaubt.contains(file.pathExtension.lowercased())
              // Punktdateien nicht; wie der Ordner des Decks selbst heißt, ist egal.
              && !file.path.dropFirst(dir.path.count).split(separator: "/").contains(where: { $0.hasPrefix(".") })
              // Was die Klassen geschrieben haben, bleibt auf dem Mac.
              && !(rel + file.path.dropFirst(dir.path.count)).split(separator: "/").contains(where: { $0.lowercased().hasSuffix(".klassen") })
              && (!Self.nurGenannt.contains(file.pathExtension.lowercased()) || genannt(file.lastPathComponent, in: host.remoteHTML)
                  // Eine Verknüpfung heißt im Deck anders als die Datei dahinter.
                  || genannt((rel as NSString).lastPathComponent, in: host.remoteHTML))
              && FileManager.default.isReadableFile(atPath: file.path) else {
            return send(c, status: "404 Not Found", type: "text/plain", body: Data("Nicht gefunden".utf8))
        }
        if istDeck {
            guard let html = host.remoteHTML.flatMap({ String(data: $0, encoding: .utf8) }) else {
                return send(c, status: "500 Internal Server Error", type: "text/plain", body: Data())
            }
            let body = Data(inject(into: html, controls: !isApp).utf8)
            return send(c, status: "200 OK", type: "text/html; charset=utf-8",
                        body: headOnly ? Data() : body, extra: ["Cache-Control: no-store"],
                        length: body.count)
        }
        serveFile(c, file: file, range: range, headOnly: headOnly)
    }

    /// Steht der Dateiname im Deck, so wie er heißt oder prozentkodiert? Als Ende eines
    /// längeren Namens zählt er nicht: `aufgabe-loesung.pdf` gibt `loesung.pdf` nicht frei.
    private func genannt(_ name: String, in html: Data?) -> Bool {
        guard let html else { return false }
        var formen = Set<Data>()
        for n in [name.precomposedStringWithCanonicalMapping, name.decomposedStringWithCanonicalMapping] {
            for f in [n, n.replacingOccurrences(of: "&", with: "&amp;"),
                      n.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
                      n.addingPercentEncoding(withAllowedCharacters: Self.unkodiert)] {
                if let f { formen.insert(Data(f.utf8)) }
            }
        }
        let teil = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.".utf8)
        return formen.contains { f in
            var ab = html.startIndex
            while let r = html.range(of: f, in: ab..<html.endIndex) {
                if r.lowerBound == html.startIndex { return true }
                let davor = html[r.lowerBound - 1]
                if davor < 0x80, !teil.contains(davor) { return true }
                ab = r.upperBound
            }
            return false
        }
    }

    private func inject(into html: String, controls: Bool) -> String {
        let script = "<meta name=\"apple-mobile-web-app-capable\" content=\"yes\">"
            + "<meta name=\"mobile-web-app-capable\" content=\"yes\">"
            + "<script>" + hubShim(transport: webSocketTransport(port: wsPort, token: token))
            + "</script>" + (controls ? "<script>" + remoteControls + "</script>" : "")
        if let r = html.range(of: "<head", options: .caseInsensitive),
           let close = html[r.upperBound...].firstIndex(of: ">") {
            var s = html
            s.insert(contentsOf: script, at: s.index(after: close))
            return s
        }
        if let r = html.range(of: "<script", options: .caseInsensitive) {
            var s = html
            s.insert(contentsOf: script, at: r.lowerBound)
            return s
        }
        return script + html
    }

    private func serveFile(_ c: NWConnection, file: URL, range: String?, headOnly: Bool) {
        guard let fh = try? FileHandle(forReadingFrom: file),
              let size = (try? FileManager.default.attributesOfItem(atPath: file.path)[.size]) as? Int
        else { return send(c, status: "404 Not Found", type: "text/plain", body: Data()) }
        let type = mimeType(file.pathExtension)
        // Safari spielt Videos nur mit Range-Anfragen ab.
        if let range, range.hasPrefix("bytes="), size > 0 {
            let spec = range.dropFirst(6).split(separator: ",").first.map(String.init) ?? ""
            let ab = spec.split(separator: "-", omittingEmptySubsequences: false).map(String.init)
            var a = 0, b = size - 1
            if ab.count == 2 {
                if ab[0].isEmpty, let n = Int(ab[1]) { a = max(0, size - n) }
                else {
                    a = Int(ab[0]) ?? 0
                    if let e = Int(ab[1]) { b = min(e, size - 1) }
                    // Erst vergleichen, dann rechnen: `a` kommt von außen und darf nicht überlaufen.
                    else if a < size { b = min(size - 1, a + 8 * 1024 * 1024 - 1) }
                }
            }
            guard a <= b, a < size else {
                return send(c, status: "416 Range Not Satisfiable", type: type, body: Data(),
                            extra: ["Content-Range: bytes */\(size)"])
            }
            return stream(c, fh, from: a, count: b - a + 1, headOnly: headOnly, head: kopf(
                "206 Partial Content", type, b - a + 1,
                ["Content-Range: bytes \(a)-\(b)/\(size)", "Accept-Ranges: bytes"]))
        }
        stream(c, fh, from: 0, count: size, headOnly: headOnly,
               head: kopf("200 OK", type, size, ["Accept-Ranges: bytes"]))
    }

    /// Hier werden Dateien gelesen, nicht auf dem Hauptthread: ein großes Video hielt
    /// sonst das Pult an.
    private let lesen = DispatchQueue(label: "typstage.dateien", qos: .userInitiated,
                                      attributes: .concurrent)

    /// Schickt einen Ausschnitt der Datei in Stücken. Das nächste wird erst gelesen,
    /// wenn das vorige abgenommen ist; im Speicher liegt also immer nur eines.
    private func stream(_ c: NWConnection, _ fh: FileHandle, from: Int, count: Int,
                        headOnly: Bool, head: Data) {
        let stueck = 512 * 1024
        func ende() { try? fh.close(); c.cancel() }
        func weiter(_ rest: Int, _ davor: Data) {
            lesen.async {
                autoreleasepool {
                    var out = davor
                    if rest > 0 {
                        // Ist die Datei inzwischen kürzer, stimmt die angekündigte Länge
                        // nicht mehr: abbrechen, dann merkt es der Empfänger.
                        guard let d = try? fh.read(upToCount: min(stueck, rest)), !d.isEmpty
                        else { return ende() }
                        out.append(d)
                    }
                    let bleibt = rest - (out.count - davor.count)
                    c.send(content: out, isComplete: bleibt <= 0, completion: .contentProcessed { err in
                        if err != nil || bleibt <= 0 { ende() } else { weiter(bleibt, Data()) }
                    })
                }
            }
        }
        try? fh.seek(toOffset: UInt64(from))
        weiter(headOnly ? 0 : count, head)
    }

    private func kopf(_ status: String, _ type: String, _ length: Int, _ extra: [String]) -> Data {
        var h = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(length)\r\n"
        h += "Connection: close\r\n"
        for e in extra { h += e + "\r\n" }
        return Data((h + "\r\n").utf8)
    }

    private func send(_ c: NWConnection, status: String, type: String, body: Data,
                      extra: [String] = [], length: Int? = nil) {
        var out = kopf(status, type, length ?? body.count, extra)
        out.append(body)
        c.send(content: out, isComplete: true, completion: .contentProcessed { _ in c.cancel() })
    }

    private var waitingPage: String {
        """
        <!DOCTYPE html><html lang="de"><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="apple-mobile-web-app-capable" content="yes">
        <meta http-equiv="refresh" content="2"><title>Typstage</title>
        <style>body{margin:0;height:100vh;display:grid;place-items:center;background:#1a2430;
        color:#c9d1db;font:500 20px -apple-system,sans-serif;text-align:center}
        b{display:block;color:#eb5e28;font-size:28px;margin-bottom:8px}</style></head>
        <body><div><b>Typstage</b>Auf dem Mac ist keine Präsentation geöffnet.<br>
        Diese Seite verbindet sich von selbst.</div></body></html>
        """
    }
}

/// Eine Nachricht der Weiche, geprüft und neu serialisiert. Jeder Weg in die App
/// führt hier hindurch, der WebSocket wie der Script-Message-Handler: der Text landet
/// in `evaluateJavaScript` und darf dort kein Skript sein.
struct HubNachricht {
    let kanal: String
    let json: String

    /// `mac` sagt, dass die Bitte vom Mac kommt; dann dürfen dort Fenster aufgehen. Aus dem
    /// Netz stimmt das nie, auch wenn das Pult dort auf einem Laptop läuft.
    init?(_ s: String, ausDemNetz: Bool = false) {
        guard var o = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any],
              (o["typstage"] as? NSNumber)?.intValue == 1, let k = o["kanal"] as? String
        else { return nil }
        if ausDemNetz { o["mac"] = nil }
        guard let rein = try? JSONSerialization.data(withJSONObject: o) else { return nil }
        kanal = k
        json = String(decoding: rein, as: UTF8.self)
    }
}

func mimeType(_ ext: String) -> String {
    switch ext.lowercased() {
    case "html", "htm": return "text/html; charset=utf-8"
    case "js", "mjs": return "text/javascript; charset=utf-8"
    case "css": return "text/css; charset=utf-8"
    case "json": return "application/json"
    case "svg": return "image/svg+xml"
    case "png": return "image/png"
    case "jpg", "jpeg": return "image/jpeg"
    case "gif": return "image/gif"
    case "webp": return "image/webp"
    case "avif": return "image/avif"
    case "mp4", "m4v": return "video/mp4"
    case "mov": return "video/quicktime"
    case "webm": return "video/webm"
    case "mp3": return "audio/mpeg"
    case "m4a": return "audio/mp4"
    case "wav": return "audio/wav"
    case "ogg": return "audio/ogg"
    case "vtt": return "text/vtt"
    case "pdf": return "application/pdf"
    case "woff": return "font/woff"
    case "woff2": return "font/woff2"
    case "ttf": return "font/ttf"
    case "otf": return "font/otf"
    case "ggb": return "application/vnd.geogebra.file"
    default: return "application/octet-stream"
    }
}

func qrCode(_ text: String, size: CGFloat) -> NSImage? {
    guard let f = CIFilter(name: "CIQRCodeGenerator") else { return nil }
    f.setValue(Data(text.utf8), forKey: "inputMessage")
    f.setValue("M", forKey: "inputCorrectionLevel")
    guard let out = f.outputImage else { return nil }
    let scale = size / out.extent.width * 2   // @2x
    let img = out.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    let rep = NSCIImageRep(ciImage: img)
    let ns = NSImage(size: NSSize(width: size, height: size))
    ns.addRepresentation(rep)
    return ns
}
