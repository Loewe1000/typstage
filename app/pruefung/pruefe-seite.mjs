// Prüfungen A10–A13 der Eingabeseite in Playwright-WebKit und Chrome gegen server.mjs. Nur Loopback, freie Ports.
//   PLAYWRIGHT=</voller/Pfad/node_modules/playwright-core> node pruefe-seite.mjs            beide Browser
//   … --nur webkit|chrome   … --bilder <Ordner>   … --rot   macht jede Prüfung einmal absichtlich rot
import fs from "node:fs";import os from "node:os";import path from "node:path";import {createRequire} from "node:module";import {fileURLToPath} from "node:url";
import {starte,plaene} from "./server.mjs";
const {webkit,chromium}=createRequire(import.meta.url)(process.env.PLAYWRIGHT||"playwright-core");
const hier=path.dirname(fileURLToPath(import.meta.url)),SEITE=process.env.SEITE||path.join(hier,"seite.html");
const arg=n=>{const i=process.argv.indexOf(n);return i<0?null:process.argv[i+1]};const BILDER=arg("--bilder");if(BILDER)fs.mkdirSync(BILDER,{recursive:true});
const kopie=o=>JSON.parse(JSON.stringify(o)),pl=(n,o={})=>({...kopie(plaene[n]),...o});
function muss(x,t){if(!x)throw new Error(t)}
async function bis(f,t,ms=9000){const e=Date.now()+ms;let l;for(;;){try{l=await f();if(l)return l}catch(x){l=x.message}if(Date.now()>e)throw new Error(t+" (zuletzt: "+l+")");await new Promise(r=>setTimeout(r,40))}}

// Ein Gerät: eigener Speicher, Uhr zum Vorspulen, Fehler und fremde Anfragen werden mitgeschrieben.
async function geraet(b,R,{w=1180,h=820,dunkel=false,finger=true,pfad=R.code,cx}={}){
  const c=cx||await b.newContext({viewport:{width:w,height:h},hasTouch:finger,colorScheme:dunkel?"dark":"light",locale:"de-DE"});
  const p=await c.newPage();p.setDefaultTimeout(12000);p.fehler=[];p.ziele=new Set();p.on("pageerror",e=>p.fehler.push(e.message));p.on("request",q=>p.ziele.add(new URL(q.url()).origin));
  p.on("console",m=>{if(m.type()==="error"&&!/Failed to load resource|access control|due to|ERR_/.test(m.text()))p.fehler.push(m.text())});
  await p.clock.install();await p.goto(R.adresse+pfad);p.finger=finger;
  p.druck=l=>finger?l.tap():l.click();
  p.lage=()=>p.locator("#lage").innerText();p.wort=(t,ms)=>bis(async()=>(await p.lage()).includes(t),"Statuszeile zeigt nicht „"+t+"“",ms);
  p.kachel=i=>p.locator(".kacheln button").nth(i-1);p.feld=i=>p.locator(".feld input").nth(i);
  p.taste=async s=>{for(const z of s)await p.druck(p.locator("#tasten button").filter({hasText:new RegExp("^"+z.replace(/[.]/,"\\.")+"$")}))};
  p.waehle=async i=>{await p.druck(p.kachel(i));await p.waitForSelector(".feld")};
  p.fuell=async l=>{await p.druck(p.feld(0));for(const [i,x] of l.entries()){await p.waitForFunction(()=>{const a=document.activeElement;return a.tagName==="INPUT"&&(a.selectionEnd-a.selectionStart===a.value.length)});await p.taste([...String(x),...(i<l.length-1?["→"]:[])])}};
  p.ab=()=>p.druck(p.locator(".fuss .haupt"));p.werte=()=>p.locator(".feld input").evaluateAll(l=>l.map(i=>i.value).join("|"));
  p.takt=()=>p.clock.fastForward(5500);p.bild=async n=>{if(BILDER)await p.screenshot({path:path.join(BILDER,n+".png")})};
  p.knopf=t=>p.locator("button",{hasText:t});p.speicher=()=>p.evaluate(()=>JSON.stringify(localStorage));
  return p}
const sauber=p=>muss(!p.fehler.length,"Fehler in der Seite: "+p.fehler.join(" / "));
const GUT=[12,15,9,14,13,17];

