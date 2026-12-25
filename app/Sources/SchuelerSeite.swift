// Die Eingabeseite der Schülergeräte. Nicht hier ändern: Quelle ist pruefung/seite.html,
// daraus macht `node pruefung/seite-bauen.mjs` diese Datei.
let schuelerSeite = #"""
<!doctype html>
<html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="format-detection" content="telephone=no"><meta name="color-scheme" content="light dark">
<title>Werte abgeben</title><style>
/* Farben und Rundungen nach GESTALTUNG.md; --kn ist ein Knopf auf dem Grund. */
:root{--g:#ececee;--k:#fbfbfc;--k3:#e4e4e6;--kn:#fbfbfc;--t:#17171a;--s:#38383b;--l:#535357;--r:#c4c4c8;--o:#7d4b00;--ot:#fff;--rf:8px;--rk:6px;--taste:64px}
@media (prefers-color-scheme:dark){:root{--g:#0f0f10;--k:#1d1d1f;--k3:#38383b;--kn:#38383b;--t:#f5f5f7;--s:#d1d1d6;--l:#aeaeb2;--r:#48484b;--o:#deb067;--ot:#1c1508}}
*{box-sizing:border-box}[hidden]{display:none!important}
html{-webkit-text-size-adjust:100%;height:100%;background:var(--g)}
body{margin:0;height:100vh;height:100dvh;overflow:hidden;display:grid;grid-template:auto minmax(0,1fr) auto/minmax(0,1fr);
 font:400 20px/1.35 -apple-system,system-ui,"Helvetica Neue",Helvetica,Arial,sans-serif;font-variant-numeric:tabular-nums;color:var(--t);background:var(--g);touch-action:manipulation;-webkit-tap-highlight-color:transparent}
/* Die Statuszeile hat immer ihren Platz, schmal fuer zwei Zeilen: Sonst rutschen die Felder unter dem Finger weg. */
#lage{min-height:calc(52px + env(safe-area-inset-top));padding:calc(12px + env(safe-area-inset-top)) 16px 12px;text-align:center;font-weight:600}
@media (max-width:739px){#lage{min-height:calc(58px + env(safe-area-inset-top));padding:calc(6px + env(safe-area-inset-top)) 12px 6px;font-size:17px;display:grid;align-content:center}}
#lage[data-art=wart]{background:var(--k3)}#lage[data-art=gut]{background:var(--t);color:var(--g)}#lage[data-art=weg]{background:var(--o);color:var(--ot)}
main{overflow-y:auto;-webkit-overflow-scrolling:touch;scroll-padding:12px 0 112px;padding:16px calc(16px + env(safe-area-inset-right)) calc(16px + env(safe-area-inset-bottom)) calc(16px + env(safe-area-inset-left))}
main>div{max-width:720px;margin:0 auto}
h1{font-size:26px;line-height:1.2;font-weight:600;margin:0 0 4px;overflow-wrap:anywhere}h1:focus{outline:none}p{margin:0 0 14px}
button,input{font:inherit;color:inherit;border-radius:var(--rk);-webkit-appearance:none;appearance:none}
button{min-height:64px;padding:8px 14px;border:0;background:var(--kn);cursor:pointer;-webkit-user-select:none;user-select:none}
button:active{opacity:.55}button[aria-disabled=true]{opacity:.4}
:focus-visible{outline:3px solid var(--t);outline-offset:2px}
.haupt{display:block;width:100%;background:var(--t);color:var(--g);font-weight:600;font-size:22px}
.neben{display:block;width:100%;margin-top:12px}
.kopf{display:flex;flex-wrap:wrap;gap:4px 16px;align-items:center;justify-content:space-between;margin-bottom:8px}
.kopf>div{flex:1 1 200px;min-width:0}.kopf p{margin:0;font-weight:600}.kopf button{min-height:48px;font-size:17px}
.kacheln{display:grid;grid-template-columns:repeat(auto-fill,minmax(140px,1fr));gap:10px}
.kacheln button{min-height:84px;font-weight:600;overflow-wrap:anywhere}.kacheln small{display:block;font-weight:400;font-size:15px;color:var(--l)}
.kacheln [data-weg]{background:none;box-shadow:inset 0 0 0 1.5px var(--r)}
.feld{display:grid;grid-template-columns:minmax(0,1fr) 150px;gap:4px 12px;align-items:center;padding:4px 0;border-bottom:1px solid var(--r)}
.feld label{overflow-wrap:anywhere}
input{height:60px;width:100%;border:1.5px solid var(--l);background:var(--k);padding:0 12px;text-align:right;font-size:26px}
input:focus{outline:3px solid var(--t);outline-offset:1px}
.feld.falsch input{border:3px solid var(--o)}.hinweis{grid-column:1/-1;color:var(--o);font-weight:600;font-size:18px}.hinweis:empty{display:none}
.viele{display:grid;grid-template-columns:1fr;column-gap:28px}
.fuss{position:sticky;bottom:-16px;background:var(--g);padding:12px 0;margin-top:4px}.fuss .hinweis{margin:0 0 10px;white-space:pre-line}
h2{font-size:18px;font-weight:600;margin:20px 0 6px}ol{list-style:none;margin:0;padding:0;border-top:1px solid var(--r)}
li{border-bottom:1px solid var(--r)}li button{display:flex;gap:12px;width:100%;min-height:52px;align-items:center;text-align:left;background:none}
li button span:nth-child(2){flex:1;min-width:0;overflow-wrap:anywhere}li [aria-current=true] span{font-weight:600}li button span:first-child,li button span:last-child{color:var(--l)}
#code{height:76px;font-size:34px;letter-spacing:.16em;text-align:center;margin:8px 0 14px;text-transform:uppercase}
#tasten{background:var(--k);padding:10px 10px calc(10px + env(safe-area-inset-bottom));display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px;justify-content:center}
#tasten button{height:var(--taste);min-height:44px;padding:0;font-size:28px;background:var(--k3)}#tasten .breit{grid-column:span 2}
@media (min-width:740px){#tasten{grid-template-columns:repeat(4,170px)}.viele{grid-template-columns:1fr 1fr}.viele .feld{grid-template-columns:minmax(0,1fr) 116px}}
@media (max-height:700px) and (max-width:739px){:root{--taste:52px}.fuss{position:static}main{scroll-padding-bottom:12px}}
/* Quer liegen Felder und Zahlenfeld nebeneinander, auch auf einem niedrigen Telefon. */
@media (orientation:landscape) and (min-width:900px),(orientation:landscape) and (max-height:560px){
 body.mit{grid-template:auto minmax(0,1fr)/minmax(0,1fr) 372px}body.mit #lage{grid-column:1/-1}
 body.mit #tasten{align-content:end;grid-template-columns:repeat(4,minmax(0,1fr));padding-right:calc(10px + env(safe-area-inset-right))}
 body.mit main{padding-top:10px}}
@media (orientation:landscape) and (max-height:560px){:root{--taste:clamp(44px,calc((100vh - 106px)/4),64px)}body.mit{grid-template-columns:minmax(0,1fr) 46%}.fuss{position:static}main{scroll-padding-bottom:12px}}
@media (max-width:480px){.feld{grid-template-columns:minmax(0,1fr) 126px}}
</style></head><body>
<div id="lage" role="status" aria-live="polite"></div><main><div id="m"></div></main><div id="tasten" hidden></div>
<script>(function(){"use strict";
/*WOERTER*/
var W={
de:{titel:"Werte abgeben",code:"Code vom Beamer",sechs:"Der Code hat 6 Zeichen",keincode:"Diesen Code gibt es gerade nicht",los:"Weiter",moment:"Einen Moment …",
 welche:"Welche Gruppe seid ihr?",g:"Gruppe {}",hat:"hat schon ein iPad",nichthier:"geht hier nicht",eigen:"dieses iPad",fertig:"abgegeben",wechsel:"Andere Gruppe",
 seid:"{} hat schon ein iPad. Seid ihr {}?",ja:"Ja, hier weitermachen",nein:"Nein, zurück",
 senden:"Abgeben",neu:"Änderung abgeben",trotz:"Stimmt so, abgeben",weiter:"iPad weitergeben: andere Gruppe",
 unter:"Wird gesendet …",an:"Angekommen",anders:"Geändert, noch nicht abgegeben",nochmal:"Bitte noch einmal abgeben",
 netz:"Keine Verbindung",gemerkt:"Keine Verbindung – eure Werte sind gemerkt",kurz:"Keine Verbindung, Werte gemerkt",vorn:"Neuer Code vorn? Bitte neu scannen.",neuer:"Steht vorn ein neuer Code? Bitte neu scannen.",verloren:"Eure letzten Werte sind vielleicht nicht angekommen. Bitte vorn melden.",
 zu:"Geschlossen",zusatz:"Die Sammlung ist geschlossen. Schaut nach vorn.",eingeben:"Neuen Code eingeben",
 zahl:"Bitte eine Zahl",ganz:"Bitte eine ganze Zahl",klein:"Mindestens {}",gross:"Höchstens {}",pruefen:"Bitte noch einmal ansehen",
 summe:"Zusammen sind es {}, erwartet {}.",achse:"{} liegt außerhalb des Diagramms.",stimmt:"Stimmt das?",einheit:"{} in {}",
 kaputt:"Das hat nicht geklappt. Seite neu laden.",voll:"Mehr Werte gehen nicht. Bitte vorn melden.",
 vergeben:"{} ist schon vergeben. Bitte vorn melden.",umgezogen:"{} macht jetzt auf einem anderen iPad weiter",
 belegt:"Eure Gruppe hat schon Werte. Bitte vorn melden.",gesperrt:"Die Lehrkraft hat euren Wert übernommen",geloest:"{} geht auf diesem iPad nicht mehr. Bitte vorn melden.",
 zuviele:"Hier haben schon zwei Gruppen abgegeben. Für eine dritte bitte ein anderes iPad nehmen oder vorn Bescheid sagen.",heute:"{} gibt es heute nicht. Wählt neu.",
 naechster:"Nächster Wert",eure:"Eure Werte",genug:"Mehr Werte gehen auf diesem iPad nicht.",offen:"wird gesendet",pruef:"ansehen",
 leer:"löschen",minus:"minus",komma:"Komma",feld:"nächstes Feld",tasten:"Zahlenfeld"},
en:{titel:"Send values",code:"Code on the screen",sechs:"The code has 6 characters",keincode:"This code is not in use right now",los:"Next",moment:"One moment …",
 welche:"Which group are you?",g:"Group {}",hat:"already has an iPad",nichthier:"not on this iPad",eigen:"this iPad",fertig:"sent",wechsel:"Other group",
 seid:"{} already has an iPad. Are you {}?",ja:"Yes, carry on here",nein:"No, go back",
 senden:"Send",neu:"Send change",trotz:"That’s right, send",weiter:"Pass on the iPad: other group",
 unter:"Sending …",an:"Received",anders:"Changed, not sent yet",nochmal:"Please send again",
 netz:"No connection",gemerkt:"No connection – your values are saved",kurz:"No connection, values saved",vorn:"New code at the front? Please scan again.",neuer:"Is there a new code at the front? Please scan again.",verloren:"Your last values may not have arrived. Please tell your teacher.",
 zu:"Closed",zusatz:"Collecting has ended. Look at the front.",eingeben:"Enter a new code",
 zahl:"Please enter a number",ganz:"Please enter a whole number",klein:"At least {}",gross:"At most {}",pruefen:"Please check again",
 summe:"The total is {}, expected {}.",achse:"{} is outside the chart.",stimmt:"Is that right?",einheit:"{} in {}",
 kaputt:"That did not work. Reload the page.",voll:"No more values possible. Please tell your teacher.",
 vergeben:"{} is already taken. Please tell your teacher.",umgezogen:"{} now carries on with another iPad",
 belegt:"Your group already has values. Please tell your teacher.",gesperrt:"Your teacher has taken over your value",geloest:"{} no longer works on this iPad. Please tell your teacher.",
 zuviele:"Two groups have already handed in here. For a third, take another iPad or tell your teacher.",heute:"{} is not there today. Choose again.",
 naechster:"Next value",eure:"Your values",genug:"No more values possible on this iPad.",offen:"sending",pruef:"check",
 leer:"delete",minus:"minus",komma:"decimal point",feld:"next field",tasten:"Number pad"},
fr:{titel:"Envoyer des valeurs",code:"Code au tableau",sechs:"Le code a 6 caractères",keincode:"Ce code n’existe pas en ce moment",los:"Continuer",moment:"Un instant …",
 welche:"Quel est votre groupe ?",g:"Groupe {}",hat:"a déjà un iPad",nichthier:"pas sur cet iPad",eigen:"cet iPad",fertig:"envoyé",wechsel:"Autre groupe",
 seid:"{} a déjà un iPad. Êtes-vous {} ?",ja:"Oui, continuer ici",nein:"Non, retour",
 senden:"Envoyer",neu:"Envoyer la correction",trotz:"C’est juste, envoyer",weiter:"Passer l’iPad : autre groupe",
 unter:"Envoi …",an:"Bien reçu",anders:"Modifié, pas encore envoyé",nochmal:"Envoyez encore une fois",
 netz:"Pas de connexion",gemerkt:"Pas de connexion – vos valeurs sont gardées",kurz:"Pas de connexion, valeurs gardées",vorn:"Nouveau code au tableau ? Scannez-le.",neuer:"Un nouveau code au tableau ? Scannez-le.",verloren:"Vos dernières valeurs ne sont peut-être pas arrivées. Appelez votre professeur.",
 zu:"Fermé",zusatz:"La collecte est terminée. Regardez devant.",eingeben:"Saisir un nouveau code",
 zahl:"Entrez un nombre",ganz:"Entrez un nombre entier",klein:"Au moins {}",gross:"Au plus {}",pruefen:"Vérifiez encore une fois",
 summe:"Le total est {}, attendu {}.",achse:"{} est en dehors du diagramme.",stimmt:"C’est juste ?",einheit:"{} en {}",
 kaputt:"Cela n’a pas marché. Rechargez la page.",voll:"Plus de valeurs possibles. Appelez votre professeur.",
 vergeben:"{} est déjà pris. Appelez votre professeur.",umgezogen:"{} continue maintenant sur un autre iPad",
 belegt:"Votre groupe a déjà des valeurs. Appelez votre professeur.",gesperrt:"Votre professeur a repris votre valeur",geloest:"{} ne marche plus sur cet iPad. Appelez votre professeur.",
 zuviele:"Deux groupes ont déjà répondu ici. Pour un troisième, prenez un autre iPad ou appelez votre professeur.",heute:"{} n’est pas là aujourd’hui. Choisissez encore.",
 naechster:"Valeur suivante",eure:"Vos valeurs",genug:"Plus de valeurs possibles sur cet iPad.",offen:"envoi",pruef:"vérifier",
 leer:"effacer",minus:"moins",komma:"virgule",feld:"champ suivant",tasten:"Pavé numérique"}};
/*ENDE*/
var MEHR=40,FRIST=6000,TAKT=4000,UMZUG=20000;
var $=function(i){return document.getElementById(i)},m=$("m"),lage=$("lage"),tasten=$("tasten"),w;
var code=rein(decodeURI(location.pathname).split("/")[1]||"");
var S=null,  // was dieses Geraet sich merkt: ger, g, nr, a (Eintrag im Formular), e (Eintraege)
 P=null,     // letzter Stand vom Server
 V="",       // Ansicht: code, g(ruppen), f(rage), e(ingabe), z(u)
 E=null,F=[],knopf,frage,zusatz,kacheln=[],bild="",
 aktiv=null,ohneWahl=0,takt=0,sendet=0,sendezeit=0,wahl=0,wartet=0,hin="",fehl=0,weg=0,wegUhr=0,bestaetigt=0,standNr=0;

function sprache(s){s=String(s||"").slice(0,2).toLowerCase();s=W[s]?s:"en";w=W[s];document.documentElement.lang=s}
function rein(x){return x.toUpperCase().replace(/[^A-Z0-9]/g,"")}
/* Setzt der Reihe nach ein; Titel und Namen aus dem Deck kommen nur als Text in die Seite. */
function ein(t){var a=arguments,i=0;return t.replace(/\{\}/g,function(){i=Math.min(i+1,a.length-1);return a[i]})}
function el(t,k,x,v){var e=document.createElement(t);if(k)e.className=k;if(x)e.textContent=x;if(v)v.appendChild(e);return e}
function taste(k,x,v,f){var b=el("button",k,x,v);b.type="button";b.onclick=f;return b}
function setz(e,x){if(e.textContent!==x)e.textContent=x}
function gname(i){var n=P.gruppen&&P.gruppen[i-1];return n==null?ein(w.g,i):/^[0-9]+$/.test(n)?ein(w.g,n):n}
function zahlText(z){return String(+z.toFixed(6)).replace("-","−").replace(".",P.komma)}
function wert(s){return+String(s||"").trim().replace("−","-").replace(",",".")}
/* Feld fuer Feld: Die Reihenfolge der Schluessel im JSON darf das Formular nicht neu bauen. */
function formBild(){return JSON.stringify([P.felder.map(function(f){return[f.n,f.l,f.e,f.min,f.max,f.ganz,f.achse]}),P.titel,P.gesamt,P.mehrfach])}
function gleich(a,b){return P.felder.every(function(f){return(a&&a[f.n]||"")===(b&&b[f.n]||"")})}

/* ── Speicher ── */
function merk(){try{localStorage.setItem("ts-s:"+code,JSON.stringify(S))}catch(e){}}
function vergiss(nurFremde){try{for(var i=localStorage.length;i--;){var k=localStorage.key(i);if(k.indexOf("ts-s:")===0&&(k!=="ts-s:"+code)===!!nurFremde)localStorage.removeItem(k)}}catch(e){}}
function lies(){try{var x=JSON.parse(localStorage.getItem("ts-s:"+code));return x&&/^[a-z0-9]{8}$/.test(x.ger)&&x.e?x:null}catch(e){return null}}
function laden(){S=lies();if(S){for(var k in S.e){var n=S.e[k].nein;if(n&&(n.grund==="form"||n.grund==="lang"))delete S.e[k].nein}return}
 var a=new Uint8Array(8);crypto.getRandomValues(a);S={ger:Array.from(a,function(b){return(b%36).toString(36)}).join(""),g:0,nr:0,a:"",e:{}}}

/* ── Leitung ── */
function hol(pfad,o){var c=new AbortController(),t=setTimeout(function(){c.abort()},FRIST),k={"X-Geraet":S.ger};if(o)k["Content-Type"]="application/json";
 return fetch("/"+code+"/"+pfad,{method:o?"POST":"GET",headers:k,body:o?JSON.stringify(o):undefined,signal:c.signal,cache:"no-store"})
 .then(function(r){return r.json().then(function(j){return{s:r.status,j:j||{},grund:j&&j.grund||""}})})
 .then(function(r){clearTimeout(t);da();return r},function(e){clearTimeout(t);fehl++;if(!weg){weg=Date.now();wegUhr=setTimeout(zeigLage,UMZUG+50)}throw e})}
function da(){fehl=0;weg=0;clearTimeout(wegUhr)}
function streu(ms){return ms*(.8+Math.random()*.4)}

/* ── Statuszeile: immer aus dem Zustand gerechnet, nie einzeln gesetzt ── */
function zeigLage(){
 var a="",t="",k,offen=0,etwas=0;
 if(S)for(k in S.e){var x=S.e[k];if(wartend(x))offen=1;if(Object.keys(x.roh).some(function(n){return x.roh[n]}))etwas=1}
 if(V==="z"){a="weg";t=w.zu}
 else if(V==="code"){a="weg";t=hin}
 else if(weg&&(fehl>1||offen||wartet||!P)){a="weg";t=Date.now()-weg>=UMZUG?(etwas?w.kurz:w.netz)+". "+w.vorn:etwas?w.gemerkt:w.netz}
 else if(wartet||!P){a="wart";t=w.moment}
 else if(V==="e"){
  if(offen){a="wart";t=w.unter}
  else if(E.nein){a="weg";t=neinText(E.nein)}
  else if(E.fort===2){a="wart";t=w.anders}   // abgelehnt und danach geaendert: wartet auf den Knopf
  else if(E.fort){a="weg";t=w.nochmal}
  else if(hin){a="weg";t=hin}
  else if(E.da&&!gleich(E.roh,E.raus)){a="wart";t=w.anders}
  else if(E.da){a="gut";t="✓ "+w.an+(E.g?" ("+gname(E.g)+")":"")}
 }else if(hin){a="weg";t=hin}
 if(!t)a="";if(lage.dataset.art!==a)lage.dataset.art=a;setz(lage,t)}
function neinText(n){return n.feld||/^(zahl|ganz|klein|gross)$/.test(n.grund)?w.pruefen:n.grund==="form"||n.grund==="lang"||n.grund==="gruppe"||!w[n.grund]?w.kaputt:ein(w[n.grund],E.g?gname(E.g):"")}

/* ── Ansichten ── */
function leer(v){V=v;bild="";aktiv=null;m.textContent="";m.parentNode.scrollTop=0;tasten.hidden=v!=="e";document.body.classList.toggle("mit",v==="e")}
function kopf(t){var h=el("h1","",t,m);h.tabIndex=-1;return h}
function codeSeite(x){hin=x||"";leer("code");document.title=w.titel;kopf(w.titel);var f=el("form","","",m),l=el("label","",w.code,f),i=el("input","","",f);l.htmlFor=i.id="code";
 i.maxLength=12;i.setAttribute("autocapitalize","characters");i.autocomplete="off";i.setAttribute("autocorrect","off");i.spellcheck=false;
 el("button","haupt",w.los,f);i.oninput=function(){hin="";zeigLage()};
 f.onsubmit=function(e){e.preventDefault();var c=rein(i.value);if(c.length!==6){hin=w.sechs;zeigLage();i.focus();return}location.href="/"+c};i.focus();zeigLage()}
function schluss(){clearTimeout(takt);clearTimeout(sendezeit);var kannte=P,offen=S&&Object.keys(S.e).some(function(k){return wartend(S.e[k])});vergiss(false);S=null;P=null;E=null;wartet=0;wahl++;
 if(!kannte&&!offen)return codeSeite(w.keincode);
 leer("z");var h=kopf(w.zusatz);if(offen)el("p","hinweis",w.verloren,m);el("p","",w.neuer,m);taste("neben",w.eingeben,m,function(){history.replaceState(null,"","/");code="";codeSeite()});h.focus();zeigLage()}

function gruppen(){leer("g");kopf(P.titel);el("p","",w.welche,m);var k=el("div","kacheln","",m);bild=JSON.stringify(P.gruppen);
 kacheln=P.gruppen.map(function(_,i){i++;var b=taste("","",k,function(){waehle(i)});el("span","",gname(i),b);b.klein=el("small","","",b);return b});kachelStand();zeigLage()}
/* Nur aendern, was sich unterscheidet: Der Fokus bleibt auf der Kachel. */
function kachelStand(){kacheln.forEach(function(b,i){i++;var f=P.vergeben.indexOf(i)>=0,e=0,k;for(k in S.e)if(S.e[k].g===i&&S.e[k].da)e=1;
 setz(b.klein,P.geloest.indexOf(i)>=0?w.nichthier:f?w.hat:e?w.fertig:P.meine.indexOf(i)>=0?w.eigen:"");if(b.hasAttribute("data-weg")!==f)b.toggleAttribute("data-weg",f)})}
function fragen(i){leer("f");var h=kopf(ein(w.seid,gname(i)));el("p","","",m);taste("haupt",w.ja,m,function(){waehle(i,true)});taste("neben",w.nein,m,function(){hin="";S.g=0;merk();gruppen()});h.focus();zeigLage()}
/* still: nach einem Neustart der App holt sich die Seite ihre Nummer selbst zurueck. */
function waehle(i,ja,still){var nr=++wahl;hin="";wartet=still?0:1;zeigLage();
 (function los(){if(nr!==wahl||!S)return;hol("abgabe",ja?{g:i,ja:true}:{g:i}).then(function(r){if(nr!==wahl||!S)return;
  if(r.s===410)return schluss();
  if(r.s===202||r.grund==="rasch"){setTimeout(los,streu(1100));return}
  wartet=0;
  if(r.s===200){bestaetigt++;if(P.meine.indexOf(i)<0)P.meine.push(i);P.vergeben=P.vergeben.filter(function(x){return x!==i});
   if(still)return zeigLage();
   var alt=S.g;if(alt!==i&&E&&!E.n&&(E.g===alt||!alt)&&(P.mehrfach||!finde(i)))E.g=i;   // Falsche Nummer erwischt: Getipptes geht mit
   for(var k in S.e)if(S.e[k].g===i&&S.e[k].nein&&S.e[k].nein.grund==="gefragt")delete S.e[k].nein;
   S.g=i;merk();eingabe();senden();return}
  if(r.grund==="gefragt")return fragen(i);
  hin=r.grund==="gesperrt"||r.grund==="vergeben"&&P.geloest.indexOf(i)>=0?ein(w.geloest,gname(i)):r.grund==="gruppe"?ein(w.heute,gname(i)):r.grund==="form"||!w[r.grund]?w.kaputt:ein(w[r.grund],gname(i));
  if(still||V!=="g"){S.g=0;merk();gruppen()}else zeigLage();schlag()},
 function(){if(nr!==wahl)return;if(still)return zeigLage();zeigLage();setTimeout(los,streu(1500))})})()}

function finde(g){for(var k in S.e)if(S.e[k].g===g)return S.e[k]}
function neuerEintrag(){for(var k in S.e)if(S.e[k].g===S.g&&!S.e[k].n)return S.e[k];
 var e={id:S.ger+"-"+(++S.nr),n:0,g:S.g,roh:{},da:false};S.e[e.id]=e;return e}
function eintrag(){var x=S.e[S.a];if(!x||x.g!==S.g)x=P.mehrfach?neuerEintrag():finde(S.g)||neuerEintrag();S.a=x.id;merk();return x}
function wartend(x){return x.n>0&&!x.da&&!x.nein&&!x.fort}

function pruefe(f,s){s=(s||"").trim();if(s.length>18||!/^[+\-−]?[0-9]{1,9}([.,][0-9]{1,6})?$/.test(s))return"zahl";var z=wert(s);
 return f.ganz&&/[.,]/.test(s)?"ganz":f.min!=null&&z<f.min?"klein":f.max!=null&&z>f.max?"gross":""}
function grundText(f,g){return g==="klein"?ein(w.klein,zahlText(f.min)):g==="gross"?ein(w.gross,zahlText(f.max)):w[g]||w.zahl}
function rueckfrage(){var t=[],s=0;P.felder.forEach(function(f){var z=wert(E.roh[f.n]);s+=z;
  if(f.achse&&(z<f.achse[0]||z>f.achse[1])&&t.length<2)t.push(ein(w.achse,(P.felder.length>1?f.l+": ":"")+zahlText(z)))});
 if(P.gesamt!=null&&Math.abs(s-P.gesamt)>1e-6)t.unshift(ein(w.summe,zahlText(s),zahlText(P.gesamt)));
 return t.length?t.join("\n")+" "+w.stimmt:""}

function eingabe(){E=eintrag();leer("e");bild=formBild();
 var k=el("div","kopf","",m),t=el("div","","",k);el("h1","",P.titel,t);
 if(P.gruppen){el("p","",gname(S.g),t);k.knopf=taste("",w.wechsel,k,function(){hin="";gruppen();schlag()})}
 var box=el("div",P.felder.length>6?"viele":"","",m);
 F=P.felder.map(function(f,i){var z=el("div","feld","",box),l=el("label","",f.e?ein(w.einheit,f.l,f.e):f.l,z),n=el("input","","",z),h=el("div","hinweis","",z);
  l.htmlFor=n.id="f"+i;h.id="h"+i;n.type="text";n.inputMode="none";n.setAttribute("inputmode","none");n.autocomplete="off";n.setAttribute("autocorrect","off");n.spellcheck=false;n.maxLength=18;n.value=E.roh[f.n]||"";n.setAttribute("aria-describedby",h.id);
  n.onfocus=function(){aktiv=n;if(ohneWahl)ohneWahl=0;else setTimeout(function(){if(document.activeElement===n)n.select()},0);
   $("t-").setAttribute("aria-disabled",f.min!=null&&f.min>=0);$("t,").setAttribute("aria-disabled",!!f.ganz);sichtbar(z)};
  n.onclick=function(){n.select()};
  n.onkeydown=function(e){if(e.key==="Enter"){e.preventDefault();naechstes(n)}};
  n.oninput=function(){if(n.value)E.roh[f.n]=n.value;else delete E.roh[f.n];if(E.nein){delete E.nein;E.fort=2}hin="";merk();fehler(i,"");keineFrage();knoepfe();zeigLage()};
  return{f:f,z:z,n:n,h:h}});
 var u=el("div","fuss","",m);frage=el("p","hinweis","",u);frage.setAttribute("aria-live","polite");knopf=taste("haupt","",u,abgeben);
 zusatz=el("div","","",m);zusatz.kopf=k.knopf;baueTasten();
 if(E.nein&&E.nein.feld)P.felder.forEach(function(f,i){if(f.n===E.nein.feld)fehler(i,grundText(f,E.nein.grund))});
 knoepfe();zeigLage();var erst=F.filter(function(x){return!x.n.value})[0];if(erst){erst.n.focus({preventScroll:true});sichtbar(erst.z)}}
function sichtbar(z){if(z.scrollIntoView)z.scrollIntoView({block:"nearest"})}
function fehler(i,t){var x=F[i];setz(x.h,t?"! "+t:"");x.z.classList.toggle("falsch",!!t);if(t)x.n.setAttribute("aria-invalid","true");else x.n.removeAttribute("aria-invalid")}
function keineFrage(){setz(frage,"");knopf.ja=0}
function sperr(b,x){b.setAttribute("aria-disabled",!!x)}
/* Nach „Angekommen“ bleibt das Formular stehen; hier aendern sich nur Knoepfe und Liste. */
function knoepfe(){if(V!=="e")return;var fest=E.n>0&&!E.nein&&!E.fort&&gleich(E.roh,E.raus);
 setz(knopf,knopf.ja?w.trotz:E.n&&!E.fort?w.neu:w.senden);sperr(knopf,fest);
 /* Wer zwei Gruppen hat oder abgelehnt ist, kommt immer zur Wahl zurueck; nach „Angekommen“ ueber den Knopf unten. */
 var zwei=P.gruppen&&Object.keys(S.e).some(function(k){return S.e[k].g!==E.g&&S.e[k].n});
 if(zusatz.kopf)zusatz.kopf.hidden=P.gruppen.length<2||E.da&&fest||E.n>0&&!E.nein&&!E.fort&&!zwei;
 var z=JSON.stringify([P.mehrfach,E.id,E.n>0,fest&&E.da,S.nr,Object.keys(S.e).map(function(k){var x=S.e[k];return[x.g,x.n,x.da,!!x.nein,!!x.fort]})]);
 if(zusatz.bild===z)return;zusatz.bild=z;var fokus=zusatz.contains(document.activeElement)&&document.activeElement.dataset.id;zusatz.textContent="";
 if(P.mehrfach){
  if(E.n){var frei=S.nr<MEHR||Object.keys(S.e).some(function(k){return S.e[k].g===S.g&&!S.e[k].n});
   if(frei)taste("neben",w.naechster,zusatz,function(){hin="";S.a=neuerEintrag().id;eingabe()});else el("p","hinweis",w.genug,zusatz)}
  var L=Object.keys(S.e).map(function(k){return S.e[k]}).filter(function(x){return x.g===S.g&&x.n});
  if(L.length){el("h2","",w.eure,zusatz);var o=el("ol","","",zusatz);L.forEach(function(x,i){
   var b=taste("","",el("li","","",null),function(){hin="";S.a=x.id;eingabe()});o.insertBefore(b.parentNode,o.firstChild);b.dataset.id=x.id;if(x===E)b.setAttribute("aria-current","true");
   el("span","",i+1+".",b);el("span","",P.felder.map(function(f){var v=x.raus&&x.raus[f.n]||"";return(P.felder.length>1?f.l+": ":"")+v+(f.e?" "+f.e:"")}).join(" · "),b);
   el("span","",x.da?"✓ "+w.fertig:wartend(x)?w.offen:"! "+w.pruef,b);if(fokus===x.id)b.focus()})}}
 if(P.gruppen&&P.gruppen.length>1&&E.da&&fest)taste("neben",w.weiter,zusatz,function(){hin="";gruppen();schlag()})}

function abgeben(){if(knopf.getAttribute("aria-disabled")==="true")return;
 var erst=null;F.forEach(function(x,i){var g=pruefe(x.f,E.roh[x.f.n]);fehler(i,g?grundText(x.f,g):"");if(g&&!erst)erst=x});
 if(erst){keineFrage();knoepfe();erst.n.focus();return}
 var q=rueckfrage();
 if(q&&!knopf.ja){setz(frage,q);knopf.ja=Date.now();knoepfe();return}
 if(q&&Date.now()-knopf.ja<600)return;   // Doppeltipp: Die Frage muss erst zu lesen sein
 E.n++;E.da=false;delete E.nein;delete E.fort;E.raus={};P.felder.forEach(function(f){E.raus[f.n]=E.roh[f.n].trim();E.roh[f.n]=E.raus[f.n]});
 F.forEach(function(x){if(x.n.value!==E.raus[x.f.n])x.n.value=E.raus[x.f.n]});
 hin="";merk();keineFrage();knoepfe();zeigLage();senden()}

/* ── Senden: eine Abgabe nach der anderen, gleiche Kennung bis zur Antwort ── */
function senden(){clearTimeout(sendezeit);if(sendet||!S||!P)return;var x=null,k,n;for(k in S.e)if(wartend(S.e[k])){x=S.e[k];break}if(!x)return;
 sendet=1;n=x.n;var o={id:x.id,n:n,roh:x.raus};if(P.gruppen)o.g=x.g;
 function nach(ms){sendet=0;if(!S)return;knoepfe();zeigLage();clearTimeout(sendezeit);sendezeit=setTimeout(senden,ms)}
 hol("abgabe",o).then(function(r){
  if(!S)return nach(0);x=S.e[x.id];if(r.s===410){sendet=0;return schluss()}if(!x)return nach(0);
  if(r.s===200&&r.j.da){bestaetigt++;if(x.n===n){x.da=true;merk()}return nach(0)}
  if(r.grund==="alt"){if(x.n===n){x.n=Math.max(n,r.j.n||0)+1;merk()}return nach(50)}
  if(r.s===202||r.grund==="rasch"||r.s>=500)return nach(streu(1100));
  if(x.n!==n)return nach(0);                 // inzwischen steht eine neuere Fassung an
  x.nein={grund:r.grund||"form"};if(r.j.feld)x.nein.feld=r.j.feld;merk();
  if(r.grund==="gefragt"&&V==="e"&&x===E){nach(0);return fragen(x.g)}
  if(r.j.feld&&V==="e"&&x===E)P.felder.forEach(function(f,i){if(f.n===r.j.feld)fehler(i,grundText(f,r.grund))});
  nach(0);schlag()},
 function(){nach(streu(Math.min(1100+fehl*900,6000)))})}

/* ── Takt ── */
function stand(){var nr=++standNr,vor=bestaetigt,rueck=0;return hol("stand").then(function(r){if(!S||nr!==standNr)return;
  if(r.s===410)return schluss();if(r.s!==200||!Array.isArray(r.j.felder)){if(!P&&r.grund!=="rasch"){hin=w.kaputt}return}
  var p=r.j;p.gruppen=p.gruppen&&p.gruppen.length?p.gruppen:null;p.vergeben=p.vergeben||[];p.meine=p.meine||[];p.geloest=p.geloest||[];p.da=p.da||{};p.geleert=p.geleert||{};p.komma=p.komma||",";
  var erst=!P;if(vor!==bestaetigt&&P){p.vergeben=P.vergeben;p.meine=P.meine}P=p;sprache(P.sprache);document.title=P.titel;if(erst){vergiss(true);merk()}
  if(vor===bestaetigt)for(var k in S.e){var x=S.e[k];if(!x.n)continue;
   if(P.da[k]===x.n){if(!x.da){x.da=true;delete x.nein;delete x.fort;merk()}}
   else if(x.da&&P.geleert[k]>=x.n){x.da=false;x.fort=true;merk()}   // vorn geleert: nie von selbst neu senden
   else if(x.da&&!(P.da[k]>=x.n)){x.da=false;merk();rueck=1}}        // nach einem Absturz fehlt sie vorn oder ist aelter: dieselbe Sendung noch einmal
  if(P.gruppen&&S.g){
   if(S.g>P.gruppen.length){var alt=S.g;S.g=0;merk();hin=ein(w.heute,gname(alt));return gruppen()}
   if(vor===bestaetigt&&!wartet&&V!=="f"&&P.meine.indexOf(S.g)<0){
    if(P.vergeben.indexOf(S.g)>=0){hin=ein(P.geloest.indexOf(S.g)>=0?w.geloest:w.umgezogen,gname(S.g));var gel=P.geloest.indexOf(S.g)>=0;
     /* Getipptes bleibt und steht bei der naechsten Wahl wieder da; nur was hier nie mehr gilt, geht. */
     for(k in S.e){var y=S.e[k];if(y.g===S.g&&y.n){if(gel)delete S.e[k];else{y.da=false;y.fort=true;delete y.nein}}}S.g=0;S.a="";merk();return gruppen()}
    if(!erst)waehle(S.g,false,true);else setTimeout(function(){if(S&&S.g)waehle(S.g,false,true)},0)}}
  if(!V){P.gruppen&&!S.g?gruppen():eingabe();senden()}
  else if(V==="g"){if(!P.gruppen)eingabe();else if(bild!==JSON.stringify(P.gruppen))gruppen();else kachelStand()}
  else if(V==="e"){if(bild!==formBild())P.gruppen&&!S.g?gruppen():eingabe();else knoepfe()}
  if(rueck)senden()},function(){}).then(zeigLage)}
function schlag(){clearTimeout(takt);if(document.hidden||!S||V==="z"||V==="code")return;
 stand().then(function(){clearTimeout(takt);if(S&&V!=="z"&&V!=="code")takt=setTimeout(schlag,streu(Math.min(TAKT+fehl*2000,10000)/(fehl?1.2:1)))})}
/* Derselbe Code zweimal gescannt heisst zwei Tabs mit einem Speicher: beim Zurueckkehren gilt der juengere Stand. */
function zurueck(){if(document.hidden||!S)return;da();   // Die Zeit im Dunkeln zaehlt nicht als Ausfall
 zeigLage();nachlesen();schlag();senden()}
function nachlesen(){var x=lies();if(P&&x&&x.ger===S.ger&&JSON.stringify(x)!==JSON.stringify(S)){S=x;if(V==="e"){P.gruppen&&!S.g?gruppen():eingabe()}}}

/* ── Zahlenfeld ── */
function naechstes(n){var i=F.findIndex(function(x){return x.n===n}),x=F[i+1];if(x)x.n.focus();else{knopf.focus({preventScroll:true});knopf.scrollIntoView({block:"nearest"})}}
function baueTasten(){tasten.setAttribute("role","group");tasten.setAttribute("aria-label",w.tasten);
 if(tasten.firstChild){setz($("t,"),P.komma);return}
 ["7","8","9","⌫","4","5","6","−","1","2","3",",","0","→"].forEach(function(z){var b=taste(z==="0"||z==="→"?"breit":"",z===","?P.komma:z,tasten,function(){if(!b.unten&&Date.now()-b.zeit>700)tu()});function tu(){druck(z===","?P.komma:z,b)}b.zeit=0;
  b.id=z==="−"?"t-":z===","?"t,":"t"+z;b.tabIndex=-1;var n={"⌫":w.leer,"→":w.feld,"−":w.minus,",":w.komma}[z];if(n)b.setAttribute("aria-label",n);
  /* Getippt wird beim Aufsetzen: WebKit laesst den Klick aus, wenn pointerdown abgefangen ist, und schnelles Tippen mit zwei Daumen verliert nichts.
     Der Klick bleibt fuer VoiceOver und Schaltersteuerung. */
  b.onpointerdown=function(e){e.preventDefault();if(e.button)return;b.unten=1;tu()};
  /* Die Zeit zaehlt ab dem Loslassen: Sonst tippt ein langer Druck beim Klick noch einmal. */
  b.onpointerup=b.onpointercancel=b.onpointerleave=function(){if(b.unten){b.unten=0;b.zeit=Date.now()}};b.onmousedown=function(e){e.preventDefault()}})}
function druck(z,b){if(b.getAttribute("aria-disabled")==="true")return;var n=aktiv&&aktiv.isConnected?aktiv:F[0].n;
 if(z==="→")return naechstes(n);
 if(document.activeElement!==n){ohneWahl=1;n.focus();n.setSelectionRange(n.value.length,n.value.length)}
 var a=n.selectionStart,e=n.selectionEnd,v=n.value;
 if(z==="⌫"){if(a===e)a=Math.max(0,a-1);v=v.slice(0,a)+v.slice(e)}else{if(v.length-(e-a)>=18)return;v=v.slice(0,a)+z+v.slice(e);a++}
 n.value=v;n.setSelectionRange(a,a);n.dispatchEvent(new Event("input",{bubbles:true}))}

document.addEventListener("visibilitychange",zurueck);addEventListener("online",zurueck);
/* Zwei Tabs nebeneinander: Was der andere merkt, gilt auch hier. */
addEventListener("storage",function(e){if(S&&e.key==="ts-s:"+code&&e.newValue){nachlesen();zeigLage()}});addEventListener("pageshow",function(e){if(e.persisted)zurueck()});
sprache(navigator.language);
if(code.length!==6)codeSeite();else{laden();zeigLage();schlag()}
})()</script></body></html>
"""#
