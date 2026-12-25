// Echter Server (Schueler.swift) mit echter Seite in Playwright-WebKit, die Bühne nach Plan 3.3 nachgebaut. Nur Loopback.
//   PLAYWRIGHT=</voller/Pfad/node_modules/playwright-core> node pruefe-zusammen.mjs [--pruefung Teilname] [--bilder Ordner]
//   --rot            verdirbt Seite oder Server je einmal; die genannte Prüfung muss rot werden
//   QUELLE=<Ordner>  andere Schueler.swift und SchuelerSeite.swift, etwa ein früherer Stand
import fs from "node:fs";import os from "node:os";import net from "node:net";import path from "node:path";import readline from "node:readline";
import {spawn,execFileSync} from "node:child_process";import {createRequire} from "node:module";import {fileURLToPath} from "node:url";
const {webkit,chromium}=createRequire(import.meta.url)(process.env.PLAYWRIGHT||"playwright-core");
const hier=path.dirname(fileURLToPath(import.meta.url)),QUELLE=process.env.QUELLE||path.join(hier,"../Sources");
const arg=n=>{const i=process.argv.indexOf(n);return i<0?null:process.argv[i+1]},nurP=arg("--pruefung"),BILDER=arg("--bilder");if(BILDER)fs.mkdirSync(BILDER,{recursive:true});
const TMP=fs.mkdtempSync(path.join(os.tmpdir(),"zusammen-")),KINDER=new Set(),ABLAGEN=[];
process.on("exit",()=>{for(const k of KINDER)try{k.kill("SIGKILL")}catch{}for(const a of ABLAGEN){try{execFileSync("defaults",["delete",a],{stdio:"ignore"})}catch{}fs.rmSync(path.join(os.homedir(),"Library/Preferences",a+".plist"),{force:true})}fs.rmSync(TMP,{recursive:true,force:true})});
for(const s of ["SIGINT","SIGTERM"])process.on(s,()=>process.exit(130));
const start=Date.now();
// Prüfung, Datei, alt, neu, was in der Meldung stehen muss. Alle übrigen waren am Stand vor der Nachbesserung rot.
const ROT=[
["Z3","SchuelerSeite.swift","x.da=false;x.fort=true;merk()","x.da=false;merk()","Bitte noch einmal|von selbst"],
["Z3b","Schueler.swift","else { abgaben[id]!.da = 0 }","","Wert weg"],
["Z3b","SchuelerSeite.swift","else if(x.da&&!(P.da[k]>=x.n)){x.da=false;merk();rueck=1}","","Wert weg"],
["Z5","SchuelerSeite.swift","P.geloest.indexOf(S.g)>=0?w.geloest","true?w.geloest","anderen iPad weiter"],
["Z7","SchuelerSeite.swift","{if(!b.unten&&Date.now()-b.zeit>700)tu()}","{}","Klick ohne Finger"],
["Z9","SchuelerSeite.swift",'if(offen)el("p","hinweis",w.verloren,m);',"","ungesagt"],
["Z11","Schueler.swift",'s!.geloest.insert("\\(ger)/\\(g)")',"","mehr"],
["Z11","Schueler.swift",'if hatWert(g) { return (409, "vergeben") }',"","schon vergeben"],
["Z12","SchuelerSeite.swift",'z===","?P.komma:z,tasten','z,tasten',"Timeout"],
["Z12","SchuelerSeite.swift","f.ganz&&/[.,]/.test(s)","false","Angekommen.*noch einmal ansehen"]];
if(process.argv.includes("--rot")){let n=0;await Promise.all([0,1,2].map(async()=>{let f;while((f=ROT.shift())){const[z,datei,a,neu,muster]=f,o=fs.mkdtempSync(path.join(TMP,"rot-"));for(const d of["Schueler.swift","SchuelerSeite.swift"])fs.copyFileSync(path.join(QUELLE,d),path.join(o,d));
  const s=fs.readFileSync(path.join(o,datei),"utf8");if(s.split(a).length!==2){console.log("FEHLT "+a);n++;continue}fs.writeFileSync(path.join(o,datei),s.replace(a,()=>neu));
  const t=await new Promise(r=>{let t="";const k=spawn(process.execPath,[fileURLToPath(import.meta.url),"--pruefung",z+" "],{env:{...process.env,QUELLE:o}});KINDER.add(k);k.stdout.on("data",d=>t+=d);k.on("exit",()=>{KINDER.delete(k);r(t)})});
  const rot=t.split("\n").find(x=>x.startsWith("ROT  "))||"blieb grün",ok=rot!=="blieb grün"&&new RegExp(muster).test(rot);if(!ok)n++;console.log((ok?"rot wie verlangt  ":"NICHT ROT         ")+(neu.slice(0,30)||"(gestrichen)")+" ← "+a.slice(0,40)+": "+rot)}}));
  console.log(n?n+" nicht wie verlangt":"alle rot, "+Math.round((Date.now()-start)/1000)+" s");process.exit(n?1:0)}
