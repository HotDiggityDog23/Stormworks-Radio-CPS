TS="@TGS@"
PS="@CONTACTS@"
NS="@SITES@"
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
sel,pv,mon,vol,t,ak,ec,et,dn,hx,hy=1,0,true,@VOL@,0,0,0,0,false,-1,-1
hit,lcr,eg,inc,on,talk,ptt=0,0,0,0,false,false,false
V={{0,0,0,0},{0,0,0,0}}
er,es,cd,sn,sg=0,0,0,0,0
-- buttons: 13 PTT 14 monitor 15 volume down 16 volume up 17 emergency 18 info strip
B={}
for i=1,12 do B[i]={4+(i-1)%3*69,18+(i-1)//3*33,66,30} end
for i,q in ipairs{{4,171,96,38},{104,171,50,18},{104,191,24,18},{130,191,24,18},{158,171,50,38},{4,151,204,17}} do B[12+i]=q end
function onTick()
 t=t+1
 on=gb(1)
 for k=1,2 do for i=1,4 do V[k][i]=gi(k*4-4+i) end end
 cd=gi(9) sg=gi(10) er=gi(11) es=gi(12) sn=gi(19) talk=gb(3)
 local x,y,d=gn(27)/2,gn(28)/3,on and gb(2)
 if d and not dn then
  hit=0
  for i,b in ipairs(B) do if x>=b[1] and y>=b[2] and x<b[1]+b[3] and y<b[2]+b[4] then hit=i end end
  local h=hit
  if h>0 and h<13 and TG[h] then sel=h pv=0 end
  if h==14 then mon=not mon end
  if h==15 then vol=math.max(0,vol-1) elseif h==16 then vol=math.min(10,vol+1) end
  if h==17 and er~=0 then ec=er*10+(ak==er and 2 or 1) et=8 ak=er end
  if h==18 and inc>0 then pv=inc end
 end
 if not d then hit=0 end
 dn=d
 ptt=hit==13
 et=et-1 if et<0 then ec=0 end
 if er~=ak and er~=0 or er==0 and ec==0 then ak=0 end
 local cr=gi(29)
 if cr~=lcr then lcr=cr if cr>0 then pv=cr end end
 local g,w,mt=pv>0 and -pv or TG[sel][2],0,0
 inc=0
 -- answer a private call on the call that is already up
 for k=1,2 do local q=V[k] if pv>0 and q[1]==-ME and (q[2]==pv or q[2]==ME) then g=-ME end end
 for k=1,2 do
  local q=V[k]
  if q[1]~=0 then
   if q[1]==-ME and q[2]~=ME then inc=q[2] end
   if q[1]==g then w=g elseif q[1]==-ME then if w==0 then w=-ME end end
   if q[2]==er and er~=0 and q[1]>0 then eg=q[1] end
  end
 end
 if er==0 then eg=0 end
 if mon then for k=1,2 do local q=V[k][1] if q>0 and q~=w then for _,z in ipairs(TG) do if z[2]==q then mt=q end end end end end
 for i=1,32 do output.setNumber(i,gn(i)) output.setBool(i,gb(i)) end
 local o={g,w,ec,mt,on and vol/10 or 0,pv}
 for i=1,6 do output.setNumber(12+i,o[i]) end
 output.setBool(10,on and ptt)
 output.setBool(11,on and er~=0 and ak~=er)
end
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
function box(i,r,g,b,tx,k)
 local q=B[i]
 if hit==i then r=r+40 g=g+40 b=b+40 end
 C(r,g,b) R(q[1],q[2],q[3],q[4])
 C(235,240,245) M(tx,q[1]+q[3]/2,q[2]+q[4]/2-(k or 1)*3.5,k)
end
function onDraw()
 C(10,13,17) s.drawClear()
 if not on then C(60,66,74) M("Console Off",168,100,2) return end
 C(24,32,44) R(0,0,336,14)
 C(235,240,245) T(CN,5,4)
 if sn>0 then
  C(150,190,230) T(sx(sn),331-#sx(sn)*6,4)
  for i=0,3 do if i<sg then C(40,200,70) else C(50,60,72) end R(308-#sx(sn)*6+i*4,9-i*2,3,i*2+2) end
 else C(240,190,30) T("Searching",277,4) end
 local fz=t%30<15
 for i=1,12 do
  local g,b=TG[i],B[i]
  if g then
   local q
   for k=1,2 do if V[k][1]==g[2] then q=V[k] end end
   local me=i==sel and pv==0
   if me then C(90,170,255) R(b[1]-1,b[2]-1,68,32) end
   if er~=0 and eg==g[2] and fz then C(200,15,15)
   elseif q and q[3]==1 then if q[2]==ME then C(150,30,25) else C(15,110,50) end
   elseif me then C(24,62,112) else C(34,42,53) end
   R(b[1],b[2],b[3],b[4])
   C(240,244,248) T(g[1]:sub(1,10),b[1]+4,b[2]+3)
   if q then
    if q[3]==1 then C(240,244,248) else C(150,165,180) end
    T(cn(q[2]):sub(1,10),b[1]+4,b[2]+12)
    T(sx(q[4]):sub(1,10),b[1]+4,b[2]+21)
   else C(110,124,138) T("Idle",b[1]+4,b[2]+12) end
  end
 end
 local z=B[18]
 if er~=0 then
  if fz or ak==er then C(170,12,12) else C(90,0,0) end
  R(z[1],z[2],z[3],z[4]) C(255,255,255)
  T(("EMERGENCY "..cn(er)):sub(1,24),8,156) T(sx(es):sub(1,8),204-#sx(es):sub(1,8)*6,156)
 else
  if inc>0 and pv~=inc then C(120,80,10) else C(24,32,44) end
  R(z[1],z[2],z[3],z[4]) C(235,240,245)
  if inc>0 and pv~=inc then T((cn(inc)):sub(1,14).." private: tap",8,156)
  else
   T("To "..(pv>0 and cn(pv).." only" or TG[sel][1]):sub(1,20),8,156)
   local e=talk and "Talking" or ({"Wait","Busy","No Reply","No Site","Denied"})[cd]
   if e then C(240,190,30) T(e,204-#e*6,156) end
  end
 end
 if talk then box(13,170,30,25,"TALKING",2) elseif cd==2 then box(13,130,90,10,"WAIT",2) else box(13,28,80,140,"TALK",2) end
 if mon then box(14,20,100,50,"MON ON") else box(14,40,48,60,"MON OFF") end
 box(15,40,48,60,"-") box(16,40,48,60,"+")
 C(90,200,240) R(104,210,vol*5,2)
 if er~=0 then if ak==er then box(17,120,70,10,"CLEAR") else box(17,190,20,20,"ACK",2) end else box(17,26,30,36,"") end
end
