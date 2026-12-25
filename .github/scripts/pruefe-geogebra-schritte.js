// Exercise the real deck/navigation/bridge, replacing only the external applet.
const {starte,schlaf}=require('./decklauf/cdp.js');
const {execFileSync}=require('child_process');
const fs=require('fs'),os=require('os'),path=require('path'),assert=require('assert');
const root=path.resolve(__dirname,'../..');
const receiver=`<script>window.received=[];addEventListener('message',e=>{let d=e.data;if(!d||!d.typstage||!d.jobs)return;if(d.reset)received=[];received.push(...d.jobs)});let n=0,ruf=setInterval(()=>{if(n++>200||frameElement.dataset.live==='1')clearInterval(ruf);else parent.postMessage({typstage:1,ready:1},'*')},100);</script>`;

// The other decks that put bullets beside a driven frame, and the first example
// of the German manual, taken out of the manual itself. One row: the deck, the
// bridge, which slide carrying it, and per job the bullet it belongs to. The job
// has to arrive on the very step on which that bullet does.
const cmd=t=>`(j.cmd||[]).some(c=>c.startsWith(${JSON.stringify(t)}))`;
const tween=(n,to)=>`j.tween?.name===${JSON.stringify(n)}&&Math.abs(j.tween.to-(${to}))<1e-6`;
const an=o=>`j.vis?.on===true&&j.vis.objects.includes(${JSON.stringify(o)})`;
const NEBENEINANDER=[
 ['geogebra','Remote controlled',{'a set to -2':['j.set?.a===-2',2],'the colour of the slide':['j.style?.color&&j.style.thickness===4',3]}],
 ['geogebra','Viewport and animation',{'the construction':[cmd('k:'),1],'the viewport':['!!j.view',2],'the point shown':[an('P'),2],'the animation':['j.anim?.playing===true',3]}],
 ['geogebra','Drawing instead of jumping',{'the segment':[tween('t_1',1),1],'the arc':[tween('t_2',1),2],'the arc shown':[an('b'),2],'the triangle':[an('d'),3]}],
 ['tour','bridge lamp',{'first colour':['!!j.color',1],'second colour':['!!j.color',2,1],'third colour':['!!j.color',3,2]}],
 ['tour','bridge circle',{'the travelling point':[tween('t',2.0944),2],'radius and sine':[an('s'),3]}],
 ['handbuch','Parametervariation',{'a = 2.5':[tween('a',2.5),2],'a = 0.35':[tween('a',0.35),3],'a = -1.5':[tween('a',-1.5),4]}],
];
async function nebeneinander(b,tmp,args){
 const buch=fs.readFileSync(path.join(root,'docs/content.typ'),'utf8');
 const beispiel=[...buch.matchAll(/```typ\n([^]*?)```/g)].map(m=>m[1]).find(t=>t.includes('== Parametervariation'));
 assert(beispiel,'the manual still has its first GeoGebra example');
 fs.writeFileSync(path.join(tmp,'handbuch.typ'),beispiel);
 const quelle={geogebra:path.join(root,'examples/geogebra.typ'),tour:path.join(root,'examples/tour.typ'),handbuch:path.join(tmp,'handbuch.typ')};
 const falsch=[];let offen='';
 for(const [deck,folie,jobs] of NEBENEINANDER){
  if(offen!==deck){
   const ziel=path.join(tmp,deck+'.html');
   execFileSync('typst',['compile','--package-path',path.join(tmp,'pkg'),'--root',deck==='handbuch'?tmp:root,quelle[deck],ziel,'--features','html','--format','html'],{stdio:'pipe'});
   // The lamp is the deck's own document, nothing from the net, so it runs as it
   // is: a frame that says hello once, before the deck listens, stays dead.
   if(deck==='tour'){
    const lebt=`document.querySelector('[data-bridge="lamp"] iframe')?.dataset.live==='1'`;
    await b.navigiere('file://'+ziel);
    for(let i=0;i<40&&!await b.ev(lebt);i++)await schlaf(250);
    if(!await b.ev(lebt))falsch.push('tour, bridge lamp: the lamp itself never announced itself');
   }
   fs.writeFileSync(ziel,fs.readFileSync(ziel,'utf8').replace(/srcdoc="[^"]*"/g,'srcdoc="'+args+'"'));
   await b.navigiere('file://'+ziel);
   for(let i=0;i<80&&!await b.ev(`location.pathname.endsWith('/${deck}.html')&&!!window.typstage?.steps?.length`);i++)await schlaf(250);
   await schlaf(500);offen=deck;
  }
  // A slide is found by its bridge, or by its place among the slides with one.
  const n=await b.ev(folie.startsWith('bridge ')
   ?`typstage.slides.findIndex(s=>s.querySelector('[data-bridge="${folie.slice(7)}"]'))`
   :`(()=>{let mit=typstage.slides.map((s,i)=>s.querySelector('.ts-bridged')?i:-1).filter(i=>i>=0);return mit[${NEBENEINANDER.filter(z=>z[0]===deck).findIndex(z=>z[1]===folie)}]})()`);
  assert(n>=0,'find '+folie);
  const erste=await b.ev(`typstage.steps.findIndex(x=>x.slide===${n})`),zahl=await b.ev(`typstage.steps.filter(x=>x.slide===${n}).length`);
  const punkte=[],auftrag={};
  await b.ev(`typstage.goto(${erste},true)`);
  // On a busy machine the frame reports late, and a frame that has not gets nothing.
  for(let i=0;i<80&&!await b.ev(`typstage.slides[${n}].querySelector('.ts-bridged iframe').dataset.live==='1'`);i++)await schlaf(250);
  await schlaf(400);
  for(let k=1;k<=zahl;k++){
   if(k>1){await b.taste('ArrowRight');await schlaf(250)}
   const s=await b.ev(`(()=>{let s=typstage.slides[${n}];return {p:[...s.querySelectorAll('.ts-el[data-on="1"]')].filter(e=>!e.classList.contains('ts-embed')).length,j:s.querySelector('.ts-bridged iframe').contentWindow.received}})()`);
   while(punkte.length<s.p)punkte.push(k);
   for(const name in jobs){
    const [wahl,,ab]=jobs[name],treffer=s.j.filter(j=>new Function('j','return '+wahl)(j));
    // `ab` for jobs that differ only in their content: the so-many-th new one.
    const arten=new Set(treffer.map(j=>JSON.stringify(j)));
    if(arten.size>(ab||0)&&!auftrag[name])auftrag[name]=k;
   }
  }
  for(const name in jobs){
   const satz=punkte[jobs[name][1]-1];
   if(auftrag[name]!==satz)falsch.push(`${deck}, ${folie}: ${name} on step ${auftrag[name]}, its bullet on step ${satz}`);
  }
  console.log(`${deck}, ${folie}: ${Object.keys(jobs).length} jobs against bullets on steps ${punkte.join(', ')}.`);
 }
 assert(!falsch.length,'each job arrives with its bullet:\n'+falsch.join('\n'));
}
(async()=>{
 const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'typstage-ggb-steps-'));let b;
 try {
  const pkg=path.join(tmp,'pkg/preview/typstage');fs.mkdirSync(pkg,{recursive:true});fs.symlinkSync(root,path.join(pkg,'0.7.0'));
  const src=path.join(root,'examples/geogebra-sprecher.typ'),out=path.join(tmp,'deck.html');
  const args=['compile','--package-path',path.join(tmp,'pkg'),'--root',root,src];
  execFileSync('typst',[...args,out,'--features','html','--format','html','--input','typstage-overflow=error'],{stdio:'pipe'});
  execFileSync('typst',[...args,path.join(tmp,'deck.pdf')],{stdio:'pipe'});
  const escaped=receiver.replace(/&/g,'&amp;').replace(/"/g,'&quot;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
  let html=fs.readFileSync(out,'utf8'),count=0;
  html=html.replace(/srcdoc="[^"]*"/g,()=>{count++;return 'srcdoc="'+escaped+'"'});assert.equal(count,2,'two applet receivers');fs.writeFileSync(out,html);
  b=await starte(process.env.CHROME||(process.platform==='darwin'?'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome':'google-chrome'));
  await b.navigiere('file://'+out);await schlaf(500);
  for(const bridge of ['thales','family']){
   const first=await b.ev(`(()=>{let i=typstage.slides.findIndex(s=>s.querySelector('[data-bridge="${bridge}"]'));return typstage.steps.findIndex(x=>x.slide===i)})()`);
   assert(first>=0,'find '+bridge);await b.ev(`typstage.goto(${first},true)`);await schlaf(250);
   async function check(step){
    await schlaf(200);
    const state=await b.ev(`(()=>{let w=document.querySelector('[data-bridge="${bridge}"]'),s=w.closest('.ts-slide'),jobs=w.querySelector('iframe').contentWindow.received;return {bullets:[...s.querySelectorAll('.ts-el[data-on="1"]')].filter(e=>!e.classList.contains('ts-embed')).length,jobs}})()`);
    assert.equal(state.bullets,step-1,bridge+' captions step '+step);
    const cmd=state.jobs.flatMap(j=>j.cmd||[]);
    if(bridge==='thales'){
     assert.equal(cmd.includes('k=Semicircle(A,B)'),step>=2,'semicircle matches first caption');
     assert.equal(cmd.includes('C=Point(k)'),step>=3,'C matches second caption');
     assert.equal(cmd.includes('u=Segment(A,C)'),step>=3,'sides match second caption');
     assert.equal(cmd.includes('w=Angle(A,C,B)'),step>=4,'angle matches third caption');
     assert.equal(state.jobs.some(j=>j.style?.trace===true),step>=5,'trace matches fourth caption');
    }else{
     assert.equal(cmd.includes('f(x)=a*x^2+b'),step>=2,'parabola matches first caption');
     assert.equal(cmd.includes('N=Root(f)'),step>=5,'roots match fourth caption');
    }
   }
   await check(1);
   for(let k=2;k<=5;k++){await b.taste('ArrowRight');await check(k)}
   for(let k=4;k>=1;k--){await b.taste('ArrowLeft');await check(k)}
   await b.ev(`typstage.goto(${first+4},true)`);await check(5);
   console.log(bridge+': captions and bridge jobs agree forward, backward and on direct entry.');
  }
  await nebeneinander(b,tmp,escaped);
 }finally{if(b)await b.ende();fs.rmSync(tmp,{recursive:true,force:true})}
})().catch(e=>{console.error(e);process.exitCode=1});