// Was am Bildschirm gemessen wird: jedes Feld im Fokus ganz zu sehen, nichts unter dem Zahlenfeld, Tasten groß genug.
async function masse(p,wo){
  const n=await p.locator(".feld").count();
  for(let i=0;i<n;i++){await p.feld(i).focus();const x=await p.evaluate(i=>{const z=document.querySelectorAll(".feld")[i],n=z.querySelector("input"),r=z.getBoundingClientRect(),q=n.getBoundingClientRect(),m=document.querySelector("main").getBoundingClientRect(),t=document.getElementById("tasten").getBoundingClientRect(),
      hit=[[q.left+4,q.top+4],[q.right-4,q.bottom-4]].every(([a,b])=>document.elementFromPoint(a,b)===n);
      const ueber=!(q.right<=t.left||q.left>=t.right||q.bottom<=t.top||q.top>=t.bottom);return{hit,ueber,drin:r.top>=m.top-1&&r.bottom<=m.bottom+1&&r.right<=innerWidth}},i);
    muss(x.hit&&!x.ueber&&x.drin,`${wo}: Feld ${i+1} liegt verdeckt ${JSON.stringify(x)}`)}
  const k=await p.evaluate(()=>({klein:[...document.querySelectorAll("button,input")].filter(b=>b.getClientRects().length).map(b=>{const r=b.getBoundingClientRect();return[b.textContent||b.id,Math.round(r.width),Math.round(r.height)]}).filter(x=>x[1]<44||x[2]<44),
    breit:document.documentElement.scrollWidth>innerWidth||document.querySelector("main").scrollWidth>document.querySelector("main").clientWidth,taste:document.getElementById("t7").getBoundingClientRect().height}));
  muss(!k.klein.length,wo+": unter 44 px: "+JSON.stringify(k.klein));muss(!k.breit,wo+": ragt seitlich hinaus");return k.taste}

