PS="@CONTACTS@"
MS="@MSGS@"
PG="@PAGES@"
NS="@SITES@"
RL={@PAGERX@}
RT,PX=@PAGESEC@*60,@PAGETX@
function PL(s,t) for n,g in s:gmatch("([^=|]+)=(%d+)") do t[#t+1]={n,tonumber(g)} end return t end
P=PL(PS,{}) G2=PL(PG,{}) SN=PL(NS,{}) X={}
for n in MS:gmatch("[^|]+") do X[#X+1]=n end
I=input
fl=math.floor
K,F="@K@",[=[@F@]=]
G={}
for n=1,#K do
 local g={}
 local v=0
 for i=n*6-5,n*6 do v=v*64+F:byte(i)-63 end
 for c=0,4 do
  local a
  for b=0,7 do
   if b<7 and v>>c*7+b&1==1 then a=a or b elseif a then g[#g+1]={c,a,b-a} a=nil end
  end
 end
 G[K:sub(n,n)]=g
end
S={} IB={} Q={} old={}
t,b,h,rq,rs,ap,pw,un,q,me=0,0,0,0,0,0,0,0,0,0
cur,wt,pop,nt,ntx=nil,nil,nil,0,""
id,le=0,0
ph,sr,sw=0,{},0
function sx(i) for _,k in ipairs(SN) do if k[2]==i then return k[1] end end return "Site "..i end
at,pr,cr,ct,bl,ni=0,0,0,0,4,false
gn=I.getNumber
function gi(i) return fl(gn(i)) end
function cn(i) for _,k in ipairs(P) do if k[2]==i then return k[1] end end return "ID "..i end
function say(s) ntx=s nt=100 end
function go(n,l) if #l>0 then S[#S+1]={n,l,1} else say("List Empty") end end
-- kinds: 1 message 3 call alert 4 radio check 6 page 7 reply
function send(k,c,g) Q[#Q+1]={k,c,g} S={} say("Sending") end
function pick(f) local l={} for i,x in ipairs(X) do l[i]={x,function() f(i) end} end go("Message",l) end
function page(i) local g=G2[i] if g and PX then send(6,0,g[2]) else say("Not Allowed") end end
function one(k)
 local d=k[2]
 go(k[1],{{"Private Call",function() cr=d ct=20 S={} end},{"Message",function() pick(function(i) send(1,i,-d) end) end},{"Call Alert",function() send(3,0,-d) end},{"Radio Check",function() send(4,0,-d) end}})
end
function who(f,a) local l={a} for _,k in ipairs(P) do l[#l+1]={k[1],function() f(k) end} end return l end
function inbox()
 local l={}
 for i,m in ipairs(IB) do l[i]={cn(m[1])..": "..m[2],function() pop={0,m[1],m[2],600} end} end
 un=0 go("Inbox",l)
end
function open(a)
 if a==1 then go("Contacts",who(one))
 elseif a==2 then go("Messages",{{"Inbox",inbox,function() return #IB end},{"Send Message",function() pick(function(i) go("Send To",who(function(k) send(1,i,-k[2]) end,{"This Channel",function() send(1,i,q) end})) end) end}})
 elseif a==3 then local l={} for i,g in ipairs(G2) do l[i]={g[1],function() page(i) end} end go("Page",l)
 elseif a>300 then if X[a-300] then send(1,a-300,q) end
 elseif a>200 then page(a-200) end
end
function add(s,x) table.insert(IB,1,{s,x}) IB[11]=nil un=un+1 end
function got(k,c,g,s,rel)
 if k==6 then
  for _,r in ipairs(RL) do if r==g then
   local n="Page"
   for _,z in ipairs(G2) do if z[2]==g then n=z[1] end end
   add(s,n) pop={6,s,n,3600} pr=RT
  end end
  return
 end
 if not rel then return end
 if k==7 then
  if wt and wt[2]==s then say(wt[1]==1 and "Delivered" or wt[1]==3 and "Alert Received" or "Radio On Air") wt=nil end
  return
 end
 if g<0 then Q[#Q+1]={7,k,-s} end
 if k==1 then local x=X[c] or "Message "..c add(s,x) if not pop or pop[1]<3 then pop={1,s,x,480} end at=35
 elseif k==3 then add(s,"Call Alert") pop={3,s,"Call Alert",3600}
 elseif k==8 then if c==0 then pop={1,s,"Emergency Received",480} at=35 else cr=-1 ct=20 end end
end
function key(k)
 if pop then
  if k==5 and pop[1]==3 then cr=pop[2] ct=20 S={} end
  if pop[1]>0 and un>0 then un=un-1 end
  pop=nil pr=0
  return
 end
 local s=S[#S]
 if not s then return end
 local n=#s[2]
 if k==4 then s[3]=(s[3]-2)%n+1 elseif k==6 then s[3]=s[3]%n+1
 elseif k==5 then s[2][s[3]][2]()
 elseif k==11 then S[#S]=nil end
end
function onTick()
 t=t+1
 pw=gi(19) b=gi(9) h=gi(10) me=gi(16) bl=gi(17) ni=gn(18)==1 q=gi(21)
 nt=nt-1 at=at-1 pr=pr-1 ct=ct-1
 if ct<=0 then cr=0 end
 local on=pw==2
 local a=gi(8)
 if a~=ap then ap=a if on and a>0 then S={} pop=nil open(a) h=0 end end
 if not on then S={} Q={} pop=nil cur=nil wt=nil nt=0 at=0 pr=0 end
 if h>0 then id=0 end id=id+1
 local e=gi(22)
 if e~=le and e>0 and e~=me and (not pop or pop[1]<3) then S={} pop=nil end le=e
 if id>900 then S={} end
 local r=gi(23)
 local f=fl(r/100000)
 if f==1 and ph~=1 then sr={} sw=0 end
 if f~=ph then ph=f sh=f>0 end
 if not on or f==2 and h==1 or I.getBool(2) then sh=false end
 r=r%100000
 if f>0 and r>0 then
  local i,o=fl(r/1000),false
  for _,k in ipairs(sr) do if k[1]==i then o=true end end
  if not o then sr[#sr+1]={i,r%1000} table.sort(sr,function(x,y) return x[2]>y[2] end) end
 end
 if f==2 then sw=gi(24) end
 local sq,s=gi(12),gi(15)
 if on and sq>0 and s~=me then
  local id=s*10000+sq
  if not (old[id] and t-old[id]<1800) then local o=gi(13)-1000 got(fl(o/100),o%100,gi(14),s,gn(20)==1) end
  old[id]=t
 end
 if cur then
  local r=gi(11)
  if fl(r/10)==rq and r%10>0 then
   local k=cur[1]
   if k<7 then
    say(r%10>1 and "Not Sent" or k==6 and "Page Sent" or "Sent")
    if r%10==1 and cur[3]<0 then wt={k,-cur[3],480} end
   end
   cur=nil
  end
 elseif #Q>0 then cur=table.remove(Q,1) rq=rq%99+1 end
 if wt then wt[3]=wt[3]-1 if wt[3]<=0 then wt=nil say("No Answer") end end
 if pop then pop[4]=pop[4]-1 if pop and pop[4]<=0 then pop=nil end end
 if on and (pop or #S>0) and (b>3 and b<7 or b>6 and b<12) and (h==1 or h>25 and h%6==0 and (b==4 or b==6) and not pop) then key(b<7 and b or 11) end
 output.setBool(1,on and (pop~=nil or #S>0))
 output.setBool(2,on and (at>0 or pop~=nil and pop[1]==3 and t%120<35))
 output.setBool(3,on and pr>0)
 output.setNumber(1,cur and rq*10000+1000+cur[1]*100+cur[2] or 0)
 output.setNumber(2,cur and cur[3] or 0)
 output.setNumber(3,cr)
end
s=screen
m=1
function C(r,g,u) s.setColor(r*m,g*m,u*m) end
vx,vy=0,1
function R(x,y,w,h) s.drawRectF(x+vx,y*vy,w,h*vy) end
function T(q,w,v,k)
 k=k or 1
 q=tostring(q)
 for i=1,#q do
  for _,e in ipairs(G[q:sub(i,i)] or {}) do R(w+(i-1)*6*k+e[1]*k,v+e[2]*k,k,e[3]*k) end
 end
end
function M(q,w,v,k) if #q>10 then k=1 end T(q,fl(w-#q*3*(k or 1)),v,k) end
function J() if ni then C(190,205,225) else C(4,6,12) end end
function onDraw()
 if s.getHeight()>200 then vx=16 vy=2 else vx=0 vy=1 end
 if pw~=2 then return end
 m=bl/4
 local p=S[#S]
 if pop then
  local k,f=pop[1],t%30<15
  if k==6 and f then C(200,10,10) elseif k==6 then C(110,0,0) elseif k==3 then C(8,50,140) else C(8,16,36) end
  R(76,25,130,87) C(255,255,255)
  M(k==6 and "PAGE" or k==3 and "CALL ALERT" or "Message",141,30)
  M(k==6 and pop[3] or cn(pop[2]),141,48,2) M(k==6 and "from "..cn(pop[2]) or k==3 and "OK to call back" or pop[3],141,74) M("Any key clears",141,98)
 elseif p then
  if ni then C(3,6,16) else C(165,180,195) end
  R(76,25,130,87)
  C(8,50,140) R(76,25,130,12) C(235,240,245) T(p[1],80,27)
  local f=math.max(0,p[3]-6)
  for i=1,6 do
   local q=p[2][i+f]
   if q then
    local w=27+i*12
    if i+f==p[3] then C(20,90,200) R(76,w-2,130,11) C(255,255,255) else J() end
    T(q[1]:sub(1,21),80,w)
    if q[3] then local e=tostring(q[3]()) T(e,204-#e*6,w) end
   end
  end
 end
 if sh and not pop and not p then
  if ni then C(3,6,16) else C(165,180,195) end
  R(76,25,130,87)
  C(8,50,140) R(76,25,130,12) C(235,240,245) T(ph==1 and "Site Search..." or "Site Search",80,27)
  if #sr==0 then J() M(ph==1 and "Listening" or "No Sites Found",141,62) end
  for i=1,math.min(6,#sr) do
   local k,w=sr[i],27+i*12
   local g=k[1]==sw
   if g then C(20,90,200) R(76,w-2,130,11) end
   if g then C(255,255,255) else J() end
   T(sx(k[1]),80,w)
   local e=k[2]>100 and "OK" or k[2].."%"
   T(e,204-#e*6,w)
   if k[2]<101 then
    if g then C(10,40,110) else C(120,135,150) end
    R(154,w,24,7) C(40,200,70) R(154,w,math.max(1,fl(k[2]*.24)),7)
   end
  end
 end
 if un>0 then C(240,200,60) R(115,16,9,7) C(8,16,36) R(116,17,1,1) R(117,18,1,1) R(118,19,3,1) R(121,18,1,1) R(122,17,1,1) end
 if nt>0 then C(150,170,200) R(84,50,114,34) C(8,16,36) R(85,51,112,32) C(235,240,245) M(ntx,141,64) end
end
