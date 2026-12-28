TS="@TGS@"
PS="@CONTACTS@"
NS="@SITES@"
MS="@MSGS@"
PG="@PAGES@"
CN="@NAME@"
ME=@ME@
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
I=input
gn=I.getNumber
gb=I.getBool
fl=math.floor
function gi(i) return fl(gn(i)) end
function PL(s,t) for n,g in s:gmatch("([^=|]+)=(%d+)") do t[#t+1]={n,tonumber(g)} end return t end
TG=PL(TS,{}) P=PL(PS,{}) SN=PL(NS,{})
function fd(t,i,d) for _,q in ipairs(t) do if q[2]==i then return q[1] end end return d..i end
function cn(i) return i==ME and CN or fd(P,i,"ID ") end
function sx(i) return fd(SN,i,"Site ") end
function tn(g) return g<0 and "Private" or fd(TG,g,"TG ") end
G2=PL(PG,{}) X={}
for n in MS:gmatch("[^|]+") do X[#X+1]={n} end
L={} old={} ls={{0,0},{0,0}}
t,off,le,ls1,new,tab,dn,on,hit=0,0,0,0,false,false,false,false,0
-- colors: 0 call 1 message 2 page 3 emergency
function log(i,s,c) table.insert(L,1,{i,s,t,c}) L[31]=nil if not tab then new=true end end
function mine(g) if g==-ME then return true end for _,z in ipairs(TG) do if z[2]==g then return true end end end
function got(k,c,g,s)
 if k==6 then log(s,"Paged "..fd(G2,g,"group "),2)
 elseif k==1 and mine(g) then log(s,X[c] and X[c][1] or "Message "..c,1)
 elseif k==3 and g==(s==ME and g or -ME) then log(s,s==ME and "Alert "..cn(-g) or "Call Alert",1) end
end
function onTick()
 t=t+1
 on=gb(1)
 local w=gi(18)==1
 if w and not tab then off=0 end
 tab=w
 if tab then new=false end
 local x,y,d=gn(27)/2,gn(28)/3,on and tab and gb(2)
 if d and not dn then
  hit=x>=214 and y>=142 and y<154 and fl((x-214)/40) or -1
  if hit==0 then off=math.max(0,off-5) elseif hit==2 and off+5<#L then off=off+5 end
 end
 if not d then hit=-1 end
 dn=d
 for k=1,2 do
  local g,s=gi(k*4-3),gi(k*4-2)
  local l=ls[k]
  if g==0 then ls[k]={0,0}
  elseif gi(k*4-1)==1 and (l[1]~=g or l[2]~=s) then
   ls[k]={g,s}
   local e=L[1]
   if e and e[1]==s and e[2]==tn(g) and t-e[3]<1200 then e[3]=t else local n=new log(s,tn(g),0) new=n end
  end
 end
 local e=gi(11)
 if e~=le then le=e if e>0 then log(e,"EMERGENCY",3) end end
 local sq,s=gi(23),gi(26)
 if on and sq>0 and s~=ME then
  local id=s*10000+sq
  if not (old[id] and t-old[id]<1800) then local o=gi(24)-1000 got(o//100,o%100,gi(25),s) end
  old[id]=t
 end
 local z=gi(20)
 if z~=ls1 then ls1=z if z>0 then z=z%1000 got(z//100,z%100,gi(21),ME) end end
end
function age(a) a=(t-a)//3600 return a<1 and "now" or a<60 and a.."m" or a//60 .."h" end
s=screen
-- the console screen is 672x640: 2 pixels across and 3 down make a square dot
C=s.setColor
function R(x,y,w,h) s.drawRectF(x*2,y*3,w*2,h*3) end
function T(q,w,v,k)
 k=k or 1
 q=tostring(q)
 for i=1,#q do
  for _,e in ipairs(G[q:sub(i,i)] or {}) do R(w+(i-1)*6*k+e[1]*k,v+e[2]*k,k,e[3]*k) end
 end
end
function M(q,w,v,k) T(q,fl(w-(#q*6-1)*(k or 1)/2),v,k) end
function bt(h,x,y,w,e,tx,on)
 if hit==h then C(90,110,130) elseif on then C(28,80,140) else C(40,48,60) end
 R(x,y,w,e) C(235,240,245) M(tx,x+w/2,y+e/2-3)
end
function bt(h,x,tx)
 if hit==h then C(90,110,130) else C(40,48,60) end
 R(x,142,38,12) C(235,240,245) M(tx,x+19,145)
end
function onDraw()
 if not on then return end
 if new and t%40<20 then C(240,190,30) R(327,20,3,3) end
 if not tab then return end
 for i=1,5 do
  local e,y=L[i+off],12+i*21.5
  if e then
   y=fl(y)
   local k=e[4]
   if k==3 then C(255,90,80) elseif k==1 then C(240,200,80) elseif k==2 then C(120,190,255) else C(210,218,226) end
   T(cn(e[1]):sub(1,14),217,y+2) T(e[2]:sub(1,19),217,y+11)
   C(110,124,138) local a=age(e[3]) T(a,330-#a*6,y+2)
  end
 end
 bt(0,214,"Up") bt(2,294,"Down")
 C(110,124,138) T(#L>0 and fl(off/5)+1 .."/"..fl((#L-1)/5)+1 or "Empty",217,158)
end