for(const [a,b] of [[QUELLE+"/Schueler.swift","Schueler.swift"],[QUELLE+"/SchuelerSeite.swift","SchuelerSeite.swift"],[hier+"/dauerserver.swift","main.swift"]])fs.copyFileSync(a,path.join(TMP,b));
fs.writeFileSync(path.join(TMP,"App.swift"),"final class RemoteServer {}\n");
execFileSync("swiftc",["-swift-version","5","-target",(process.arch==="arm64"?"arm64":"x86_64")+"-apple-macos14",...["main","App","Schueler","SchuelerSeite"].map(x=>path.join(TMP,x+".swift")),"-o",path.join(TMP,"server")],{stdio:["ignore","ignore","inherit"]});
console.log("     übersetzt in "+Math.round((Date.now()-start)/1000)+" s");

const schlaf=ms=>new Promise(r=>setTimeout(r,ms));function muss(x,t){if(!x)throw new Error(t)}
async function bis(f,t,ms=9000){const e=Date.now()+ms;let l;for(;;){try{l=await f();if(l)return l}catch(x){l=x.message}if(Date.now()>e)throw new Error(t+" (zuletzt: "+String(l).split("\n")[0]+")");await schlaf(40)}}
const freierPort=()=>new Promise(r=>{const s=net.createServer();s.listen(0,"127.0.0.1",()=>{const p=s.address().port;s.close(()=>r(p>65000?p-2000:p))})});
const F=(n,l,o={})=>({n:String(n),l,e:"",min:null,max:null,ganz:false,achse:null,...o});
const wurf={titel:"Würfeln",sprache:"de",komma:",",gesamt:80,mehrfach:false,gruppen:["1","2","3","4","5","6","7"],felder:[1,2,3,4,5,6].map(i=>F(i,"Augenzahl "+i,{min:0,max:80,ganz:true,achse:[0,40]}))};
const GUT=[12,15,9,14,13,17];

