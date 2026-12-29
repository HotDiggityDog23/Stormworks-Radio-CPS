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


// IDs are unique inside a System ID, while another system may reuse the same numbers.
const radioOne=C.newRadio({id:600,sysId:5550,alias:'Unit Alpha'});
const radioTwo=C.newRadio({id:600,sysId:5550,alias:'Unit Beta'});
a.ok(C.check(fw,radioOne,[radioTwo]).some(e=>e.lvl==='error'&&e.msg.includes('Radio ID 600')),'duplicate radio IDs in one system are errors');
const consoleOne=C.newConsole({id:600,sysId:5550});
a.ok(C.check(fw,consoleOne,[radioOne]).some(e=>e.lvl==='error'&&e.msg.includes('Radio ID 600')),'radio and console IDs share one pool');
const radioOtherSystem=C.newRadio({id:600,sysId:5551,alias:'Unit Gamma'});
a.ok(!C.check(fw,radioOtherSystem,[radioOne]).some(e=>e.msg.includes('Radio ID 600')),'radio IDs may repeat in different systems');

const siteOne=C.newSite({id:42,sysId:5550,name:'North'});
const siteTwo=C.newSite({id:42,sysId:5550,name:'South'});
a.ok(C.check(fw,siteOne,[siteTwo]).some(e=>e.lvl==='error'&&e.msg.includes('Site ID 42')),'duplicate site IDs in one system are errors');
const siteOtherSystem=C.newSite({id:42,sysId:5551,name:'East'});
a.ok(!C.check(fw,siteOtherSystem,[siteOne]).some(e=>e.msg.includes('Site ID 42')),'site IDs may repeat in different systems');

// Contact names support 20 characters, including hyphens; 21 characters are rejected.
const validContactName='RADIO-UNIT-000000001';
const invalidContactName='RADIO-UNIT-0000000010';
a.equal(validContactName.length,20);
a.equal(invalidContactName.length,21);
const radioWithLongContact=C.newRadio({contacts:[{name:validContactName,id:900}]});
a.ok(!C.check(fw,radioWithLongContact).some(e=>e.at==='contacts'&&e.lvl==='error'),'20-character contact names are valid');
const radioWithTooLongContact=C.newRadio({contacts:[{name:invalidContactName,id:901}]});
a.ok(C.check(fw,radioWithTooLongContact).some(e=>e.at==='contacts'&&e.lvl==='error'),'contact names longer than 20 characters are rejected');

// Imported system files are normalized to the same contact-name limit.
const importedSystem=C.readSystem({
 type:'dmr-system',v:1,sysId:5550,sites:[],
 zones:[{name:'General',ch:[{name:'Channel 1',tg:1,scan:true}]}],
 contacts:[{name:invalidContactName,id:902}],messages:[],pages:[]
});
a.ok(importedSystem,'system file fixture is accepted');
a.equal(importedSystem.contacts[0].name.length,20,'system-file contact names are clamped to 20 characters');
console.log('ok system-scoped IDs and 20-character contacts');

const roundTrip=C.newRadio({id:88,contacts:[{name:validContactName,id:89}]});
a.ok(C.radioScripts(fw,roundTrip).msg.includes(validContactName+'=89'));
a.deepEqual(C.parse(C.toXml(fw,roundTrip)),roundTrip);

