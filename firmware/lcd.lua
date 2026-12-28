A="@ALIAS@"
ZS="@ZONES@"
PS="@CONTACTS@"
NS="@SITES@"
KL={@LABELS@}
O={@OPTS@}
Z={} P={}
for q in ZS:gmatch("[^;]+") do
 local r={q:match("^[^|]+")}
 for n,k,g in q:gmatch("|([^=~*|]+)([=~*])([%d.]+)") do g=tonumber(g) r[#r+1]={n,k=="*" and 0 or g,k=="=",k=="*" and g or nil} end
 Z[#Z+1]=r
end
function PL(s,t) for n,g in s:gmatch("([^=|]+)=(%d+)") do t[#t+1]={n,tonumber(g)} end return t end
PL(PS,P) SN=PL(NS,{})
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
S={} z,c,vol,bl=O[1],O[2],O[3],O[4] ni=O[5]==1 pw=O[6]
hi,sc,em,il=true,false,false,false
ap,at,cl,it,fs,pk=0,0,0,0,0,0
t,pt,b,h,vt,mt,id=0,0,0,0,0,0,0
ms,tx,rx="",false,false
dr=nil
who,ld,cd,me,sg,er,es,sn,sl=0,0,0,0,0,0,0,0,0
function nm(g,k) for _,q in ipairs(Z[z]) do if q[2]==g and (q[3] or not k) then return q[1] end end return g<0 and "Private" end
function fd(t,i,d) for _,q in ipairs(t) do if q[2]==i then return q[1] end end return d..i end
function cn(i) return fd(P,i,"ID ") end
function sx(i) return fd(SN,i,"Site ") end
function gi(i) return fl(I.getNumber(i)) end
function say(s) ms=s mt=75 end
function go(n,l,i) S[#S+1]={n,l,i or 1} end
function oo(v) return v and "On" or "Off" end
function no() S={} if dr then say("Trunked Only") end return dr end
function call(q) if no() then return end id=q[2] go("Call",q[1]) end
function scan() if dr then no() else sc=not sc say("Scan "..oo(sc)) end end
function pwr() hi=not hi say(hi and "High Power" or "Low Power") end
function zone()
 local l={}
 for i,q in ipairs(Z) do l[i]={q[1],function() z=i c=1 id=0 S={} end} end
 go("Zone",l,z)
end
function app(n) S={} vt=0 mt=0 ap=n at=20 end
function lite() bl=bl%4+1 end
function night() ni=not ni end
function volm() vt=150 end
ST={{"Volume",volm,function() return vol end},
{"Backlight",lite,function() return bl*25 .."%" end},
{"Night Mode",night,function() return oo(ni) end},
{"Tx Power",pwr,function() return hi and "High" or "Low" end}}
MN={{"Contacts",function() app(1) end},{"Messages",function() app(2) end},{"Page",function() app(3) end},{"Zone",zone},{"Scan",scan,function() return oo(sc) end},
{"Settings",function() go("Settings",ST) end},
{"Radio Info",function() go("Radio Info",{{A},{"Radio ID",nil,function() return me end},{"Site",nil,function() return sn>0 and sx(sn) or "None" end},{"Signal",nil,function() return fl(sl*100).."%" end}}) end}}
AC={function() S={} zone() end,scan,pwr,function() em=true mt=0 S={} id=0 end,function() app(1) end,volm,lite,night,function() end,function() app(2) end,function() app(3) end,function() if not no() then fs=20 end end}
function act(a)
 if a>200 then app(a) elseif a>100 then local q=P[a-100] if q then call(q) end else AC[a]() end
end
function key(k)
 local s=S[#S]
 if k==2 or k==3 then vol=math.max(0,math.min(20,vol+k*2-5)) vt=90 return end
 if k==11 then
  if vt>0 then vt=0 elseif em then em=false say("Emerg Clear")
  else S[#S]=nil id=0 end
  return
 end
 if k>6 then if O[k+5]==9 then act(O[k+1]) else pk=k end return end
 if vt>0 then if k==5 then vt=0 else key(k==4 and 3 or 2) end return end
 if s then
  if s[1]=="Call" then return end
  local n=#s[2]
  if k==4 then s[3]=(s[3]-2)%n+1 elseif k==6 then s[3]=s[3]%n+1
  elseif s[2][s[3]][2] then s[2][s[3]][2]() end
 elseif k==5 then go("Menu",MN)
 else c=(c-1+(k==4 and 1 or -1))%(#Z[z]-1)+1 end
end
function W(o)
 if o~=(pw>0) then pw=o and 1 or 0 pt=0 S={} em=false sc=false id=0 vt=0 mt=0 end
end
gb=I.getBool
function onTick()
 t=t+1 b=gi(3) h=gi(4) it=h>0 and 0 or it+1 vt=vt-1 mt=mt-1
 local g=gb(4)
 if g~=il then il=g if O[7]==1 or O[7]==2 and not g then W(g) end
 elseif b==1 and h==1 then W(pw==0) end
 if pw==1 then
  pt=pt+1 if pt>100 then pw=2 end
 elseif pw==2 and b>1 and b<12 and (b<4 or ap==0 and not gb(13)) and (h==1 or h>25 and h%6==0 and (b<5 or b==6)) then key(b) end
 local on=pw==2
 fs=fs-1
 if pk>0 then
  local k=pk
  if not on or gb(13) then pk=0
  elseif b~=k then pk=0 act(O[k+1])
  elseif h>44 then pk=0 act(O[k+5]) end
 end
 tx=on and gb(5)
 rx=on and gb(3)
 at=at-1 if at<0 or gb(13) then ap=0 end
 local cr=gi(28)
 if cr~=cl then cl=cr if cr>0 and on then call({cn(cr),cr}) elseif cr<0 and em then em=false say("Emerg Clear") end end
 who=gi(1) ld=gi(2) cd=gi(7) me=gi(8) sg=gi(9) g=gi(10) if g~=er and g>0 and g~=me or it>900 and id==0 then S={} end er=g es=gi(11) sn=gi(19) sl=I.getNumber(20)
 dr=Z[z][c+1][4]
 local q,w=dr or id>0 and -id or Z[z][c+1][2],0
 for i=5,6 do
  local g=gi(i)
  if g~=0 and (g==q or w==0 and id==0 and (g==-me or sc and nm(g,1))) then w=g end
 end
 local o={on,on and (gb(2) or b==12),em,sc,on and hi,rx}
 local g=gi(26)
 local v={on and vol/20 or 0,z,c,q,id,w,(fs>0 and 1000 or 0)+pw*100+vol,ap,b,h,gi(23),gi(24),gi(25),g,gi(27),me,bl,ni and 1 or 0,pw,(g==-me or g==Z[z][c+1][2] or g>0 and sc and nm(g,1)) and 1 or 0,Z[z][c+1][2],er,gi(29),sn,sg,pt}
 o[7]=tx o[8]=dr~=nil
 for i=1,8 do output.setBool(i,o[i]) end
 for i=1,26 do output.setNumber(i,v[i]) end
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
function stat(d) return tx and "Transmitting" or cd==6 and "Found "..sx(sn) or rx and cn(who) or ({"Requesting","System Busy","No Response","Searching","Denied"})[cd] or d end
function onDraw()
 if s.getHeight()>200 then vx=16 vy=2 else vx=0 vy=1 end
 if pw<2 then return end
 m=bl/4
 if ni then C(3,6,16) else C(165,180,195) end
 R(76,14,130,98)
 local p=S[#S]
 if em then
  if t%40<20 then C(200,10,10) else C(90,0,0) end
  R(76,25,130,87) C(255,255,255) M("EMERGENCY",141,46,2) M(tx and "Transmitting" or "Back to clear",141,78)
 elseif not p then
  J()
  if er>0 and er~=me then
   if t%40<20 then C(220,10,10) end
   T("EMERG "..cn(er),81,31) if es>0 then T("at "..sx(es),81,41) end
  else T(Z[z][1],81,31) end
  J() M(ld~=0 and nm(ld) or Z[z][c+1][1],141,51,2)
  M(stat(dr and "Freq "..dr or "Ch "..c),141,78)
  for i=1,4 do
   C(8,40+i%2*18,130) R(43+i*33,99,i<4 and 33 or 31,13) C(230,235,240) M(KL[i],59+i*33,102)
  end
 else
  C(8,50,140) R(76,25,130,12) C(235,240,245) T(p[1],80,27)
  if p[1]=="Call" then
   J() M(p[2],141,50,2) M("ID "..id,141,72) M(stat("Hold PTT to talk"),141,88)
  else
   local f=math.max(0,p[3]-6)
   for i=1,6 do
    local q=p[2][i+f]
    if q then
     local w=27+i*12
     if i+f==p[3] then C(20,90,200) R(76,w-2,130,11) C(255,255,255) else J() end
     T(q[1],80,w)
     if q[3] then local e=tostring(q[3]()) T(e,204-#e*6,w) end
    end
   end
  end
 end
 if vt>0 or mt>0 then
  C(150,170,200) R(84,50,114,34) C(8,16,36) R(85,51,112,32) C(235,240,245)
  if vt>0 then
   T("Volume",90,55) T(vol,180,55)
   for i=0,19 do if i<vol then C(40,200,70) else C(40,50,70) end R(91+i*5,68,4,10) end
  else M(ms,141,64) end
 end
end