// Die Bühne: Regeln aus 04, 2.2 und 3.3, dazu HTTP.md: eine Fassung kleiner oder gleich der vorhandenen wird nur quittiert.
class Buehne{
  constructor(plan){Object.assign(this,{plan,ein:{},leer:[],kam:[],lage:{},stumm:false,seit:new Date().toISOString(),nr:0,w:{},ablage:"typstage-zusammen-"+process.pid+"-"+ABLAGEN.length});ABLAGEN.push(this.ablage)}
  async start(){this.port??=await freierPort();const p=this.p=spawn(path.join(TMP,"server"),{env:{...process.env,PORT:this.port,ABLAGE:this.ablage},stdio:["pipe","pipe","ignore"]});KINDER.add(p);
    readline.createInterface({input:p.stdout}).on("line",z=>{const o=JSON.parse(z);if("nr" in o)this.w[o.nr]?.(o.antwort);else if(o.art==="lage")this.lage=o.daten;else this.nimm(o.daten)});return this}
  sag(o){const nr=++this.nr;return new Promise(r=>{this.w[nr]=r;this.p.stdin.write(JSON.stringify({...o,nr})+"\n")})}
  tu(was,x={}){return this.sag({was,lauf:this.lauf,...x})}
  async oeffne(){const a=await this.sag({was:"oeffne",geleert:this.leer,id:"wurf",k:"7a",seit:this.seit,plan:this.plan,voll:[],bekannt:Object.values(this.ein).filter(e=>e.ab).map(e=>({id:e.ab[0],n:e.ab[1],ger:e.ab[0].slice(0,8),g:e.g}))});
    muss(a.ok,"öffnet nicht: "+JSON.stringify(a));this.lauf=a.lauf;this.code=a.code;this.adresse="http://"+a.adressen[0]+"/";return this}
  nimm(a){this.kam.push(a);if(this.stumm)return;const q=grund=>this.tu("quittung",{id:a.id,n:a.n,...(grund?{grund}:{})}),k=this.plan.mehrfach?a.id:"g:"+a.g,e=this.ein[k];
    if(e?.ab&&e.ab[0]===a.id&&e.ab[1]>=a.n)return q();if(e?.hand)return q("gesperrt");this.ein[k]={g:a.g,roh:a.roh,ab:[a.id,a.n]};q()}
  // Die Lehrkraft leert: Das nennt die Bühne ausdrücklich.
  leere(){this.leer=Object.values(this.ein).filter(e=>e.ab).map(e=>({id:e.ab[0],n:e.ab[1]}));this.ein={};return this.tu("plan",{bekannt:[],geleert:this.leer})}
  tot(){KINDER.delete(this.p);const zu=new Promise(r=>this.p.once("exit",r));this.p.kill("SIGKILL");return zu}
}
async function geraet(b,B,{w=1180,h=820,cx,pfad=B.code,finger=true,sprache="de-DE"}={}){
  const c=cx||await b.newContext({viewport:{width:w,height:h},hasTouch:finger,locale:sprache}),p=await c.newPage();p.setDefaultTimeout(9000);p.fehler=[];p.on("pageerror",e=>p.fehler.push(e.message));
  await p.clock.install();await p.goto(B.adresse+pfad);
  const druck=l=>finger?l.tap():l.click();p.druck=druck;p.lage=()=>p.locator("#lage").innerText();p.wort=(t,ms)=>bis(async()=>{const l=await p.lage();if(l.includes(t))return true;throw Error(l)},"Status nicht „"+t+"“",ms);
  p.kachel=i=>p.locator(".kacheln button").nth(i-1);p.waehle=async i=>{await druck(p.kachel(i));await p.waitForSelector(".feld")};p.knopf=t=>p.locator("main button:visible",{hasText:t});
  p.taste=async s=>{for(const z of s)await druck(p.locator("#tasten button").getByText(z,{exact:true}))};
  p.fuell=async l=>{for(const[i,x]of l.entries()){await druck(p.locator(".feld input").nth(i));await p.waitForFunction(i=>{const a=document.activeElement;return a.id==="f"+i&&a.selectionEnd-a.selectionStart===a.value.length},i);await p.taste([...String(x)])}};
  p.werte=()=>p.locator(".feld input").evaluateAll(l=>l.map(i=>i.value).join("|"));p.ab=()=>druck(p.locator(".fuss .haupt"));p.takt=()=>p.clock.fastForward(5500);
  // n volle Takte: jedes Mal eine beantwortete Abfrage.
  p.takte=async n=>{for(let i=0;i<n;i++){const r=p.waitForResponse(r=>r.url().endsWith("/stand"));await p.takt();await(await r).finished();await schlaf(30)}};
  p.sicht=v=>p.evaluate(v=>{Object.defineProperty(document,"hidden",{configurable:true,get:()=>!v});document.dispatchEvent(new Event("visibilitychange"))},v);
  p.sauber=()=>muss(!p.fehler.length,"Fehler in der Seite: "+p.fehler.join(" / "));p.bild=async n=>{if(BILDER)await p.screenshot({path:path.join(BILDER,"echt-"+n+".png")})};return p}
