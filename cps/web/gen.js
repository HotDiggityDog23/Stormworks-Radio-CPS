// Codeplug <-> Stormworks microcontroller
(function(root){
'use strict';
const LIMIT=8096, MARK='DMR CPS';
const ACTIONS=['Zone list','Scan on/off','High/low power','Emergency','Contacts','Volume','Backlight','Night mode','Unassigned','Messages','Page list','Site search'],LAB=['Zone','Scan','Pwr','Emrg','Cntct','Vol','Light','Night','','Msgs','Page','Site'];
const esc=s=>String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
const escA=s=>esc(s).replace(/"/g,'&quot;');
const unesc=s=>s.replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&quot;/g,'"').replace(/&apos;/g,"'").replace(/&amp;/g,'&');
const clean=s=>String(s==null?'':s).replace(/[^A-Za-z0-9 .\-\/:()!+#']/g,'').replace(/[#']/g,'').replace(/\s+/g,' ').trim();
const num=(v,d)=>{v=Number(v);return Number.isFinite(v)?v:(d||0)};
const fill=(t,o)=>t.replace(/@([A-Z0-9]+)@/g,(m,k)=>k in o?String(o[k]):m);
class MC{
 constructor(name,desc,w,l){Object.assign(this,{name,desc,w,l,n:0,N:[],C:[],B:[],slot:0})}
 nid(){return ++this.n}
 node(label,ty,out,desc,src,ni,at){
  const i=this.nid(),c=at==null?this.slot++:at,x=c%this.w,z=Math.floor(c/this.w);
  this.N.push([i,label,ty,out,desc,x,z]);
  const bt={0:0,1:2,5:4,6:6}[ty]+(out?1:0),k=this.B.filter(b=>b[4]===out).length;
  this.B.push([bt,i,[out?12:-8,6-k*.75],src==null?'':`<in1 component_id="${src}"${ni?` node_index="${ni}"`:''}/>`,out]);return i}
 comp(t,attr,pos,ins,inc,id,extra){
  const i=id||this.nid();
  this.C.push([t,i,attr,pos,(inc?`<inc component_id="${inc}"/>`:'')+(ins||[]).map((v,k)=>Array.isArray(v)?`<in${k+1} component_id="${v[0]}" node_index="${v[1]}"/>`:`<in${k+1} component_id="${v}"/>`).join('')]);return i}
 rn(s,ch,pos){return this.comp(31,ch>1?` i="${ch-1}"`:'',pos,[s])}
 rb(s,ch,pos){return this.comp(29,ch>1?` i="${ch-1}"`:'',pos,[s])}
 lua(code,ins,pos,id){if(code.includes("'"))throw Error('quote in script');return this.comp(56,` script='${esc(code)}'`,pos,ins,null,id)}
 xml(){
  const P=p=>'<pos'+(p[0]?` x="${p[0]}"`:'')+(p[1]?` y="${p[1]}"`:'')+'/>',ct=t=>t?`<c type="${t}">`:'<c>';
  const o=[`<?xml version="1.0" encoding="UTF-8"?>\n<microprocessor name="${escA(this.name)}" description="${escA(this.desc)}" width="${this.w}" length="${this.l}" id_counter="${this.n}" id_counter_node="${this.N.length}">\n\t<nodes>`];
  this.N.forEach(([i,l,ty,out,d,x,z],k)=>{const q=(x?` x="${x}"`:'')+(z?` z="${z}"`:'');
   o.push(`\t\t<n id="${k+1}" component_id="${i}">\n\t\t\t<node label="${escA(l)}"${out?'':' mode="1"'}${ty?` type="${ty}"`:''} description="${escA(d)}">${q?`<position${q}/>`:''}</node>\n\t\t</n>`)});
  o.push('\t</nodes>\n\t<group>\n\t\t<data>\n\t\t\t<inputs/>\n\t\t\t<outputs/>\n\t\t</data>\n\t\t<components>');
  this.C.forEach(([t,i,a,p,n])=>o.push(`\t\t\t${ct(t)}\n\t\t\t\t<object id="${i}"${a}>${P(p)}${n}</object>\n\t\t\t</c>`));
  o.push('\t\t</components>\n\t\t<components_bridge>');
  this.B.forEach(([t,i,p,n])=>o.push(`\t\t\t${ct(t)}\n\t\t\t\t<object id="${i}">${P(p)}${n}</object>\n\t\t\t</c>`));
  o.push('\t\t</components_bridge>\n\t\t<groups/>\n\t\t<component_states>');
  this.C.forEach(([t,i,a,p,n],k)=>o.push(`\t\t\t<c${k} id="${i}"${a}>${P(p)}${n}</c${k}>`));
  o.push('\t\t</component_states>\n\t\t<component_bridge_states>');
  this.B.forEach(([t,i,p,n],k)=>o.push(`\t\t\t<c${k} id="${i}">${P(p)}${n}</c${k}>`));
  o.push('\t\t</component_bridge_states>\n\t\t<group_states/>\n\t</group>\n</microprocessor>\n');return o.join('\n')}
}
const sep=(a,f)=>a.map(f).join('|');
const label=(r,k)=>k>300?clean(r.messages[k-301]).slice(0,5):k>200?clean((r.pages[k-201]||{}).name).slice(0,5):k>100?clean((r.contacts[k-101]||{}).name).slice(0,5):LAB[k-1]||'';
function radioScripts(fw,r){
 const zones=r.zones.map(z=>clean(z.name)+z.ch.map(c=>'|'+clean(c.name)+(c.ta?'*'+num(c.freq):(c.scan===false?'~':'=')+num(c.tg))).join('')).join(';'),cons=sep(r.contacts,c=>clean(c.name)+'='+num(c.id)),keys=r.keys.map(k=>num(k,9)),longs=r.longKeys.map(k=>num(k,9));
 const opts=[Math.min(num(r.startZone,1),r.zones.length)||1,1,num(r.volume,10),num(r.backlight,4),r.night?1:0,r.spawnOn?1:0,num(r.ignition,1),...keys,...longs].join(',');
 return{lcd:fill(fw.lcd,{ALIAS:clean(r.alias),WELCOME:clean(r.welcome||'XPR 5550e'),ZONES:zones,CONTACTS:cons,SITES:sep(r.sites,s=>clean(s.name)+'='+num(s.id)),LABELS:keys.map(k=>`"${label(r,k)}"`).join(','),OPTS:opts}),
  bar:fill(fw.bar,{ALIAS:clean(r.alias),WELCOME:clean(r.welcome||'XPR 5550e'),SITES:sep(r.sites,s=>clean(s.name)+'='+num(s.id))}),
  msg:fill(fw.msg,{CONTACTS:cons,SITES:sep(r.sites,s=>clean(s.name)+'='+num(s.id)),MSGS:sep(r.messages,clean),PAGES:sep(r.pages,p=>clean(p.name)+'='+num(p.id)),PAGERX:r.pages.filter(p=>p.rx).map(p=>num(p.id)).join(','),PAGESEC:num(r.pageSec,10),PAGETX:!!r.pageTx}),
  modem:fill(fw.modem,{ME:num(r.id),SYS:num(r.sysId),TOT:num(r.tot,60),RT:num(r.roam,50)/100,EM:num(r.emgMic,10),SITES:r.sites.map(s=>`{${num(s.id)},${num(s.ct)},${num(s.cr)}}`).join(',')||'{0,0,0}'}),face:fw.face}
}
const radioFile=r=>'XPR '+(clean(r.alias).replace(/[\/:!+().]/g,'')||'Radio')+' '+num(r.id);
const siteFile=s=>'DMR Site '+num(s.id)+' '+clean(s.name).replace(/[\/:!+().]/g,'');
function radioXml(fw,r){
 const s=radioScripts(fw,r),m=new MC(radioFile(r),`${MARK} radio ${num(r.id)}`,3,6);
 const a=m.node('Touch',5,false,'Composite from the monitor.'),b=m.node('Antenna Data In',5,false,'Composite out of the antenna.'),
 c=m.node('Signal',1,false,'Signal strength from the antenna. Needed for roaming.'),d=m.node('PTT',0,false,'Mic PTT button. Holding the mic jack on screen also works.'),e=m.node('Ignition',0,false,'Ignition sense.');
 const ph=m.nid(),uid=m.nid(),bid=m.nid(),ant=[];
 [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,23,27,28,29,30].forEach((k,i)=>ant.push(m.rn(b,k,[-6.5,10-i*.5])));
 const tx=m.rn(a,3,[-6.5,-1.5]),ty=m.rn(a,4,[-6.5,-2]),tb=m.rb(a,1,[-6.5,-2.5]);
 const fb=[1,2,3,4].map((k,i)=>m.rb(uid,k,[-6.5,-3-i*.5])),bz=m.rb(bid,1,[-6.5,-5]),fn=[4,6,7].map((k,i)=>m.rn(uid,k,[-6.5,-5.5-i*.5])),gn=[1,2,3].map((k,i)=>m.rn(bid,k,[-6.5,-7-i*.5])),th=m.rn(a,2,[-6.5,-8.5]);
 m.comp(41,' count="9"',[-4,-2],[tb,d,e,...fb,bz,m.rb(uid,8,[-6.5,-9])],null,ph);
 const w=m.comp(40,' count="32"',[-2,4],[...ant,tx,ty,c,...fn,...gn,th],ph),md=m.lua(s.modem,[w],[0,4]),fc=m.lua(s.face,[md],[2,5.5]);
 m.lua(s.lcd,[md,[fc,1]],[4,4],uid);const br=m.lua(s.bar,[uid,[uid,1]],[5,5.5]);m.lua(s.msg,[uid,[br,1]],[5.5,4],bid);
 m.node('Monitor',6,true,'Video to the 320x160 screen or the multiplayer DMR screen.',bid,1);
 m.node('Antenna Data Out',5,true,'Composite into the antenna.',md);
 m.node('Transmit',0,true,'Antenna transmit.',m.rb(md,10,[9,3]));
 m.node('Frequency',1,true,'Antenna frequency.',m.rn(md,12,[9,2.5]));
 m.node('Volume',1,true,'Volume 0-1.',m.rn(uid,1,[9,2]));
 m.node('Talk Permit Tone',0,true,'Buzzer: about half a second when the system grants the call.',m.rb(md,7,[9,1.5]));
 m.node('Busy Tone',0,true,'Buzzer: busy, denied, or no site.',m.rb(md,8,[9,1]));
 m.node('Emergency Tone',0,true,'Buzzer: on while another radio has an emergency up.',m.rb(md,9,[9,.5]));
 m.node('Data Out',5,true,'Bool 1 power, 2 PTT, 3 emergency, 4 scan, 5 high power, 6 RX, 7 TX, 8 talkaround. Number 1 volume, 2 zone, 3 channel, 4 target (the frequency on talkaround), 5 contact ID.',uid);
 m.node('Alert Tone',0,true,'Buzzer: new message, or a call alert until it is answered.',m.rb(bid,2,[9,0]));
 m.node('Page Relay',0,true,'On when this radio is paged. For the page tone, station lights or doors.',m.rb(bid,3,[9,-.5]),0,0);
 [['Startup Tone','when the radio turns on',14,15],['Menu Tone 1','on a button press',15,16],['Menu Tone 2','on Back',16,17],['Scan On Tone','when scan turns on',17,5],['Scan Off Tone','when scan turns off',18,6]].forEach(([n,t,c,at],i)=>m.node(n,0,true,`Buzzer: ${t}.`,m.rb(md,c,[9,-1-i*.5]),0,at));
 return m.xml()}
function siteScript(fw,s){
 return fill(fw.site,{SYS:num(s.sysId),SITEID:num(s.id),NAME:clean(s.name),HANG:num(s.hang,3),NV:num(s.nv,2),EMGMIN:num(s.emgMin,10),CT:num(s.ct),CR:num(s.cr),V1T:num(s.v1t),V1R:num(s.v1r),V2T:num(s.v2t),V2R:num(s.v2r),LINKS:s.links.map(l=>`{${num(l.id)},${num(l.ct)}}`).join(','),ACCESS:s.restrict?s.access.map(a=>num(a.id)).join(',')||'0':''})}
function siteXml(fw,s){
 const q=new MC(siteFile(s),`${MARK} site ${num(s.id)}`,3,5);
 const inp=['Control RX','Voice 1 RX','Voice 2 RX'].map(n=>q.node(n,5,false,`Composite out of the ${n} antenna.`)),on=q.node('Site On',0,false,'Turns the site on.');
 const lk=q.node('Link RX',5,false,'Composite out of the Link RX antenna. Only needed when this site is linked to others.',null,0,4),rd=[];let y=10;
 const add=(s,L)=>L.forEach(k=>rd.push(q.rn(s,k,[-6.5,(y-=.5)])));
 add(inp[0],[13,14,15,16,17,18]);add(inp[1],[13,14,16,17]);add(inp[2],[13,14,16,17]);add(lk,[2,20,3,4,5,6,8,9,10,11,21,15,23,27,28,29,30,32]);
 const bw=q.comp(41,' count="1"',[-4,-2],[on]),w=q.comp(40,' count="32"',[-2,4],rd,bw),L=q.lua(siteScript(fw,s),[w],[0,4]);
 q.node('TX Data',5,true,'Composite into all three TX antennas.',L,0,3);q.slot=5;
 ['Control','Voice 1','Voice 2'].forEach((n,k)=>q.node(n+' Transmit',0,true,`Transmit on the ${n} TX antenna.`,q.rb(L,k+1,[5,3.5-k*.5])));
 [['Control TX',18],['Control RX',19],['Voice 1 TX',22],['Voice 1 RX',24],['Voice 2 TX',31],['Voice 2 RX',25]].forEach(([n,c],k)=>q.node(n+' Freq',1,true,`Frequency of the ${n} antenna.`,q.rn(L,c,[5,2-k*.5])));
 q.node('Status Monitor',6,true,'Optional 64x64 or larger monitor.',L,1);
 q.node('Link RX Freq',1,true,'Frequency of the Link RX antenna.',q.rn(L,26,[5,-1]),0,0);
 return q.xml()}
function consoleScripts(fw,c){
 const o={SITES:sep(c.sites,s=>clean(s.name)+'='+num(s.id)),CONTACTS:sep(c.contacts,x=>clean(x.name)+'='+num(x.id)),TGS:sep(c.groups,x=>clean(x.name)+'='+num(x.id)),PAGES:sep(c.pages,x=>clean(x.name)+'='+num(x.id)),MSGS:sep(c.messages,clean),NAME:clean(c.name),ME:num(c.id),VOL:num(c.volume,6)};
 return{cmodem:fill(fw.cmodem,{ME:num(c.id),SYS:num(c.sysId),TOT:num(c.tot,120),RT:num(c.roam,50)/100,PRI:c.priority?2:1,AON:!!c.alwaysOn,SITES:c.sites.map(s=>`{${num(s.id)},${num(s.ct)},${num(s.cr)}}`).join(',')}),cmain:fill(fw.cmain,o),cunit:fill(fw.cunit,o),clog:fill(fw.clog,o)}}
const consoleFile=c=>'DMR Console '+(clean(c.name).replace(/[\/:!+().]/g,'')||'Dispatch')+' '+num(c.id);
function consoleXml(fw,c){
 const s=consoleScripts(fw,c),m=new MC(consoleFile(c),`${MARK} console ${num(c.id)}`,3,5);
 const a=m.node('Touch',5,false,'Touch output of the console screen.'),b=m.node('Antenna Data In',5,false,'Composite out of the antenna.'),g=m.node('Signal',1,false,'Signal strength from the antenna. Needed for roaming.'),d=m.node('PTT',0,false,'Mic, foot switch or button. The TALK button on screen also works.'),e=m.node('Console On',0,false,'Turns the console on. Not needed if it is set to always on.');
 const ph=m.nid(),mn=m.nid(),un=m.nid();let y=10;const rn=(s,k)=>m.rn(s,k,[-6.5,(y-=.5)]);
 const rd=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,23,27,28,29,30].map(k=>rn(b,k));rd.push(g,rn(b,21),rn(mn,13),rn(mn,14),rn(un,14),rn(un,16),rn(a,3),rn(a,4),rn(mn,16),rn(un,17));
 m.comp(41,' count="4"',[-4,-2],[m.rb(a,1,[-6.5,-7]),d,e,m.rb(mn,10,[-6.5,-7.5])],null,ph);
 const w=m.comp(40,' count="32"',[-2,4],rd,ph),md=m.lua(s.cmodem,[w],[0,4]);
 m.lua(s.cmain,[md],[2,4],mn);m.lua(s.cunit,[mn,[mn,1]],[3.5,4],un);const lg=m.lua(s.clog,[un,[un,1]],[5,4]);
 m.node('Monitor',6,true,'Video to the DMR console screen.',lg,1);
 m.node('Antenna Data Out',5,true,'Composite into the antenna.',md);
 m.node('Transmit',0,true,'Antenna transmit.',m.rb(md,4,[9,3]));
 m.node('Frequency',1,true,'Antenna frequency.',m.rn(md,20,[9,2.5]));
 m.node('Volume',1,true,'Volume 0-1 for the speaker.',m.rn(mn,17,[9,2]));
 m.node('Talk Permit Tone',0,true,'Buzzer: about half a second when the system grants the call.',m.rb(md,5,[9,1.5]));
 m.node('Busy Tone',0,true,'Buzzer: busy, denied, or no site.',m.rb(md,6,[9,1]));
 m.node('Emergency Tone',0,true,'Buzzer: on during an emergency until you press ACK.',m.rb(mn,11,[9,.5]));
 m.node('Alert Tone',0,true,'Buzzer: new message or call alert.',m.rb(un,12,[9,0]));
 m.node('Second Antenna Freq',1,true,'Optional receive-only antenna with its own speaker. Plays the other talkgroup while MON is on.',m.rn(md,21,[9,-.5]));
 return m.xml()}
// ---- read back
function parse(xml){
 const S=[...xml.split('<component_states>')[0].matchAll(/script='([^']*)'/g)].map(m=>unesc(m[1])),all=S.join('\n'),N='([\\d.]+)',re=x=>new RegExp(x);
 const g=k=>{const x=all.match(new RegExp('(?:^|\\n)'+k+'="([^"]*)"'));return x?x[1]:''},pairs=(t,a,b)=>t.split('|').filter(Boolean).map(c=>{const x=c.split('=');return{name:x[0],id:+x[1]}});
 if(/^<microprocessor [^>]*description="DMR CPS console /m.test(xml)){
  const q=all.match(/ME,SYS,TOT,RT,\w+=(\d+),(\d+),([\d.]+),([\d.]+),(\d)/),sn=pairs(g('NS'));if(!q)return null;
  return newConsole({id:+q[1],sysId:+q[2],tot:+q[3],roam:Math.round(q[4]*100),priority:q[5]==='2',alwaysOn:/\bor true,/.test(all),name:g('CN'),volume:+(all.match(/=1,0,true,(\d+),0/)||[0,6])[1],groups:pairs(g('TS')),contacts:pairs(g('PS')),messages:g('MS').split('|').filter(Boolean),pages:pairs(g('PG')),
   sites:[...((all.match(/local \w+=\{((?:\{[\d.]+,[\d.]+,[\d.]+\},?)+)\}/)||[])[1]||'').matchAll(/\{([\d.]+),([\d.]+),([\d.]+)\}/g)].map(x=>({id:+x[1],name:(sn.find(q=>q.id===+x[1])||{name:'Site '+x[1]}).name,ct:+x[2],cr:+x[3]}))})}
 let m=all.match(/ME,SYS,TOT,RT(?:,\w+)?=(\d+),(\d+),([\d.]+),([\d.]+)(?:,(\d+))?/);
 if(m){
  const O=(all.match(/(?:^|\n)O=\{([\d,]+)\}/)||[])[1];if(!O)return null;const o=O.split(',').map(Number),sn=pairs(g('NS')),old=m[5]==null,d=newRadio();
  const zones=g('ZS').split(';').filter(Boolean).map(z=>{const p=z.split('|');return{name:p[0],ch:p.slice(1).map(c=>{const x=c.match(/^([^=~*]+)([=~*])([\d.]+)$/);return x[2]==='*'?{name:x[1],ta:true,freq:+x[3]}:{name:x[1],tg:+x[3],scan:x[2]==='='}})}});
  const sites=[...((all.match(/local \w+=\{((?:\{[\d.]+,[\d.]+,[\d.]+\},?)+)\}/)||[])[1]||'').matchAll(/\{([\d.]+),([\d.]+),([\d.]+)\}/g)].map(x=>({id:+x[1],name:(sn.find(q=>q.id===+x[1])||{name:'Site '+x[1]}).name,ct:+x[2],cr:+x[3]})).filter(x=>x.id);
  const rx=((all.match(/(?:^|\n)RL=\{([\d,]*)\}/)||[])[1]||'').split(',').filter(Boolean).map(Number),pt=all.match(/RT,PX=(\d+)\*60,(true|false)/);
  return Object.assign(d,{id:+m[1],sysId:+m[2],alias:g('A'),welcome:g('W1'),tot:+m[3],roam:Math.round(m[4]*100),zones,sites,contacts:pairs(g('PS')),startZone:o[0],volume:o[2],backlight:o[3],night:!!o[4],spawnOn:!!o[5],ignition:o[6],keys:o.slice(7,11),longKeys:o.length>11?o.slice(11,15):[9,9,9,9]},old?{}:{emgMic:+m[5],messages:g('MS').split('|').filter(Boolean),pages:pairs(g('PG')).map(p=>({...p,rx:rx.includes(p.id)})),pageSec:pt?+pt[1]:10,pageTx:pt?pt[2]==='true':false})}
 m=all.match(/SYS,SID,H,NV,\w+=(\d+),(\d+),([\d.]+)\*60,(\d),([\d.]+)\*3600/);
 if(m){const c=all.match(/CT,CR=([\d.]+),([\d.]+)/),t=all.match(/FT=\{([\d.]+),([\d.]+)\}/),r=all.match(/FR=\{([\d.]+),([\d.]+)\}/),n=xml.match(/<microprocessor name="DMR Site \d+ ?([^"]*)"/),l=((all.match(/LK=\{([\d.,{}]*)\}\n/)||[])[1]||''),al=((all.match(/AL=\{([\d,]*)\}/)||[])[1]||'').split(',').filter(Boolean).map(Number);
  return Object.assign(newSite(),{id:+m[2],sysId:+m[1],name:g('local NM')||(n?unesc(n[1]):''),hang:+m[3],nv:+m[4],emgMin:+m[5],ct:+c[1],cr:+c[2],v1t:+t[1],v2t:+t[2],v1r:+r[1],v2r:+r[2],links:[...l.matchAll(/\{([\d.]+),([\d.]+)\}/g)].map(x=>({id:+x[1],name:'Site '+x[1],ct:+x[2]})),restrict:al.length>0,access:al.filter(Boolean).map(id=>({name:'',id}))})}
 return null}
// ---- checks. others = every other codeplug in the folder, for clash warnings
function check(fw,d,others){
 const E=[],add=(lvl,at,msg)=>E.push({lvl,at,msg}),int=v=>v!==''&&v!=null&&Number.isInteger(Number(v))&&Number(v)>0&&Number(v)<1e6,O=(others||[]).filter(o=>+o.sysId===+d.sysId);
 if(!int(d.sysId))add('error','general','System ID must be a whole number from 1 to 999999.');
 if(d.type==='site'){
  if(!int(d.id)||d.id>99)add('error','general','Site ID must be 1 to 99.');if(!clean(d.name))add('error','general','Site needs a name.');else if(clean(d.name).length>12)add('error','general','Site name is longer than 12 characters.');
  if(!(num(d.hang)>=1&&num(d.hang)<=30))add('error','general','Hang time must be 1 to 30 seconds.');if(!(num(d.emgMin)>=1))add('error','general','Emergency auto-clear must be at least 1 minute.');
  const F={ct:'Control TX',cr:'Control RX',v1t:'Voice 1 TX',v1r:'Voice 1 RX',v2t:'Voice 2 TX',v2r:'Voice 2 RX'},fq=new Map(),keys=x=>Object.keys(F).filter(k=>+x.nv!==1||!k.startsWith('v2'));
  keys(d).forEach(k=>{const v=Number(d[k]);if(!(v>0)||d[k]==='')add('error','freqs',`${F[k]} frequency is missing.`);else if(fq.has(v))add('error','freqs',`${F[k]} ${v} is the same as ${fq.get(v)}.`);else fq.set(v,F[k])});
  O.filter(o=>o.type==='site').forEach(o=>{if(+o.id===+d.id)add('error','general',`Site ID ${d.id} is also used by “${o.name}”.`);else keys(o).forEach(k=>{if(fq.has(Number(o[k])))add('warn','freqs',`${fq.get(Number(o[k]))} ${o[k]} is also ${F[k]} on ${o.name}.`)})});
  const seen=new Set();d.links.forEach(l=>{if(!int(l.id)||!(Number(l.ct)>0))add('error','links',`Link to “${l.name}” needs a site ID and control TX frequency.`);else if(+l.id===+d.id)add('error','links','A site can’t link to itself.');else if(seen.has(+l.id))add('error','links',`Site ${l.id} is linked twice.`);seen.add(+l.id);
   const o=O.find(o=>o.type==='site'&&+o.id===+l.id);if(o){if(+o.ct!==+l.ct)add('warn','links',`${o.name}’s control TX is ${o.ct}, but this link says ${l.ct}.`);if(!o.links.some(x=>+x.id===+d.id))add('warn','links',`${o.name} isn’t linked back to this site, so calls only go one way.`)}});
  O.filter(o=>o.type==='radio').forEach(o=>o.zones.forEach(z=>z.ch.forEach(c=>{if(c.ta&&fq.has(Number(c.freq)))add('warn','freqs',`${fq.get(Number(c.freq))} ${c.freq} is also talkaround channel “${c.name}” in ${o.alias}.`)})));
  if(d.links.length>5)add('error','links','A site can link to 5 others at most.');
  if(d.restrict){if(!d.access.length)add('warn','access','The access list is empty, so every radio is refused.');d.access.forEach(a=>{if(!int(a.id))add('error','access','Every entry needs a whole-number radio ID.')})}
  if(siteScript(fw,d).length>LIMIT)add('error','access','Too many radios on the access list.');return E}
 const con=d.type==='console';
 if(con){if(!clean(d.name))add('error','general','Console needs a name.');else if(clean(d.name).length>20)add('error','general','Console name is longer than 20 characters.');if(!d.groups.length)add('error','groups','Add at least one talkgroup.');if(d.groups.length>12)add('error','groups','12 talkgroups is the most that fit on the screen.');
  O.filter(o=>o.type==='site'&&o.restrict&&!o.access.some(a=>+a.id===+d.id)).forEach(o=>add('warn','general',`${o.name} only allows listed radios, and ID ${d.id} isn’t on its list.`))}
 else if(!clean(d.alias))add('error','general','Radio needs an alias.');else if(clean(d.alias).length>20)add('error','general','Alias is longer than 20 characters.');
 if(!int(d.id))add('error','general','Radio ID must be a whole number from 1 to 999999.');if(!con&&clean(d.welcome).length>21)add('error','general','Welcome text is longer than 21 characters.');
 O.filter(o=>o.type!=='site'&&+o.id===+d.id).forEach(o=>add('error','general',`Radio ID ${d.id} is also used by “${o.alias||o.name}”.`));
 if(!(num(d.tot)>=5&&num(d.tot)<=600))add('error','network','Time-out timer must be 5 to 600 seconds.');if(!(num(d.roam,-1)>=0&&num(d.roam)<=100)||d.roam==='')add('error','network','Roam level must be 0 to 100%.');
 if(!con)if(!(num(d.emgMic,-1)>=0&&num(d.emgMic)<=60)||d.emgMic==='')add('error','network','Emergency open mic must be 0 to 60 seconds.');
 if(!d.sites.length&&(con||d.zones.some(z=>z.ch.some(c=>!c.ta))))add('error','sites',con?'Add at least one site.':'Add at least one site, or make every channel talkaround.');if(d.sites.length>12)add('error','sites','12 sites is the most a radio can search.');
 const si=new Set();d.sites.forEach(s=>{if(!int(s.id)||s.id>99||!(Number(s.ct)>0)||!(Number(s.cr)>0))add('error','sites',`Site “${s.name}” needs an ID and both frequencies.`);else if(si.has(+s.id))add('error','sites',`Site ID ${s.id} is listed twice.`);si.add(+s.id);if(!clean(s.name))add('error','sites','A site has no name.');else if(clean(s.name).length>12)add('error','sites',`Site name “${s.name}” is longer than 12 characters.`);
  const o=O.find(o=>o.type==='site'&&+o.id===+s.id);if(o&&(+o.ct!==+s.ct||+o.cr!==+s.cr))add('warn','sites',`${o.name}’s control frequencies are ${o.ct} / ${o.cr}, but this radio has ${s.ct} / ${s.cr}.`)});
 if(!con)if(!d.zones.length)add('error','zones','Add at least one zone.');
 if(!con)d.zones.forEach((z,j)=>{const w='zone:'+j,seen=new Set();if(!clean(z.name))add('error',w,'Zone needs a name.');else if(clean(z.name).length>20)add('error',w,`Zone “${z.name}” is longer than 20 characters.`);if(!z.ch.length)add('error',w,`Zone “${z.name}” has no channels.`);
  z.ch.forEach(c=>{const n=clean(c.name);if(!n)add('error',w,`A channel in “${z.name}” has no name.`);else if(n.length>20)add('error',w,`Channel “${n}” is longer than 20 characters.`);else if(n.length>10)add('warn',w,`“${n}” is over 10 characters, so it shows in small text.`);
   if(c.ta){const f=Number(c.freq);if(!(f>0)||c.freq===''){add('error',w,`Talkaround channel “${n}” needs a frequency.`);return}
    const all=new Map();O.filter(o=>o.type==='site').forEach(o=>['ct','cr','v1t','v1r','v2t','v2r'].forEach(k=>{if(+o.nv!==1||!k.startsWith('v2'))all.set(Number(o[k]),o.name)}));d.sites.forEach(s=>{all.set(Number(s.ct),s.name);all.set(Number(s.cr),s.name)});
    if(all.has(f))add('error',w,`Talkaround channel “${n}” is on ${f}, which ${all.get(f)} uses. Pick a frequency no site uses.`);return}
   if(!int(c.tg))add('error',w,`Channel “${n}” needs a whole-number talkgroup.`);else{if(seen.has(+c.tg))add('warn',w,`Two channels in “${z.name}” use talkgroup ${c.tg}.`);seen.add(+c.tg)}})});
 const list=(A,at,what,max)=>{const s=new Set();A.forEach(c=>{if(!clean(c.name)||!int(c.id))add('error',at,`${what} “${c.name}” needs a name and a whole-number ID.`);else{if(clean(c.name).length>max)add('error',at,`${what} “${c.name}” is longer than ${max} characters.`);if(s.has(+c.id))add('error',at,`${what} ID ${c.id} is listed twice.`);s.add(+c.id)}})};
 list(d.contacts,'contacts','Contact',20);list(d.pages,'pages','Page group',14);if(con)list(d.groups,'groups','Talkgroup',10);else if(!(num(d.pageSec)>=1&&num(d.pageSec)<=120))add('error','pages','Relay time must be 1 to 120 seconds.');
 if(d.messages.length>50)add('error','messages','50 messages is the most.');d.messages.forEach(x=>{if(!clean(x))add('error','messages','A message is blank.');else if(clean(x).length>20)add('error','messages',`“${x}” is longer than 20 characters.`)});
 O.filter(o=>o.type!=='site'&&o.messages.join('|')!==d.messages.join('|')).slice(0,1).forEach(o=>add('warn','messages',`This list is different from ${o.alias||o.name}’s. Radios send the message number, so the lists have to match.`));
 if(con){const s=consoleScripts(fw,d),n=Math.max(...Object.values(s).map(x=>x.length))-LIMIT;if(n>0)add('error','general',`Codeplug is ${n} characters over the console’s memory. Remove some contacts, messages or pages.`);return E}
 [...d.keys,...d.longKeys].forEach((k,j)=>{if(k>300?!d.messages[k-301]:k>200?!d.pages[k-201]:k>100&&!d.contacts[k-101])add('error','keys',`P${j%4+1}${j>3?' long press':''} is set to something that no longer exists.`)});
 const s=radioScripts(fw,d);if(s.lcd.length>LIMIT)add('error','general',`Codeplug is ${s.lcd.length-LIMIT} characters over the radio’s memory. Remove or shorten some channels or contacts.`);else if(s.msg.length>LIMIT)add('error','messages',`Messages, pages and contacts are ${s.msg.length-LIMIT} characters over the radio’s memory.`);
 return E}
const usage=(fw,r)=>{if(r.type==='console'){const a=consoleScripts(fw,r),b=consoleScripts(fw,{...r,name:'x',sites:[],groups:[],contacts:[],messages:[],pages:[]});return Math.max(...['cmain','cunit','clog'].map(k=>(a[k].length-b[k].length)/(LIMIT-b[k].length)))}const a=radioScripts(fw,r),b=radioScripts(fw,{...r,alias:'',welcome:'x',zones:[],contacts:[],messages:[],pages:[],sites:[],keys:[9,9,9,9],longKeys:[9,9,9,9]});return Math.max(...['lcd','bar','msg'].map(k=>(a[k].length-b[k].length)/(LIMIT-b[k].length)))};
const newSite=o=>{const id=(o&&o.id)||1,b=500+(id-1)*50;return Object.assign({type:'site',sysId:5550,id,name:'Site '+id,hang:3,emgMin:10,nv:2,ct:b,cr:b+5,v1t:b+10,v1r:b+15,v2t:b+20,v2r:b+25,links:[],restrict:false,access:[]},o||{})};
const Z0=[['Fire',[['Dispatch',101],['Fire Tac 1',102],['Fire Tac 2',103],['Fireground',104]]],['EMS',[['EMS Main',111],['EMS Tac',112],['Hospital',113]]],['Law',[['PD Main',121],['PD Tac',122],['Car to Car',123]]]];
const newRadio=o=>Object.assign({type:'radio',sysId:5550,id:203,alias:'Engine 3',welcome:'XPR 5550e',startZone:1,volume:10,backlight:4,night:false,spawnOn:false,ignition:1,keys:[1,2,3,4],longKeys:[9,9,9,9],tot:60,roam:50,emgMic:10,
 sites:[{id:1,name:'Main',ct:500,cr:505}],zones:Z0.map(([n,c])=>({name:n,ch:c.map(([a,b])=>({name:a,tg:b,scan:true}))})),contacts:[{name:'Dispatch',id:1},{name:'Engine 3',id:203},{name:'Medic 1',id:301},{name:'Chief',id:100}],
 messages:['En Route','On Scene','Transporting','At Hospital','Available','In Quarters','Out of Service','Need Backup'],pages:[{name:'Station 1',id:1,rx:true},{name:'Station 2',id:2,rx:false},{name:'All Call',id:99,rx:true}],pageSec:10,pageTx:true},o||{});
const newConsole=o=>{const r=newRadio();return Object.assign({type:'console',sysId:5550,id:1,name:'Dispatch',volume:6,alwaysOn:false,priority:true,tot:120,roam:50,sites:r.sites,groups:r.zones.flatMap(z=>z.ch.map(c=>({name:c.name,id:c.tg}))),contacts:r.contacts.filter(c=>c.id!==1),messages:r.messages,pages:r.pages.map(p=>({name:p.name,id:p.id}))},o||{})};
const fileName=d=>d.type==='radio'?radioFile(d):d.type==='console'?consoleFile(d):siteFile(d),toXml=(fw,d)=>d.type==='radio'?radioXml(fw,d):d.type==='console'?consoleXml(fw,d):siteXml(fw,d);
// ---- shared system file: everything in a radio except who it belongs to
const SHARED=['sysId','sites','zones','contacts','messages','pages'],OPT=['welcome','startZone','volume','backlight','ignition','tot','roam','emgMic','pageSec'],OPB=['night','spawnOn','pageTx'];
const toSystem=r=>{const o={type:'dmr-system',v:1};[...SHARED,...OPT,...OPB,'keys','longKeys'].forEach(k=>o[k]=r[k]);return JSON.parse(JSON.stringify(o))};
// the file can come from anywhere, so only take fields that look right
function readSystem(o){
 if(!o||o.type!=='dmr-system'||!SHARED.every(k=>k==='sysId'||Array.isArray(o[k])))return null;
 const N=v=>Number.isFinite(v)?v:'',T=v=>typeof v==='string'?clean(v).slice(0,40):'',A=(a,f)=>a.filter(x=>x&&typeof x==='object').slice(0,500).map(f),d=newRadio(),r={sysId:N(o.sysId)};
 r.sites=A(o.sites,s=>({id:N(s.id),name:T(s.name),ct:N(s.ct),cr:N(s.cr)}));
 r.zones=A(o.zones,z=>({name:T(z.name),ch:A(Array.isArray(z.ch)?z.ch:[],c=>c.ta?{name:T(c.name),ta:true,freq:N(c.freq)}:{name:T(c.name),tg:N(c.tg),scan:c.scan!==false})}));
 r.contacts=A(o.contacts,c=>({name:T(c.name).slice(0,20),id:N(c.id)}));r.messages=o.messages.map(T).filter(Boolean).slice(0,50);r.pages=A(o.pages,p=>({name:T(p.name),id:N(p.id),rx:!!p.rx}));
 OPT.forEach(k=>r[k]=typeof d[k]==='string'?T(o[k])||d[k]:Number.isFinite(o[k])?o[k]:d[k]);OPB.forEach(k=>r[k]=typeof o[k]==='boolean'?o[k]:d[k]);
 ['keys','longKeys'].forEach(k=>r[k]=Array.isArray(o[k])&&o[k].length===4&&o[k].every(Number.isInteger)?[...o[k]]:d[k]);
 if(typeof o.server==='string'&&/^https?:\/\/[A-Za-z0-9.\-:\/_]{3,200}$/.test(o.server))r.server=o.server;
 return r.zones.length?r:null}
const LISTS={contacts:100,pages:200,messages:300};
// bring a radio up to date: lists come from the system, name, ID, buttons and settings stay
function applySystem(r,s){
 const n=JSON.parse(JSON.stringify({...r,...Object.fromEntries(SHARED.map(k=>[k,s[k]]))}));
 n.pages.forEach(p=>{const o=r.pages.find(q=>+q.id===+p.id);if(o)p.rx=o.rx});
 return rekey(r,n)}
// lists moved: keep P buttons on the same item
function rekey(r,n){if(!n.keys)return n;['keys','longKeys'].forEach(q=>n[q]=r[q].map(v=>{for(const k in LISTS){const b=LISTS[k];if(v>b&&v<=b+100){const w=r[k][v-b-1],i=n[k].findIndex(x=>k==='messages'?x===w:w&&+x.id===+w.id);return i<0?9:b+1+i}}return v}));
 n.startZone=Math.min(n.startZone,n.zones.length)||1;return n}
// ---- live shared list. seen = what this codeplug was already given (key -> name), so things removed by hand stay removed
const chKey=c=>c.ta?'f'+Number(c.freq):'t'+Number(c.tg),msgKey=a=>a.join('|');
function syncDoc(fw,d,sys,gone,seen0){
 const n=JSON.parse(JSON.stringify(d)),seen={...(seen0||{})},clash=[];let full=false;const con=d.type==='console';
 const fits=(A,x,max)=>{if(max&&A.length>=max){full=true;return false}A.push(x);if(usage(fw,n)>1){A.pop();full=true;return false}return true};
 gone.forEach(k=>{if(!(k in seen))return;const id=+k.slice(1);
  if(k[0]==='c')n.contacts=n.contacts.filter(c=>+c.id!==id||c.name!==seen[k]);else if(k[0]==='s'){if(n.sites.length>1)n.sites=n.sites.filter(s=>+s.id!==id)}
  else if(con){if(k[0]==='t'&&n.groups.length>1)n.groups=n.groups.filter(g=>+g.id!==id||g.name!==seen[k])}
  else{n.zones.forEach(z=>z.ch=z.ch.filter(c=>chKey(c)!==k||c.name!==seen[k]));n.zones=n.zones.filter(z=>z.ch.length);if(!n.zones.length)n.zones=JSON.parse(JSON.stringify(d.zones))}
  // renamed or last one left: stays here, but isn't shared again
  if(!con&&/[tf]/.test(k[0])&&n.zones.some(z=>z.ch.some(c=>chKey(c)===k)))seen[k]='';else delete seen[k]});
 sys.sites.forEach(s=>{const k='s'+s.id,o=n.sites.find(x=>+x.id===+s.id);if(o)Object.assign(o,{name:s.name,ct:s.ct,cr:s.cr});else if(k in seen||!fits(n.sites,{...s},12))return;seen[k]=s.name});
 sys.zones.forEach(z=>z.ch.forEach(c=>{const k=chKey(c);
  if(con){if(c.ta)return;const nm=c.name.slice(0,10).trim(),o=n.groups.find(g=>+g.id===+c.tg);if(o){if(k in seen&&o.name===seen[k])o.name=nm}else if(k in seen||n.groups.length>=12||!fits(n.groups,{name:nm,id:c.tg}))return;seen[k]=nm;return}
  const L=n.zones.flatMap(q=>q.ch).filter(x=>chKey(x)===k);
  if(L.length){L.forEach(o=>{if(k in seen){if(o.name===seen[k])o.name=c.name}else if(o.name.toLowerCase()!==c.name.toLowerCase())clash.push({mine:o.name,shared:c.name,what:c.ta?'frequency '+c.freq:'talkgroup '+c.tg})})}
  else{if(k in seen)return;let q=n.zones.find(q=>q.name.toLowerCase()===z.name.toLowerCase()),nw=!q;if(nw)n.zones.push(q={name:z.name,ch:[]});if(!fits(q.ch,{...c})){if(nw)n.zones.pop();return}}
  seen[k]=c.name}));
 if(sys.messages.length&&seen.msgs!==msgKey(sys.messages)){const o=n.messages;n.messages=[...sys.messages];if(usage(fw,n)>1){n.messages=o;full=true}else seen.msgs=msgKey(sys.messages)}
 const list=(A,B,t,mk)=>B.forEach(c=>{const k=t+c.id;if(t==='c'&&+c.id===+d.id)return;const o=A.find(x=>+x.id===+c.id);if(o){if(k in seen&&o.name===seen[k])o.name=c.name}else if(k in seen||!fits(A,mk(c)))return;seen[k]=c.name});
 list(n.pages,sys.pages,'p',p=>con?{name:p.name,id:p.id}:{name:p.name,id:p.id,rx:false});list(n.contacts,sys.contacts,'c',c=>({name:c.name,id:c.id}));
 return{d:rekey(d,n),seen,clash,full}}
root.CPS={syncDoc,chKey,toSystem,readSystem,applySystem,LIMIT,MARK,ACTIONS,LAB,clean,num,toXml,fileName,radioScripts,siteScript,parse,check,usage,newSite,newRadio,newConsole,consoleScripts};
})(typeof window!=='undefined'?window:globalThis);
