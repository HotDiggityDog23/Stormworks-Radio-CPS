-- top line, key labels, start-up screen
A2="@ALIAS@"
W1="@WELCOME@"
NS="@SITES@"
SN={} for n,g in NS:gmatch("([^=|]+)=(%d+)") do SN[#SN+1]={n,tonumber(g)} end
fl=math.floor
gn=input.getNumber
gb=input.getBool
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
function sx(i) for _,k in ipairs(SN) do if k[2]==i then return k[1] end end return "Site "..i end
pw,bl,ni,sn,sg,pt=0,4,false,0,0,0
hi,sc,rx,tx,dr=true,false,false,false,false
function onTick()
 bl=gn(17) ni=gn(18)==1 pw=gn(19) sn=fl(gn(24)) sg=gn(25) pt=gn(26)
 sc=gb(4) hi=gb(5) rx=gb(6) tx=gb(7) dr=gb(8)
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
 m=1
 if pw>0 then C(200,205,210) else C(70,74,80) end
 T("OK",228,56) for i=1,4 do T("P"..i,50+i*34,131) end
 C(150,155,162) T("XPR 5550e",255,20)
 if pw==0 then C(5,7,8) R(76,14,130,98) return end
 m=bl/4
 if pw==1 then
  if ni then C(3,6,16) else C(165,180,195) end
  R(76,14,130,98)
  J() M(W1,141,42,2) M(A2,141,66) C(10,60,170) R(91,84,pt,5) return
 end
 C(8,16,36) R(76,14,130,11)
 C(210,220,230)
 if rx then for i=0,sg-1 do R(79+i*3,22-i*2,2,i*2+1) end end
 T(hi and "H" or "L",94,16)
 if sc and not dr then R(104,15,6,2) R(108,17,2,1) R(107,18,2,1) R(106,19,2,1) R(105,20,2,1) R(104,21,8,2) R(109,19,1,6) R(110,20,1,4) end
 if tx then C(60,230,60) T("TX",190,16) elseif rx then C(240,190,30) T("RX",190,16) elseif dr or sn>0 then local n=dr and "Talkaround" or sx(sn) T(n,204-#n*6,16) end
end
