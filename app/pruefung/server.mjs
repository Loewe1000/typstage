// Kleiner Schülerserver für die Prüfungen der Seite: bildet 04, 3.4 und HTTP.md nach. Nur Loopback, Port 0.
// `regie` verstellt ihn von der Prüfung aus; die Bühne ist hier immer sofort fertig, außer regie.stumm.
import http from "node:http";import fs from "node:fs";
export const CSP="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'";
// Schlüssel in zufälliger Reihenfolge: Darauf darf sich die Seite nicht verlassen.
const misch=x=>Array.isArray(x)?x.map(misch):x&&typeof x==="object"?Object.fromEntries(Object.keys(x).map(k=>[Math.random(),k]).sort((a,b)=>a[0]-b[0]).map(([,k])=>[k,misch(x[k])])):x;
export async function starte(seite,plan,opt={}){
  const R={code:"K7M4QX",plan,zu:false,stumm:false,abstand:opt.abstand??0,hoechst:2,antwort:null,post:[],stand:0,
    besitz:{},abg:{},geleert:{},gesperrt:new Set(),letzte:{},
    loese(g){const b=R.besitz[g];if(b)R.gesperrt.add(b+"/"+g);delete R.besitz[g];for(const k in R.abg)if(R.abg[k].g===g)delete R.abg[k]},leere(){for(const k in R.abg)R.geleert[k]=R.abg[k].n;R.abg={}},
    // Die Bühne stürzte ab, bevor sie sicherte: weg, ohne dass jemand geleert hätte.
    verliere(){R.abg={}}};
  const hatWert=g=>Object.values(R.abg).some(a=>a.g===g&&a.da);
  const zahl=/^[+\-\u2212]?[0-9]{1,9}([.,][0-9]{1,6})?$/;
  function abgabe(ger,o){
    const p=R.plan,k=Object.keys(o);
    if(k.some(x=>!["id","n","g","roh","ja"].includes(x))||("ja" in o&&"roh" in o))return[400,{grund:"form"}];
    if(p.gruppen){const g=o.g;if(!Number.isInteger(g)||g<1||g>p.gruppen.length)return[400,{grund:"gruppe"}];
      if(R.gesperrt.has(ger+"/"+g))return[409,{grund:"vergeben"}];
      const b=R.besitz[g];if(b&&b!==ger){if(hatWert(g))return[409,{grund:"vergeben"}];if(!o.ja)return[409,{grund:"gefragt"}]}
      const mein=Object.keys(R.besitz).map(Number).filter(x=>R.besitz[x]===ger&&x!==g);
      if(b!==ger){for(const x of mein)if(!hatWert(x))delete R.besitz[x];if(mein.filter(hatWert).length>=R.hoechst)return[409,{grund:"zuviele"}]}
      R.besitz[g]=ger}
    else if("g" in o)return[400,{grund:"form"}];
    if(!("roh" in o))return[200,{g:o.g}];
    if(!new RegExp("^"+ger+"-([1-9]|[1-3][0-9]|40)$").test(o.id)||!(o.n>=1&&o.n<=999))return[400,{grund:"form"}];
    if(Object.keys(o.roh).sort().join()!==p.felder.map(f=>f.n).sort().join())return[400,{grund:"form"}];
    for(const f of p.felder){const s=o.roh[f.n],z=+String(s).replace("\u2212","-").replace(",",".");
      const g=typeof s!=="string"||!zahl.test(s)?"zahl":f.ganz&&/[.,]/.test(s)?"ganz":f.min!=null&&z<f.min?"klein":f.max!=null&&z>f.max?"gross":"";
      if(g)return[422,{grund:g,feld:f.n}]}
    const a=R.abg[o.id];if(a){if(a.g!==o.g)return[400,{grund:"form"}];if(o.n<a.n)return[409,{grund:"alt"}];if(o.n===a.da)return[200,{da:true,id:o.id,n:o.n}]}
    if(Date.now()-(R.letzte[ger]||0)<R.abstand)return[429,{grund:"rasch"}];R.letzte[ger]=Date.now();
    if(R.stumm){R.abg[o.id]={n:o.n,da:a?a.da:0,g:o.g,roh:o.roh};return[202,{da:false}]}
    R.abg[o.id]={n:o.n,da:o.n,g:o.g,roh:o.roh};return[200,{da:true,id:o.id,n:o.n}]}
  const srv=http.createServer((q,r)=>{let b="";q.on("data",d=>b+=d);q.on("end",()=>{
    const raus=(s,o,typ="application/json")=>{const t=typ==="application/json"?JSON.stringify(misch(o)):o;
      r.writeHead(s,{"Content-Type":typ,"Content-Length":Buffer.byteLength(t),Connection:"close","Cache-Control":"no-store","X-Content-Type-Options":"nosniff","Referrer-Policy":"no-referrer","Content-Security-Policy":CSP});r.end(t)};
    const t=q.url.split("?")[0].split("/").filter(Boolean),ger=q.headers["x-geraet"]||"";
    if(q.method==="GET"&&t.length<2)return t[0]&&t[0].includes(".")?raus(404,{grund:"form"}):raus(200,fs.readFileSync(seite,"utf8"),"text/html; charset=utf-8");
    if(R.zu||t[0].toUpperCase()!==R.code)return raus(410,{grund:"zu"});
    if(!/^[a-z0-9]{8}$/.test(ger))return raus(400,{grund:"form"});
    if(q.method==="GET"&&t[1]==="stand"){R.stand++;const v=[],m=[],l=[];const p=R.plan;
      for(let g=1;p.gruppen&&g<=p.gruppen.length;g++){if(R.gesperrt.has(ger+"/"+g))l.push(g);if(R.besitz[g]===ger)m.push(g);else if(R.besitz[g]||R.gesperrt.has(ger+"/"+g))v.push(g)}
      const da={};for(const k in R.abg)if(k.startsWith(ger+"-")&&R.abg[k].da)da[k]=R.abg[k].da;
      const geleert=Object.fromEntries(Object.entries(R.geleert).filter(([k])=>k.startsWith(ger+"-")));
      return raus(200,{...p,vergeben:v,meine:m,geloest:l,da,geleert})}
    if(q.method==="POST"&&t[1]==="abgabe"){let o;try{o=JSON.parse(b)}catch{return raus(400,{grund:"form"})}
      if(!String(q.headers["content-type"]).startsWith("application/json"))return raus(400,{grund:"form"});
      R.post.push(o);const x=R.antwort&&R.antwort(o,ger)||abgabe(ger,o);return raus(...x)}
    raus(405,{grund:"form"})})});
  const lausche=p=>new Promise((j,n)=>{srv.once("error",n);srv.listen(p,"127.0.0.1",j)});
  await lausche(0);R.port=srv.address().port;R.adresse="http://127.0.0.1:"+R.port+"/";
  R.weg=()=>new Promise(j=>{srv.close(j);srv.closeAllConnections()});R.wieder=()=>lausche(R.port);
  return R}
const f=(n,l,o={})=>({n,l,e:"",min:0,max:80,ganz:true,achse:null,...o});
export const plaene={
  wuerfel:{titel:"Würfeln",sprache:"de",komma:",",gesamt:80,mehrfach:false,gruppen:["1","2","3","4","5","6","7"],
    felder:[1,2,3,4,5,6].map(i=>f(String(i),"Augenzahl "+i))},
  messen:{titel:"Schwingdauer eines Pendels",sprache:"de",komma:",",gesamt:null,mehrfach:true,gruppen:null,
    felder:[f("l","Länge",{e:"cm",ganz:false,max:null,achse:[0,60]}),f("t","Dauer",{e:"s",ganz:false,min:null,max:100,achse:[0,3]})]}};