const ein=(B,g)=>B.ein["g:"+g]?.roh["1"];

const P={
"Z1 Takt lässt das Formular stehen":async(b,B)=>{
  const p=await geraet(b,B);await p.waehle(1);await p.evaluate(()=>{window.neu=0;new MutationObserver(l=>{if(l.some(x=>x.removedNodes.length))neu++}).observe(document.getElementById("m"),{childList:true})});
  await p.druck(p.locator("#f0"));await schlaf(60);await p.taste("1");await p.takte(6);await p.taste("2");const w=await p.werte();
  const n=await p.evaluate(()=>neu);muss(w==="12|||||"&&!n,"Ziffern im falschen Feld oder neu gebaut: "+w+", "+n+" Neubauten");
  await p.fuell([12,15,9,14,13,11]);await p.ab();await p.takte(5);muss((await p.locator(".fuss").innerText()).includes("Stimmt so, abgeben"),"Rückfrage verschwindet");await p.bild("frage");
  await p.fuell([12,15,9,14,13]);await p.druck(p.locator("#f5"));await p.taste("⌫");await p.ab();await p.takte(5);muss((await p.locator(".falsch .hinweis").innerText()).includes("Bitte eine Zahl"),"Hinweis verschwindet");
  await p.taste("17");await p.ab();await p.wort("Angekommen (Gruppe 1)");await p.locator("#f0").focus();await p.takte(5);muss(await p.evaluate(()=>document.activeElement.id)==="f0"&&!await p.evaluate(()=>neu),"Fokus nach Angekommen weg");p.sauber()},

"Z2 App abgestürzt, ältere Fassung auf der Platte":async(b,B)=>{
  const p=await geraet(b,B);await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");const platte=structuredClone(B.ein),code=B.code;
  await p.fuell([10,17]);await schlaf(1000);await p.ab();await p.wort("Angekommen");muss(ein(B,3)==="10","Änderung kam nicht an");
  await B.tot();B.ein=platte;await B.start();await B.oeffne();muss(B.code===code,"anderer Code nach dem Absturz");
  await bis(async()=>{await p.takt();return ein(B,3)==="10"},"Bühne behält "+ein(B,3)+", iPad sagt "+JSON.stringify(await p.lage()));await p.wort("Angekommen (Gruppe 3)");muss(B.ein["g:3"].ab[1]===2,"Fassung falsch");p.sauber()},

"Z3 nur die Bühne abgestürzt, ältere Fassung":async(b,B)=>{
  const p=await geraet(b,B);await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");const platte=structuredClone(B.ein);
  await p.fuell([10,17]);await schlaf(1000);await p.ab();await p.wort("Angekommen");B.ein=platte;await B.oeffne();
  await bis(async()=>{await p.takt();return ein(B,3)==="10"},"Bühne behält die ältere Fassung, iPad sagt "+JSON.stringify(await p.lage()));await p.wort("Angekommen");
  // Geleertes kommt dagegen nie von selbst zurück.
  await B.leere();const n=B.kam.length;await p.takt();await p.wort("Bitte noch einmal abgeben");await p.takte(2);muss(B.kam.length===n,"Geleertes kommt von selbst zurück");p.sauber()},

"Z3b erste Abgabe bestätigt, dann Absturz vor dem Sichern":async(b,B)=>{
  const p=await geraet(b,B),q=await geraet(b,B);await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");B.ein={};await B.oeffne();
  await bis(async()=>{await p.takt();return ein(B,3)==="12"},"nur die Bühne abgestürzt: Wert weg, iPad sagt "+JSON.stringify(await p.lage()));await p.wort("Angekommen");
  const code=B.code;await B.tot();B.ein={};await B.start();await B.oeffne();muss(B.code===code,"anderer Code");
  await bis(async()=>{await p.takt();return ein(B,3)==="12"},"ganze App abgestürzt: Wert weg, iPad sagt "+JSON.stringify(await p.lage()));await p.wort("Angekommen");
  // Geleertes bleibt auch über einen Absturz geleert.
  await B.leere();await B.tot();await B.start();await B.oeffne();const n=B.kam.length;await p.takt();await p.wort("Bitte noch einmal abgeben");await p.takte(2);muss(B.kam.length===n,"Geleertes kommt nach dem Absturz zurück");p.sauber();q.sauber()},

"Z4 zwei Gruppen, eine abgelehnt":async(b,B)=>{
  const p=await geraet(b,B);await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Gruppe 3");await p.druck(p.knopf("weitergeben"));await p.waehle(5);await p.fuell(GUT);await schlaf(900);await p.ab();await p.wort("Gruppe 5");
  B.ein["g:5"]={g:5,hand:1,roh:{}};await p.fuell([10,17]);await schlaf(900);await p.ab();await p.wort("Lehrkraft hat euren Wert");await p.bild("gesperrt");await p.reload();await p.wort("Lehrkraft hat euren Wert");
  muss(await p.knopf("Andere Gruppe").count(),"kein Weg zur Gruppenwahl: "+await p.locator("main button:visible").allInnerTexts());await p.druck(p.knopf("Andere Gruppe"));await p.waehle(3);
  await p.fuell([11,16]);await p.ab();await bis(()=>ein(B,3)==="11","Gruppe 3 kann nicht mehr ändern");
  await B.leere();await p.takt();await p.wort("noch einmal abgeben");muss(await p.knopf("Andere Gruppe").count(),"nach dem Leeren kein Weg zur Gruppenwahl");p.sauber()},

"Z5 iPad gelöst, kein anderes da":async(b,B)=>{
  const p=await geraet(b,B),q=await geraet(b,B);await p.waehle(3);await p.fuell([12,15]);await B.tu("loese",{g:3});await p.takt();await p.wort("Gruppe 3 geht auf diesem iPad nicht mehr");
  muss((await p.kachel(3).innerText()).includes("geht hier nicht"),"Kachel: "+await p.kachel(3).innerText());await p.bild("geloest");await p.druck(p.kachel(3));await schlaf(300);await p.wort("geht auf diesem iPad nicht mehr");
  // Ein anderes übernimmt wirklich: Dann heißt es auch so.
  await p.waehle(4);await q.druck(q.kachel(4));await q.druck(q.knopf("Ja, hier"));await q.waitForSelector(".feld");await p.takt();await p.wort("Gruppe 4 macht jetzt auf einem anderen iPad weiter");p.sauber();q.sauber()},

"Z6 Aufwachen ohne WLAN":async(b,B)=>{
  const p=await geraet(b,B);await p.waehle(3);await p.fuell([12,15]);await p.route("**/stand",r=>r.abort());await p.takt();await schlaf(150);await p.sicht(false);await p.clock.fastForward(240000);await p.sicht(true);await schlaf(250);
  const l=await p.lage();muss(!/neuer? Code/i.test(l),"fordert sofort zum Neuscannen auf: "+l);await p.clock.fastForward(22000);await p.wort("ode vorn?");await p.unroute("**/stand");await p.clock.fastForward(12000);await bis(async()=>!await p.lage(),"Ausfall bleibt stehen");p.sauber()},

"Z7 langer Druck":async(b,B)=>{
  const c=await chromium.launch({channel:"chrome"});try{
  const lang=async(p,wo)=>{const r=await p.locator("#t5").boundingBox(),x=r.x+20,y=r.y+20;
    if(wo==="Finger"){const s=await p.context().newCDPSession(p);await s.send("Input.dispatchTouchEvent",{type:"touchStart",touchPoints:[{x,y}]});await schlaf(900);await s.send("Input.dispatchTouchEvent",{type:"touchEnd",touchPoints:[]})}
    else{await p.mouse.move(x,y);await p.mouse.down();await schlaf(900);await p.mouse.up()}await schlaf(200);return p.werte()};
  await Promise.all([[b,"Maus",2],[c,"Maus",3],[c,"Finger",4]].map(async([br,wo,g])=>{const p=await geraet(br,B,{finger:wo==="Finger"});await p.waehle(g);await p.clock.resume();const w=await lang(p,wo);muss(w==="5|||||",wo+" in "+br.browserType().name()+" 0,9 s: "+w);
    await schlaf(800);await p.locator("#t6").evaluate(k=>k.click());muss(await p.werte()==="56|||||","Klick ohne Finger (VoiceOver) tippt nicht: "+await p.werte());p.sauber()}))}finally{await c.close()}},

"Z8 Statuszeile springt nicht":async(b,B)=>{
  await Promise.all([[1180,820],[820,1180],[600,1180],[390,844],[844,390],[375,667]].map(async([w,h],i)=>{const p=await geraet(b,B,{w,h});await p.waehle(i+1);const y=()=>p.evaluate(()=>[document.getElementById("lage").offsetHeight,document.querySelector("main").getBoundingClientRect().top].join()),y0=await y();
    await p.fuell(GUT);await p.ab();await p.wort("Angekommen");const y1=await y();await p.route("**/stand",r=>r.abort());await p.route("**/abgabe",r=>r.abort());await p.druck(p.locator("#f0"));await schlaf(60);await p.taste("10");await p.druck(p.locator("#f1"));await schlaf(60);await p.taste("17");await p.ab();await p.wort("gemerkt");const y2=await y();
    await p.clock.fastForward(22000);await p.wort("ode");await bis(async()=>/neuer code/i.test(await p.lage()),"Hinweis fehlt");const y3=await y();await p.bild("ohne-netz-"+w+"x"+h);muss(new Set([y0,y1,y2,y3]).size===1,`${w}x${h}: ${[y0,y1,y2,y3].join(" → ")}`);p.sauber()}))},

"Z9 Schluss mit Unterwegsgebliebenem":async(b,B)=>{
  const p=await geraet(b,B),q=await geraet(b,B),r=await geraet(b,B);await q.waehle(2);await q.fuell(GUT);await q.ab();await q.wort("Angekommen");
  for(const[x,g]of[[p,3],[r,4]]){await x.waehle(g);await x.fuell(GUT);await x.route("**/abgabe",r=>r.abort());await x.route("**/stand",r=>r.abort());await x.ab();await x.wort("gemerkt")}
  await B.tu("beende");for(const x of[p,r]){await x.unroute("**/abgabe");await x.unroute("**/stand")}await r.reload();await p.clock.fastForward(9000);await q.takt();
  for(const x of[p,q,r])await x.wort("Geschlossen");muss(!B.ein["g:3"],"kam doch an");for(const x of[p,r])muss((await x.locator("#m").innerText()).includes("vielleicht nicht angekommen"),"Verlust bleibt ungesagt: "+await x.locator("#m").innerText());
  await p.bild("verloren");muss(!(await q.locator("#m").innerText()).includes("vielleicht"),"sagt es auch, wenn alles da ist");for(const x of[p,q,r]){muss(await x.evaluate(()=>localStorage.length)===0,"Speicher nicht leer");x.sauber()}},

"Z10 zwei Tabs nebeneinander":async(b,B)=>{
  const p=await geraet(b,B);await p.waehle(3);await p.fuell(GUT);await p.ab();await p.wort("Angekommen");const q=await geraet(b,B,{cx:p.context()});await q.wort("Angekommen");
  await p.fuell([10,17]);await schlaf(900);await p.ab();await bis(()=>ein(B,3)==="10","erster Tab kommt nicht an");await p.wort("Angekommen");
  await q.fuell([11,16]);await schlaf(900);await q.ab();if(await q.locator(".fuss .hinweis").innerText()){await q.clock.fastForward(700);await q.ab()}await q.wort("Angekommen");
  await bis(()=>ein(B,3)==="11","zweiter Tab liest „Angekommen“, Bühne hat "+ein(B,3),4000);await bis(async()=>(await p.werte()).startsWith("11|16|"),"erster Tab zeigt den alten Wert");await p.wort("Angekommen");p.sauber();q.sauber()},

"Z11 sieben Gruppen, Wechsel, Schluss":async(b,B)=>{
  const l=await Promise.all([1,2,3,4,5,6,7].map(async g=>{const p=await geraet(b,B);await p.waehle(g);await p.fuell([g,20,20,20,10,10-g]);await p.ab();await p.wort("Angekommen (Gruppe "+g+")");return p}));
  muss([1,2,3,4,5,6,7].every(g=>ein(B,g)===String(g)),"Werte fehlen");await bis(()=>B.lage.belegt?.join()==="1,2,3,4,5,6,7","Lage: "+JSON.stringify(B.lage.belegt));
  const q=await geraet(b,B,{pfad:""});await q.fill("#code",B.code.slice(0,3).toLowerCase()+"-"+B.code.slice(3));await q.druck(q.knopf("Weiter"));await q.waitForSelector(".kacheln");await q.druck(q.kachel(3));await q.wort("schon vergeben");await q.bild("vergeben");
  await B.tu("loese",{g:3});await q.waehle(3);await q.fuell(GUT);await q.ab();await q.wort("Angekommen");muss(ein(B,3)==="12","neues Gerät kommt nicht durch");await l[2].takt();await l[2].wort("geht auf diesem iPad nicht mehr");
  await B.tu("beende");for(const p of[...l,q]){await p.takt();await p.wort("Geschlossen");p.sauber()}},

"Z12 mehrere Werte, Zahlen, Sprachen":async(b,B0)=>{
  for(const[sp,an,gz,na]of[["de","Angekommen","ganze Zahl","Nächster Wert"],["en","Received","whole number","Next value"],["fr","Bien reçu","nombre entier","Valeur suivante"]]){const k=sp==="en"?".":",";
    const B=await(await new Buehne({...wurf,sprache:sp,komma:k,gesamt:null,gruppen:null,mehrfach:true,felder:[F("t","T",{e:"°C"}),F("a","N",{ganz:true,min:0})]}).start()).oeffne();
    const p=await geraet(b,B,{finger:false,w:820,h:1180});await p.waitForSelector(".feld");
    await p.taste(["−","3",k,"5"]);await p.druck(p.locator("#f1"));await schlaf(60);await p.keyboard.type("2,0");await p.ab();await bis(async()=>(await p.locator(".falsch .hinweis").innerText()).includes(gz),sp+": Ganzzahl mit Komma geht durch");
    await p.keyboard.press("Meta+a");await p.keyboard.type("4");await p.ab();await p.wort(an);muss(JSON.stringify(Object.values(B.ein).map(e=>[e.roh.t,e.roh.a]))===JSON.stringify([["−3"+k+"5","4"]]),sp+": "+JSON.stringify(B.ein));
    await p.druck(p.knopf(na));await p.keyboard.type("1.5");await p.keyboard.press("Enter");await p.keyboard.type("7");await schlaf(900);await p.keyboard.press("Enter");await p.keyboard.press("Enter");await p.wort(an);muss(Object.keys(B.ein).length===2,sp+": zweiter Wert fehlt");await p.bild("mehrere-"+sp);p.sauber();await B.tot()}},
};
const b=await webkit.launch(),liste=Object.keys(P).filter(x=>!nurP||x.includes(nurP));let schlecht=0;console.log("     webkit "+b.version());
await Promise.all([0,1,2,3].map(async()=>{let n;while((n=liste.shift())){const t=Date.now(),B=new Buehne(structuredClone(wurf));let f="";
  try{await(await B.start()).oeffne();await Promise.race([P[n](b,B),schlaf(60000).then(()=>{throw Error("dauert über 60 s")})])}catch(e){f=String(e.message).split("\n")[0];schlecht++}finally{await B.tot()}
  console.log((f?"ROT  ":"ok   ")+n+(f?": "+f:"")+"  "+(Date.now()-t)+" ms")}}));
await b.close();console.log((schlecht?schlecht+" ROT":"alles wie verlangt")+", "+Math.round((Date.now()-start)/1000)+" s");process.exit(schlecht?1:0);