const P={
"A10 Ablauf mit dem Finger":async(b,R,n)=>{
  const p=await geraet(b,R,{pfad:""});await p.waitForSelector("#code");await p.bild(n+"-code");
  await p.fill("#code","k7m");await p.druck(p.knopf("Weiter"));await p.wort("6 Zeichen");
  await p.fill("#code","k7m-4 qx");await p.druck(p.knopf("Weiter"));await p.waitForSelector(".kacheln");
  await p.waehle(3);muss(R.besitz[3],"Gruppe 3 nicht gebunden");
  await p.fuell([12,15,9,14,13,11]);muss(await p.werte()==="12|15|9|14|13|11","Zahlenfeld tippt falsch: "+await p.werte());
  await p.locator(".fuss .haupt").evaluate(k=>{k.click();k.click()});await p.waitForTimeout(150);muss(!R.post.some(x=>x.roh),"Doppeltipp gibt ungelesen ab");const f=await p.locator(".fuss .hinweis").innerText();muss(f==="Zusammen sind es 74, erwartet 80. Stimmt das?","Summenfrage fehlt: "+f);
  muss(await p.locator(".fuss .haupt").innerText()==="Stimmt so, abgeben","Knopf heißt falsch");await p.bild(n+"-frage");
  
  // Antippen markiert den Inhalt, Tippen ersetzt ihn; die Frage verschwindet.
  await p.druck(p.feld(5));await bis(()=>p.evaluate(()=>{const a=document.activeElement;return a.selectionStart===0&&a.selectionEnd===2}),"Antippen markiert nicht");await p.taste("17");
  muss(await p.locator(".fuss .hinweis").innerText()==="","Frage bleibt stehen");await p.ab();await p.wort("✓ Angekommen (Gruppe 3)");
  muss(JSON.stringify(R.abg)===JSON.stringify(R.abg)&&Object.values(R.abg)[0].roh["6"]==="17","Server hat falsche Werte");await p.bild(n+"-da");
  // Frage bejahen
  await p.druck(p.feld(0));await p.taste("10");await p.wort("noch nicht abgegeben");await p.ab();await p.clock.fastForward(700);await p.ab();await p.wort("Angekommen");
  muss(Object.values(R.abg)[0].n===2&&Object.values(R.abg)[0].roh["1"]==="10","bejahte Frage kommt nicht an");sauber(p)},

"A10 Cursor nach Angekommen":async(b,R)=>{
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(3);await p.fuell(GUT);R.stumm=true;await p.ab();await bis(()=>R.post.some(x=>x.roh),"nichts gesendet");
  await p.feld(1).focus();await p.waitForTimeout(60);await p.evaluate(()=>{window.vorher=document.activeElement;vorher.setSelectionRange(1,1)});
  R.stumm=false;await p.clock.fastForward(1500);await p.wort("Angekommen");
  muss(await p.evaluate(()=>document.activeElement===vorher&&vorher.selectionStart===1&&vorher.selectionEnd===1),"Cursor springt nach Angekommen");
  const k=new Set(R.post.filter(x=>x.roh).map(x=>x.id+"/"+x.n));muss(k.size===1,"Wiederholung mit anderer Kennung: "+[...k]);sauber(p)},

"A10 Tastatur":async(b,R)=>{
  R.plan=pl("messen",{mehrfach:false,gruppen:["rot","blau"]});const p=await geraet(b,R,{finger:false});await p.waitForSelector(".kacheln");
  muss(await p.kachel(1).innerText()==="rot","Gruppenname falsch");await p.kachel(1).focus();await p.keyboard.press("Enter");await p.waitForSelector(".feld");
  await bis(()=>p.evaluate(()=>document.activeElement.id==="f0"),"erstes Feld ohne Fokus");const zu=async i=>p.locator("#tasten button").nth(i).getAttribute("aria-disabled");
  muss(await zu(7)==="true","− geht trotz min 0");muss(await p.locator("#tasten button").nth(11).innerText()===",","Dezimalzeichen falsch");
  await p.keyboard.type("3.5");await p.keyboard.press("Enter");await bis(()=>p.evaluate(()=>document.activeElement.id==="f1"),"Enter geht nicht weiter");muss(await zu(7)==="false","− gesperrt trotz min null");
  await p.keyboard.type("abc");await p.keyboard.press("Enter");await p.keyboard.press("Enter");await bis(async()=>(await p.locator(".falsch .hinweis").innerText()).includes("Bitte eine Zahl"),"Hinweis am Feld fehlt");
  muss(!R.post.some(x=>x.roh),"Text wurde gesendet");await bis(()=>p.evaluate(()=>document.activeElement.id==="f1"),"Fokus nicht im falschen Feld");
  await p.waitForTimeout(60);await p.keyboard.type("-1,25");await p.keyboard.press("Enter");await p.keyboard.press("Enter");
  await bis(async()=>(await p.locator(".fuss .hinweis").innerText())==="Dauer: −1,25 liegt außerhalb des Diagramms. Stimmt das?","Achsenfrage fehlt");
  await p.clock.fastForward(700);await p.keyboard.press("Enter");await p.wort("Angekommen (rot)");muss(R.post.at(-1).roh.l==="3.5"&&R.post.at(-1).roh.t==="-1,25","Rohwerte verändert");sauber(p)},

"A10 Größen und Bilder":async(b,R,n)=>{
  const zwoelf=pl("wuerfel",{gesamt:null});zwoelf.felder=Array.from({length:12},(_,i)=>({...zwoelf.felder[0],n:String(i+1),l:i===4?"Eine ziemlich lange Beschriftung für ein einzelnes Feld hier":"Messung "+(i+1),e:"cm"}));
  await Promise.all([[1180,820],[820,1180],[390,844],[1080,690],[390,664],[844,390]].map(async([w,h],j)=>{for(const dunkel of j<3?[false,true]:[false]){
    const wo=`${w}x${h}-${dunkel?"dunkel":"hell"}`,R2=await starte(SEITE_JETZT,pl("wuerfel"));try{R2.besitz[1]="fremdes1";
    const p=await geraet(b,R2,{w,h,dunkel});await p.waitForSelector(".kacheln");muss((await p.kachel(1).innerText()).includes("hat schon ein iPad"),"vergebene Kachel ohne Text");
    const k=await p.kachel(1).boundingBox();muss(k.height>=84,"Kachel niedriger als 84");if(j<3)await p.bild(`${n}-${wo}-gruppen`);
    await p.waehle(3);let t=await masse(p,wo);if(j<3)muss(t===64,"Taste nicht 64 px");await p.fuell(GUT);await p.bild(`${n}-${wo}-felder`);await p.ab();await p.wort("Angekommen");if(j<3)await p.bild(`${n}-${wo}-angekommen`);
    if(w>=900)muss(await p.evaluate(()=>document.querySelector("main").getBoundingClientRect().right<=document.getElementById("tasten").getBoundingClientRect().left+1),"quer nicht nebeneinander");
    R2.plan=zwoelf;R2.besitz={};const q=await geraet(b,R2,{w,h,dunkel});await q.waitForSelector(".kacheln");await q.waehle(2);await masse(q,wo+" 12 Felder");if(!dunkel)await q.bild(`${n}-${wo}-zwoelf`);
    sauber(p);sauber(q);await p.context().close();await q.context().close()}finally{await R2.weg()}}}))},

"A10 Gruppen":async(b,R,n)=>{
  R.besitz[3]="fremdes1";const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.kachel(5).focus();await p.evaluate(()=>window.vorher=document.activeElement);
  R.besitz[2]="fremdes2";await p.takt();await bis(async()=>(await p.kachel(2).innerText()).includes("hat schon"),"Takt meldet Gruppe 2 nicht");
  muss(await p.evaluate(()=>vorher.isConnected&&document.activeElement===vorher),"Takt nimmt der Kachel den Fokus");
  await p.druck(p.kachel(3));await bis(async()=>(await p.locator("h1").innerText())==="Gruppe 3 hat schon ein iPad. Seid ihr Gruppe 3?","Rückfrage fehlt");await p.bild(n+"-seid-ihr");
  await p.druck(p.knopf("Nein"));await p.waitForSelector(".kacheln");await p.druck(p.kachel(3));await p.druck(p.knopf("Ja, hier"));await p.waitForSelector(".feld");muss(R.besitz[3]!=="fremdes1","Übernahme ohne Wirkung");
  // falsche Nummer: Getipptes geht mit
  await p.druck(p.feld(0));await p.taste("12");await p.druck(p.knopf("Andere Gruppe"));muss((await p.kachel(3).innerText()).includes("dieses iPad"),"eigene Nummer falsch beschriftet");await p.waehle(4);muss((await p.werte()).startsWith("12|"),"Getipptes weg");
  R.abg["fremdes2-1"]={n:1,da:1,g:2};await p.druck(p.knopf("Andere Gruppe"));await p.druck(p.kachel(2));await p.wort("schon vergeben");
  await p.waehle(7);R.plan.gruppen=["1","2","3","4","5","6"];await p.takt();await p.wort("Gruppe 7 gibt es heute nicht");muss(await p.locator(".kacheln button").count()===6,"Gruppe 7 steht noch da");
  // ein anderes iPad übernimmt
  await p.waehle(6);R.besitz[6]="fremdes3";await p.takt();await p.wort("Gruppe 6 macht jetzt auf einem anderen iPad weiter");
  // App neu gestartet, Bindung ohne Wert vergessen: Seite holt sie still zurück, Getipptes bleibt
  await p.waehle(5);await p.druck(p.feld(0));await p.taste("9");R.besitz={};await p.takt();await bis(()=>R.besitz[5],"Nummer nicht zurückgeholt");muss((await p.werte()).startsWith("9|"),"Getipptes weg");
  // zu viele neue Geräte auf einmal: wiederholt von selbst
  let k=0;await p.druck(p.knopf("Andere Gruppe"));R.antwort=o=>!o.roh&&k++<1?[429,{grund:"rasch"}]:null;await p.druck(p.kachel(1));await p.wort("Einen Moment");await p.clock.fastForward(1500);await p.waitForSelector(".feld");sauber(p)},

"A10 Weitergeben":async(b,R,n)=>{
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(1);muss(!await p.knopf("weitergeben").count(),"Weitergeben schon vor der Abgabe");await p.fuell(GUT);await p.ab();await p.wort("Angekommen");
  await p.druck(p.knopf("iPad weitergeben"));await p.waehle(2);muss(await p.werte()==="|||||","neue Gruppe nicht leer");await p.fuell(GUT);await p.ab();await p.wort("Gruppe 2");
  const id=R.post.filter(x=>x.roh).map(x=>x.id);muss(new Set(id).size===2,"gleiche Kennung für zwei Gruppen");
  await p.druck(p.knopf("iPad weitergeben"));muss((await p.kachel(1).innerText()).includes("abgegeben"),"abgegeben fehlt");await p.druck(p.kachel(3));await p.wort("schon genug Gruppen");
  await p.waehle(1);muss((await p.werte()).startsWith("12|"),"Werte von Gruppe 1 weg");await p.wort("Angekommen (Gruppe 1)");sauber(p)},

"A10 multiple":async(b,R,n)=>{
  R.plan=pl("messen");const p=await geraet(b,R,{h:820});await p.waitForSelector(".feld");muss(!await p.locator(".kacheln").count(),"Gruppenschritt ohne Gruppen");
  const eins=async(a,b2)=>{await p.fuell([a,b2]);await p.ab();await p.wort("Angekommen")};await eins("20","0,9");await p.druck(p.knopf("Nächster Wert"));muss(await p.werte()==="|","neuer Wert nicht leer");await eins("30","1,1");
  muss(Object.keys(R.abg).length===2,"zwei Werte erwartet");muss(await p.locator("ol button").count()===2,"Liste falsch");await p.bild(n+"-mehrere");
  await p.druck(p.locator("ol button").last());muss(await p.werte()==="20|0,9","Antippen holt den Wert nicht");await p.druck(p.feld(1));await p.taste(["1",",","0"]);await p.ab();await p.wort("Angekommen");
  muss(Object.values(R.abg).some(a=>a.n===2&&a.roh.t==="1,0")&&Object.keys(R.abg).length===2,"Änderung legt neuen Wert an");
  await p.druck(p.knopf("Nächster Wert"));await p.fuell(["88","2"]);await p.ab();await bis(async()=>(await p.locator(".fuss .hinweis").innerText())==="Länge: 88 liegt außerhalb des Diagramms. Stimmt das?","Achsenfrage fehlt");
  await p.clock.fastForward(700);await p.ab();await bis(()=>Object.keys(R.abg).length===3,"dritter Wert fehlt");
  // Grenze 40 je Gerät
  await p.wort("Angekommen");await p.evaluate(()=>{const k=Object.keys(localStorage)[0],s=JSON.parse(localStorage[k]);s.nr=40;localStorage[k]=JSON.stringify(s)});await p.reload();await p.waitForSelector(".feld");await bis(async()=>await p.locator("text=Mehr Werte gehen auf diesem iPad nicht").count(),"Grenze nicht genannt");muss(!await p.knopf("Nächster Wert").count(),"Knopf über der Grenze");sauber(p)},

"A10 Störungen":async(b,R,n)=>{
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");
  await R.weg();await p.druck(p.feld(0));await p.taste("11");await p.druck(p.feld(1));await p.taste("16");await p.ab();await p.wort("Keine Verbindung – eure Werte sind gemerkt");muss(!(await p.lage()).includes("Neuer Code"),"Hinweis auf neuen Code zu früh");
  await p.clock.fastForward(21000);await p.wort("Neuer Code vorn?");await p.bild(n+"-ohne-netz");muss(await p.werte()==="11|16|9|14|13|17","Werte nicht mehr zu sehen");
  await R.wieder();await p.clock.fastForward(8000);await p.wort("Angekommen");muss(Object.values(R.abg)[0].n===2&&Object.keys(R.abg).length===1,"doppelt oder verloren");
  await p.reload();await p.waitForSelector(".feld");muss(await p.werte()==="11|16|9|14|13|17","nach Neuladen leer");await p.wort("Angekommen (Gruppe 3)");
  // Lehrkraft leert: sagen, aber nie von selbst senden
  R.leere();const vor=R.post.filter(x=>x.roh).length;await p.takt();await p.wort("Bitte noch einmal abgeben");await p.takt();await p.waitForTimeout(150);await p.takt();await p.waitForTimeout(150);
  muss(R.post.filter(x=>x.roh).length===vor,"Gelöschtes kommt von selbst zurück");await p.ab();await p.wort("Angekommen");muss(R.post.at(-1).n===3,"n nicht erhöht");
  // Vorn verloren, ohne dass geleert wurde: dieselbe Sendung geht von selbst noch einmal hinaus.
  const zahl=R.post.length;R.verliere();await p.takt();await bis(()=>R.post.length>zahl,"Verlorenes kommt nicht von selbst");await p.wort("Angekommen");muss(R.post.at(-1).n===3&&R.post.at(-1).id===R.post.at(-2).id,"neue Kennung oder Fassung");
  // Ablehnungen der Bühne: Text, kein Wiederholen
  for(const [g,t,s] of [["gesperrt","Die Lehrkraft hat euren Wert übernommen",409],["belegt","Eure Gruppe hat schon Werte",409],["voll","Mehr Werte gehen nicht",429],["form","Seite neu laden",400]]){
    R.antwort=o=>o.roh?[s,{grund:g}]:null;await p.druck(p.feld(0));await p.taste(g==="belegt"||g==="form"?"11":"12");await p.ab();if(await p.locator(".fuss .hinweis").innerText()){await p.clock.fastForward(700);await p.ab()}
    await p.wort(t);await p.druck(p.feld(1));await p.taste("16");const m=R.post.length;await p.clock.fastForward(3000);await p.waitForTimeout(120);muss(R.post.length===m,g+" wird wiederholt")}
  R.antwort=o=>o.roh?[422,{grund:"klein",feld:"2"}]:null;await p.druck(p.feld(0));await p.taste("11");await p.ab();await bis(async()=>(await p.locator(".falsch .hinweis").innerText())==="! Mindestens 0","422 nicht am Feld");
  // alt: Fassung erhöhen
  let k=0;R.antwort=o=>o.roh&&k++<1?[409,{grund:"alt"}]:null;await p.druck(p.feld(0));await p.taste("11");await p.ab();await p.clock.fastForward(400);await p.wort("Angekommen");
  // gelöst
  R.loese(3);await p.takt();await p.wort("Gruppe 3 geht auf diesem iPad nicht mehr");await p.waitForSelector(".kacheln");
  // verborgen: kein Takt; beim Zurückkehren sofort
  const sicht=v=>p.evaluate(v=>{Object.defineProperty(document,"hidden",{configurable:true,get:()=>v});document.dispatchEvent(new Event("visibilitychange"))},v);
  await p.waitForTimeout(150);await sicht(true);await p.takt();await p.waitForTimeout(150);const st=R.stand;await p.clock.fastForward(12000);await p.waitForTimeout(150);muss(R.stand===st,"fragt verborgen weiter");await sicht(false);await bis(()=>R.stand>st,"fragt beim Zurückkehren nicht",1500);sauber(p)},

"A10 Übernahme":async(b,R)=>{
  // Ein anderes iPad tippt aus Versehen „Ja, hier weitermachen“: Getipptes bleibt hier.
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(3);for(const[i,x]of[12,15,9].entries()){await p.druck(p.feld(i));await p.waitForTimeout(60);await p.taste(String(x))}
  R.besitz[3]="fremdes1";await p.takt();await p.wort("Gruppe 3 macht jetzt auf einem anderen iPad weiter");await p.waitForSelector(".kacheln");
  delete R.besitz[3];await p.takt();await p.waitForTimeout(150);await p.waehle(3);muss(await p.werte()==="12|15|9|||","Getipptes ist weg: "+await p.werte());
  // Und wer die falsche Nummer hatte, nimmt es mit.
  R.besitz[3]="fremdes1";await p.takt();await p.wort("anderen iPad weiter");await p.waehle(4);muss(await p.werte()==="12|15|9|||","geht nicht mit: "+await p.werte());sauber(p)},

"A10 Schluss":async(b,R,n)=>{
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");R.zu=true;await p.takt();await p.wort("Geschlossen");
  muss((await p.locator("h1").innerText())==="Die Sammlung ist geschlossen. Schaut nach vorn.","Text falsch");muss(await p.speicher()==="{}","Speicher nicht gelöscht");await p.bild(n+"-geschlossen");
  const m=R.post.length+R.stand;await p.clock.fastForward(20000);await p.waitForTimeout(150);muss(R.post.length+R.stand===m,"fragt nach dem Schluss weiter");await p.druck(p.knopf("Neuen Code"));await p.waitForSelector("#code");sauber(p)},

"A11 Neuer Code":async(b,R)=>{
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");const alt=JSON.parse(JSON.parse(await p.speicher())["ts-s:K7M4QX"]).ger;
  // vertippter Code: die laufende Sammlung bleibt heil
  await p.goto(R.adresse+"AAAAAA");await p.wort("Diesen Code gibt es gerade nicht");muss((await p.speicher()).includes("K7M4QX"),"Tippfehler löscht die laufende Sammlung");
  R.code="QX9ABC";R.besitz={};R.abg={};await p.goto(R.adresse+"QX9ABC");await p.waitForSelector(".kacheln");const s=await p.speicher();
  muss(!s.includes("K7M4QX")&&!s.includes(alt)&&!s.includes('\\"17\\"'),"alte Werte oder Kennung noch im Speicher: "+s);await p.waehle(3);muss(await p.werte()==="|||||","alte Werte im Formular");sauber(p)},

"A11 Zwei Tabs":async(b,R)=>{
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(3);const q=await geraet(b,R,{cx:p.context()});await q.waitForSelector(".feld");await q.fuell(GUT);await q.ab();await q.wort("Angekommen");
  await p.evaluate(()=>document.dispatchEvent(new Event("visibilitychange")));await bis(async()=>await p.werte()===GUT.join("|"),"alter Tab zeigt alten Stand");muss(Object.keys(R.abg).length===1,"zwei Tabs, zwei Einträge");sauber(p)},

"A12 Leck und fremde Adressen":async(b,R)=>{
  const s=fs.readFileSync(SEITE_JETZT,"utf8");muss(!/https?:|\/\/[a-z0-9-]+\.|@import|url\(|src=|<link/i.test(s),"fremde Adresse in der Seite");muss(!/console\.|document\.cookie|sendBeacon|innerHTML|insertAdjacent/.test(s),"Protokoll, Cookie oder HTML-Einbau");
  R.plan=pl("wuerfel",{titel:"<img src=x onerror=window.boese=1>",loesung:"PRUEFWORT",notiz:"PRUEFWORT",klasse:"PRUEFWORT"});R.plan.felder[0].l="<b>fett</b>";
  const p=await geraet(b,R);await p.waitForSelector(".kacheln");await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");
  muss(!(await p.content()).includes("PRUEFWORT")&&!(await p.speicher()).includes("PRUEFWORT"),"Prüfwort in der Seite");muss(!await p.evaluate(()=>window.boese||document.querySelector("main img,main b")),"Text wird als HTML gelesen");
  muss([...p.ziele].join()===new URL(R.adresse).origin,"fremdes Ziel: "+[...p.ziele]);muss(!(await p.context().cookies()).length,"Cookie gesetzt");
  const e=new Set(R.post.flatMap(o=>Object.keys(o)));muss([...e].every(k=>["id","n","g","roh","ja"].includes(k)),"unbekannter Schlüssel");sauber(p)},

"A13 Wörter":async(b,R,n)=>{
  const s=fs.readFileSync(SEITE_JETZT,"utf8"),W=new Function(s.match(/\/\*WOERTER\*\/([^]*?)\/\*ENDE\*\//)[1]+";return W")(),soll=Object.keys(W.de).sort().join();
  muss(Object.keys(W).join()==="de,en,fr","Sprachen");for(const k in W){muss(Object.keys(W[k]).sort().join()===soll,k+" hat andere Schlüssel");for(const x in W[k]){muss(W[k][x].trim(),k+"."+x+" leer");muss(W[k][x].split("{}").length===W.de[x].split("{}").length,k+"."+x+": andere Zahl von {}")}}
  const js=s.split("/*ENDE*/")[1];for(const x of js.matchAll(/\bw\.([a-z]+)/g))muss(x[1] in W.de,"Wort fehlt: "+x[1]);for(const x in W.de)muss(new RegExp("\\bw\\."+x+"\\b").test(js)||["zahl","ganz","belegt","zuviele","gesperrt","vergeben","voll"].includes(x),"Wort ungenutzt: "+x);
  for(const sp of ["en","fr"]){R.plan=pl("wuerfel",{titel:"Dice",sprache:sp,komma:sp==="en"?".":","});R.besitz={};R.abg={};const p=await geraet(b,R,{w:390,h:844});await p.waitForSelector(".kacheln");await p.waehle(2);
    muss(await p.evaluate(()=>document.documentElement.lang)===sp,"lang falsch");await p.fuell([88,1,1,1,1,1]);await p.ab();await p.bild(n+"-"+sp);muss((await p.locator(".falsch .hinweis").innerText()).endsWith(W[sp].gross.replace("{}","80")),sp+": Hinweis falsch");
    const t=await p.locator("body").innerText();muss(!/Gruppe|Abgeben|Bitte|Höchstens/.test(t.replace(/Augenzahl/g,"")),sp+": deutsche Wörter: "+t);sauber(p);await p.context().close()}}
};

// Jede Prüfung einmal absichtlich rot: genau eine Stelle der Seite wird verdorben.
const ROT=[
["A10 Ablauf mit dem Finger","if(q&&Date.now()-knopf.ja<600)return;","","ungelesen"],
["A10 Ablauf mit dem Finger",'replace(/[^A-Z0-9]/g,"")','trim()',"zeigt nicht|waitForSelector|Timeout"],
["A10 Cursor nach Angekommen","if(x.n===n){x.da=true;merk()}","if(x.n===n){x.da=true;merk();eingabe()}","Cursor springt"],
["A10 Cursor nach Angekommen","o={id:x.id,n:n,","o={id:x.id,n:x.n=n=++x.n,","anderer Kennung"],
["A10 Tastatur","(z<f.achse[0]||z>f.achse[1])","false","Achsenfrage"],
["A10 Größen und Bilder","main{overflow-y:auto;","main{overflow:visible;","verdeckt|unter"],
["A10 Größen und Bilder","--taste:64px","--taste:40px","64 px|44 px"],
["A10 Gruppen","else kachelStand()}","else gruppen()}","Fokus"],
["A10 Weitergeben","x=P.mehrfach?neuerEintrag():finde(S.g)||neuerEintrag()","x=S.e[S.a]||neuerEintrag()","nicht leer"],
["A10 multiple","S.a=x.id;eingabe()","eingabe()","Antippen"],
["A10 Störungen","x.da=false;x.fort=true;","x.da=false;","noch einmal|von selbst"],
["A10 Störungen","x.nein={grund:r.grund||\"form\"}","if(r.grund!==\"belegt\")x.nein={grund:r.grund||\"form\"}","zeigt nicht|wiederholt"],
["A10 Übernahme","if(y.g===S.g&&y.n){if(gel)","if(y.g===S.g){if(1)","Getipptes ist weg"],
["A10 Übernahme","(E.g===alt||!alt)","E.g===alt","geht nicht mit"],
["A10 Schluss","vergiss(false);S=null;","S=null;","Speicher"],
["A11 Neuer Code","vergiss(true);","","Speicher"],
["A11 Zwei Tabs","S.ger&&JSON","S.ger&&false&&JSON","alten Stand"],
["A12 Leck und fremde Adressen","el(\"h1\",\"\",P.titel,t);","el(\"h1\",\"\",P.titel+P.notiz,t);","Prüfwort"],
["A12 Leck und fremde Adressen","<title>","<link rel=icon href=https://beispiel.invalid/x><title>","fremde Adresse"],
["A13 Wörter",'zu:"Fermé",',"","andere Schlüssel"]];

let SEITE_JETZT=SEITE;const nurB=arg("--nur"),nurP=arg("--pruefung");let schlecht=0;
async function eine(b,name,fall){const R=await starte(SEITE_JETZT,pl("wuerfel")),t=Date.now();const auf=new Set(b.contexts());
  try{await Promise.race([P[fall](b,R,name),new Promise((_,n)=>setTimeout(()=>n(new Error("dauert über 90 s")),90000).unref())]);return[true,Date.now()-t]}catch(e){return[false,Date.now()-t,String(e.message).split("\n")[0]]}finally{await R.weg().catch(()=>{});for(const c of b.contexts())if(!auf.has(c)&&!parallel)await c.close().catch(()=>{})}}
let parallel=true;const start=Date.now();
if(process.argv.includes("--rot")){parallel=false;const b=await webkit.launch();const ganz=fs.readFileSync(SEITE,"utf8"),tmp=path.join(fs.mkdtempSync(path.join(os.tmpdir(),"seite-")),"seite.html");SEITE_JETZT=tmp;
  for(const [fall,a,neu,muster] of ROT){if(nurP&&!fall.includes(nurP))continue;if(ganz.split(a).length<2){console.log("FEHLT "+a);schlecht++;continue}fs.writeFileSync(tmp,ganz.replace(a,()=>neu));const [gut,ms,g]=await eine(b,"rot",fall);
    const ok=!gut&&new RegExp(muster).test(g);if(!ok)schlecht++;console.log((ok?"rot wie verlangt  ":"NICHT ROT         ")+fall+" ← "+(neu.slice(0,40)||"(gestrichen)")+": "+(g||"blieb grün")+" "+ms+" ms")}
  await b.close()}
else await Promise.all([["webkit",()=>webkit.launch()],["chrome",()=>chromium.launch({channel:"chrome"})]].filter(x=>!nurB||x[0]===nurB).map(async([n,auf])=>{const b=await auf(),l=Object.keys(P).filter(x=>!nurP||x.includes(nurP));console.log("     "+n+" "+b.version());
  await Promise.all([0,1,2].map(async()=>{let f;while((f=l.shift())){const [gut,ms,g]=await eine(b,n,f);if(!gut)schlecht++;console.log((gut?"ok   ":"ROT  ")+n+"  "+f+(g?": "+g:"")+"  "+ms+" ms")}}));await b.close()}));
console.log((schlecht?schlecht+" ROT":"alles wie verlangt")+", "+Math.round((Date.now()-start)/1000)+" s");process.exit(schlecht?1:0);
