// Roadworks Wireless Information System: hands out the owner's channels and sites, and keeps
// everyone's radios in one contact list. For DMR CPS. No packages needed.
'use strict';
const http=require('http'),fs=require('fs'),path=require('path'),crypto=require('crypto');
const DIR=process.env.DATA||'/data',PORT=+process.env.PORT||8095,FILE=path.join(DIR,'list.json'),CODES=path.join(DIR,'codes.json');
const save=(f,o)=>{fs.writeFileSync(f+'.tmp',JSON.stringify(o,null,1),{mode:0o600});fs.renameSync(f+'.tmp',f)};
const read=(f,d)=>{if(!fs.existsSync(f))return d;return JSON.parse(fs.readFileSync(f,'utf8'))};
const code=()=>{const a='ABCDEFGHJKMNPQRSTUVWXYZ23456789';return [0,1,2].map(()=>[0,1,2,3].map(()=>a[crypto.randomInt(a.length)]).join('')).join('-')};
fs.mkdirSync(DIR,{recursive:true});
let K=read(CODES,null);if(!K){K={owner:code(),member:code()};save(CODES,K)}
// contacts: id -> {name, own: hash of whoever registered it}
let S=read(FILE,{rev:1,system:null,contacts:{},gone:[]});
const commit=()=>{S.rev++;save(FILE,S)};
const sha=s=>crypto.createHash('sha256').update(String(s)).digest();
const same=(a,b)=>crypto.timingSafeEqual(sha(a),sha(b));
const clean=(s,n)=>typeof s==='string'?s.replace(/[^A-Za-z0-9 .\-\/:()!+]/g,'').replace(/\s+/g,' ').trim().slice(0,n):'';
const int=(v,m)=>Number.isInteger(v)&&v>0&&v<=(m||999999),freq=v=>Number.isFinite(v)&&v>0&&v<1e7;
const key=c=>c.ta?'f'+c.freq:'t'+c.tg;
const chan=c=>{if(!c||typeof c!=='object')return null;const name=clean(c.name,20);if(!name)return null;return c.ta===true?freq(c.freq)?{name,ta:true,freq:c.freq}:null:int(c.tg)?{name,tg:c.tg,scan:c.scan!==false}:null};
const site=s=>s&&int(s.id,99)&&freq(s.ct)&&freq(s.cr)&&clean(s.name,12)?{id:s.id,name:clean(s.name,12),ct:s.ct,cr:s.cr}:null;
const arr=(a,n)=>Array.isArray(a)?a.slice(0,n):[];
class Bad extends Error{constructor(c,m,x){super(m);this.code=c;this.x=x}}
const all=()=>S.system.zones.flatMap(z=>z.ch);
// new radios per address per hour, so nobody can flood the list
const PER_HOUR=20,seen=new Map();
function slow(ip){const t=Date.now(),L=(seen.get(ip)||[]).filter(x=>t-x<3600e3);if(L.length>=PER_HOUR)throw new Bad(429,'Too many new radios from your connection. Try again in an hour.');L.push(t);seen.set(ip,L);if(seen.size>5000)seen.clear()}
const R={
 list:{f:(q,w)=>({role:w.owner?'owner':'member',rev:S.rev,system:S.system&&{...S.system,contacts:Object.entries(S.contacts).map(([id,c])=>({name:c.name,id:+id})).sort((a,b)=>a.id-b.id)},gone:S.gone,mine:Object.keys(S.contacts).filter(id=>S.contacts[id].own===w.me).map(Number)})},
 // a radio or console was written: put it in contacts. Members can't change anything else
 radio:{post:1,f:(q,w)=>{
  if(!S.system)throw new Bad(409,'The system has no channels yet.');
  const name=clean(q.name,14);if(!int(q.id)||!name)throw new Bad(400,'Bad name or ID.');
  const c=S.contacts[q.id];if(c&&c.own&&c.own!==w.me&&!w.owner)throw new Bad(409,`ID ${q.id} belongs to ${c.name}.`,{taken:c.name});
  if(!c){if(Object.keys(S.contacts).length>=500)throw new Bad(413,'The contact list is full.');if(!w.owner){if(Object.values(S.contacts).filter(x=>x.own===w.me).length>=25)throw new Bad(413,'You have 25 radios on the system, which is the most one person can have.');slow(w.ip)}}
  if(q.old!==q.id&&int(q.old)){const o=S.contacts[q.old];if(o&&o.own===w.me){delete S.contacts[q.old];S.gone.push('c'+q.old)}}
  let ch=!c||c.name!==name||!c.own;S.contacts[q.id]={name,own:c&&c.own?c.own:w.me};S.gone=S.gone.filter(k=>k!=='c'+q.id);
  if(ch)commit();return{}}},
 free:{post:1,f:(q,w)=>{const c=S.contacts[q.id];if(c&&(w.owner||c.own===w.me)){delete S.contacts[q.id];S.gone.push('c'+q.id);commit()}return{}}},
 // owner: set the channels from a finished radio. Contacts only come from radios people write
 publish:{post:1,own:1,f:(q,w)=>{
  const s=q.system;if(!s||s.type!=='dmr-system'||!int(s.sysId)||!Array.isArray(s.zones))throw new Bad(400,'Bad list.');
  const o={type:'dmr-system',v:1,sysId:s.sysId};
  for(const k of['welcome'])o[k]=clean(s[k],21);
  for(const k of['startZone','volume','backlight','ignition','tot','roam','emgMic','pageSec'])if(Number.isFinite(s[k]))o[k]=s[k];
  for(const k of['night','spawnOn','pageTx'])o[k]=!!s[k];
  for(const k of['keys','longKeys'])if(Array.isArray(s[k])&&s[k].length===4&&s[k].every(Number.isInteger))o[k]=s[k];
  o.sites=arr(s.sites,12).map(site).filter(Boolean);o.messages=arr(s.messages,50).map(x=>clean(x,20)).filter(Boolean);
  o.pages=arr(s.pages,60).map(p=>p&&int(p.id)&&clean(p.name,14)?{name:clean(p.name,14),id:p.id,rx:!!p.rx}:null).filter(Boolean);
  o.zones=arr(s.zones,30).map(z=>({name:clean(z&&z.name,20)||'Zone',ch:arr(z&&z.ch,60).map(chan).filter(Boolean)})).filter(z=>z.ch.length);
  if(!o.zones.length)throw new Bad(400,'The list has no channels.');
  const was=S.system?all().map(key):[];S.system=o;const have=new Set(all().map(key));
  S.gone=S.gone.filter(k=>!have.has(k));was.forEach(k=>{if(!have.has(k)&&!S.gone.includes(k))S.gone.push(k)});
  // P buttons point at contacts by position, which differs on the system
  for(const k of['keys','longKeys'])if(o[k])o[k]=o[k].map(v=>v>100&&v<=200?9:v);
  for(const id in S.contacts)if(!S.contacts[id].own){delete S.contacts[id];S.gone.push('c'+id)}
  commit();return{}}},
 site:{post:1,own:1,f:q=>{if(!S.system)return{};const s=site(q);if(!s)throw new Bad(400,'Bad site.');const o=S.system.sites.find(x=>x.id===s.id);
  if(o){if(JSON.stringify(o)===JSON.stringify(s))return{};Object.assign(o,s)}else{if(S.system.sites.length>=12)throw new Bad(413,'12 sites is the most.');S.system.sites.push(s)}S.gone=S.gone.filter(k=>k!=='s'+s.id);commit();return{}}},
 remove:{post:1,own:1,f:q=>{for(const k of arr(q.keys,700)){const id=+String(k).slice(1);if(/^[tf]/.test(k)&&S.system){for(const z of S.system.zones)z.ch=z.ch.filter(c=>key(c)!==k);S.system.zones=S.system.zones.filter((z,i,A)=>z.ch.length||A.length===1)}else if(k[0]==='c')delete S.contacts[id];else if(k[0]==='s'&&S.system)S.system.sites=S.system.sites.filter(s=>s.id!==id);else continue;if(!S.gone.includes(k))S.gone.push(k)}
  S.gone=S.gone.slice(-2000);commit();return{}}}
};
const srv=http.createServer((req,res)=>{
 const out=(c,o)=>{const b=JSON.stringify(o);res.writeHead(c,{'Content-Type':'application/json','Cache-Control':'no-store','Content-Length':Buffer.byteLength(b)});res.end(b)};
 const name=new URL(req.url,'http://x').pathname.split('/').filter(Boolean).pop()||'',r=Object.hasOwn(R,name)?R[name]:null;
 if(!r)return out(name===''||req.method==='GET'?200:404,{dmr:1});
 const k=String(req.headers['x-code']||''),me=String(req.headers['x-client']||''),owner=same(k,K.owner);
 // no code needed to read the list or add a radio. The owner code is for everything else
 if(k&&!owner&&!same(k,K.member))return setTimeout(()=>out(403,{error:'That owner code isn’t right.'}),500);
 if(r.post&&!/^[a-f0-9]{32}$/.test(me))return out(400,{error:'Bad client.'});
 const ip=String(req.headers['x-forwarded-for']||'').split(',').pop().trim()||req.socket.remoteAddress;
 if(r.own&&!owner)return out(403,{error:'Only the owner can do that.'});
 if(!!r.post!==(req.method==='POST'))return out(405,{error:'Wrong method.'});
 const buf=[];let n=0;req.on('data',d=>{n+=d.length;if(n>262144){out(413,{error:'Too big.'});req.destroy()}else buf.push(d)});
 req.on('end',()=>{if(n>262144)return;const keep=JSON.stringify(S);try{const q=n?JSON.parse(Buffer.concat(buf)):{};if(!q||typeof q!=='object')throw new Bad(400,'Bad request.');out(200,r.f(q,{owner,ip,me:sha(me).toString('hex').slice(0,24)}))}
  catch(e){S=JSON.parse(keep);if(e instanceof Bad)out(e.code,{error:e.message,...e.x});else if(e instanceof SyntaxError)out(400,{error:'Bad request.'});else{console.error(e);out(500,{error:'Server error.'})}}})});
srv.requestTimeout=10000;srv.listen(PORT,()=>console.log('DMR system server on port '+PORT));
for(const s of['SIGTERM','SIGINT'])process.on(s,()=>process.exit(0));
