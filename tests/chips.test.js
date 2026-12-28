// Writes one of each chip, reads it back and checks nothing changed.   node tests/chips.test.js
const fs=require('fs'),path=require('path'),a=require('assert');
const web=path.join(__dirname,'..','cps','web');require(path.join(web,'gen.js'));
const C=globalThis.CPS,fw=JSON.parse(fs.readFileSync(path.join(web,'fw.json')));
const S=[C.newSite({id:1,name:'Main'}),C.newSite({id:2,name:'North'})];
S.forEach((s,i)=>{const o=S[1-i];s.links=[{id:o.id,name:'Site '+o.id,ct:o.ct}]});
const sites=S.map(s=>({id:s.id,name:s.name,ct:s.ct,cr:s.cr}));
const radio=C.newRadio({sites});radio.zones.push({name:'Direct',ch:[{name:'TA 1',ta:true,freq:900.5}]});
const chips=[...S,radio,C.newRadio({id:77,alias:'Handheld',sites:[],zones:[{name:'Direct',ch:[{name:'TA 1',ta:true,freq:900.5}]}]}),C.newConsole({sites})];
for(const d of chips){
 a.deepEqual(C.check(fw,d,chips.filter(x=>x!==d)).filter(e=>e.lvl==='error'),[]);
 a.deepEqual(C.parse(C.toXml(fw,d)),d);
 for(const [k,s] of Object.entries(d.type==='radio'?C.radioScripts(fw,d):d.type==='console'?C.consoleScripts(fw,d):{site:C.siteScript(fw,d)}))a.ok(s.length<=C.LIMIT,`${k} is too long`);
 console.log('ok',C.fileName(d))}
