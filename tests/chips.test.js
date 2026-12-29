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

// Name/ID regression coverage: hyphens survive generation and 20-char contacts fit.
const named=C.newRadio({id:88,alias:'RFR-OKTA21',contacts:[{name:'RFR-OKTA21-UNIT-0001',id:89}]});
a.equal(C.clean(named.alias),'RFR-OKTA21');
a.equal(C.clean(named.contacts[0].name),'RFR-OKTA21-UNIT-0001');
a.deepEqual(C.check(fw,named,[]).filter(e=>e.lvl==='error'),[]);
a.ok(C.radioScripts(fw,named).msg.includes('RFR-OKTA21-UNIT-0001=89'));
a.deepEqual(C.parse(C.toXml(fw,named)),named);

// Radio and console IDs share one namespace inside a system.
const duplicateRadio=C.newRadio({id:203,sysId:radio.sysId});
a.ok(C.check(fw,duplicateRadio,[radio]).some(e=>e.lvl==='error'&&e.msg.includes('Radio ID 203')));
const duplicateConsole=C.newConsole({id:radio.id,sysId:radio.sysId});
a.ok(C.check(fw,duplicateConsole,[radio]).some(e=>e.lvl==='error'&&e.msg.includes('Radio ID 203')));
const duplicateSite=C.newSite({id:S[0].id,sysId:S[0].sysId});
a.ok(C.check(fw,duplicateSite,[S[0]]).some(e=>e.lvl==='error'&&e.msg.includes('Site ID 1')));
