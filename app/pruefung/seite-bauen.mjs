// Macht aus seite.html die SchuelerSeite.swift. Mit --pruefe wird nur verglichen, nichts geschrieben.
// Aufruf: node seite-bauen.mjs [--pruefe] [seite.html] [SchuelerSeite.swift]
import fs from "node:fs";import {fileURLToPath} from "node:url";
const hier=fileURLToPath(new URL("./",import.meta.url)),nur=process.argv.includes("--pruefe"),a=process.argv.slice(2).filter(x=>x!=="--pruefe");
const quelle=a[0]||hier+"seite.html",ziel=a[1]||hier+"../Sources/SchuelerSeite.swift";
const s=fs.readFileSync(quelle,"utf8").replace(/\n$/,"");
if(s.includes('"""')||s.includes("\\#")||s.includes("\r")){console.error("Zeichenfolge, die das Swift-Literal bricht");process.exit(1)}
const swift='// Die Eingabeseite der Schülergeräte. Nicht hier ändern: Quelle ist pruefung/seite.html,\n// daraus macht `node pruefung/seite-bauen.mjs` diese Datei.\nlet schuelerSeite = #"""\n'+s+'\n"""#\n';
if(nur){const da=fs.existsSync(ziel)?fs.readFileSync(ziel,"utf8"):"";if(da!==swift){console.error("ROT  SchuelerSeite.swift weicht von seite.html ab");process.exit(1)}console.log("ok   SchuelerSeite.swift gleicht seite.html ("+Buffer.byteLength(s)+" Bytes)")}
else fs.writeFileSync(ziel,swift);
