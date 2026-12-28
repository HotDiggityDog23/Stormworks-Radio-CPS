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
-- units: id, on, last heard, site
U={}
UX={}
function unit(i) if not UX[i] then UX[i]={i,false,0,0} U[#U+1]=UX[i] end return UX[i] end
for _,k in ipairs(P) do if k[2]~=ME then unit(k[2]) end end
Q={} old={}
t,tab,su,off,pick,at,nt,rq,cr,ct,le,lec,ol,rs,sc,sg=0,1,0,0,false,0,0,0,0,0,0,0,0,-1,0,0
sk=0
cur,wt,ek,ntx,dn,on,hit,q=nil,nil,nil,"",false,false,0,0
function say(s) ntx=s nt=150 end
function seen(i,z) if i>0 and i~=ME then local u=unit(i) u[2]=true u[3]=t if z>0 then u[4]=z end end end
-- kinds: 1 message 3 call alert 4 radio check 6 page 7 reply 8 emergency 9 roll call
function send(k,c,g) Q[#Q+1]={k,c,g} if k<7 then say("Sending") end end
function roll() send(9,0,0) rs=t end
function mine(g) if g==-ME then return true end for _,z in ipairs(TG) do if z[2]==g then return true end end end
function got(k,c,g,s)
 if k==9 then if c>0 then seen(s,c) end return end
 seen(s,0)
 if k==6 or not mine(g) then return end
 if k==7 then
  if g>0 then return end
  if c==8 and ek and ek[2]==s then say(ek[1]==0 and "Emergency Ack OK" or "Emergency Cleared") ek=nil
  elseif wt and wt[2]==s then say(wt[1]==1 and "Delivered" or wt[1]==3 and "Alert Received" or "Radio On Air") wt=nil end
  return
 end
 if g<0 and k<5 then Q[#Q+1]={7,k,-s} end
 if k==1 then at=35 elseif k==3 then say("Alert "..cn(s)) at=70 end
end
function items() return pick and X or tab==1 and U or tab==2 and G2 or {} end
-- buttons: 1-3 tabs, 4 5 6 up middle down, 7-10 actions, 11+ rows
function find(x,y)
 if x<214 or x>=332 then return 0 end
 if y>=18 and y<31 then return 1+fl((x-214)/40) end
 if y>=33 and y<141 then return 11+fl((y-33)/12) end
 if y>=142 and y<154 then return 4+fl((x-214)/40) end
 if y>=171 and y<209 then return (y<190 and 7 or 9)+(x<273 and 0 or 1) end
 return 0
end
function press(h)
 local n=9
 if h>0 and h<4 then tab=h off=0 pick=false
 elseif h==4 then off=math.max(0,off-n)
 elseif h==6 then if off+n<#items() then off=off+n end
 elseif h==5 then if tab==1 and not pick then roll() say("Roll Call") end
 elseif h>10 then
  local i=h-10+off
  local e=items()[i]
  if not e then if tab==1 and not pick then su=0 end return end
  if pick then send(1,i,su>0 and -su or q) pick=false off=0
  elseif tab==1 then su=su==e[1] and 0 or e[1]
  else send(6,0,e[2]) end
 elseif h>6 and tab==1 then
  if pick then pick=false off=0
  elseif h==10 then pick=true off=0
  elseif su==0 then say("Pick A Unit")
  elseif h==7 then cr=su ct=20
  elseif h==8 then send(3,0,-su)
  elseif h==9 then send(4,0,-su) end
 end
end
function onTick()
 t=t+1
 local o=gb(1)
 if o and not on then rs=-1 ol=0 end
 on=o
 q=gi(13) nt=nt-1 at=at-1 ct=ct-1
 if ct<=0 then cr=0 end
 if not on then Q={} cur=nil wt=nil ek=nil at=0 nt=0 end
 local d=on and gb(2)
 if d and not dn then hit=find(gn(27)/2,gn(28)/3) press(hit) end
 if not d then hit=0 end
 dn=d
 -- roll call soon after power up, then every 10 minutes
 if gi(19)>0 then ol=ol+1 end
 if ol==120 or ol>36000 then ol=121 roll() end
 if rs>=0 and t-rs>3000 then for _,u in ipairs(U) do if u[3]<rs then u[2]=false end end rs=-1 end
 for k=1,2 do
  local g,s,z=gi(k*4-3),gi(k*4-2),gi(k*4-1)
  if g~=0 and z==1 then
   seen(s,gi(k*4))
  end
 end
 local e=gi(11)
 if e~=le then le=e if e>0 then seen(e,gi(12)) elseif ek and ek[1]==0 then ek=nil end end
 local z=gi(15)
 if z~=lec then lec=z if z>0 then ek={z%10-1,z//10,0,0} end end
 if ek then
  ek[4]=ek[4]-1
  if ek[4]<=0 then ek[4]=360 ek[3]=ek[3]+1 if ek[3]>5 then ek=nil say("Unit No Answer") else send(8,ek[1],-ek[2]) end end
 end
 local sq,s=gi(23),gi(26)
 if on and sq>0 and s~=ME then
  local id=s*10000+sq
  if not (old[id] and t-old[id]<1800) then local o=gi(24)-1000 got(o//100,o%100,gi(25),s) end
  old[id]=t
 end
 if cur then
  local r=gi(22)
  if r//10==rq and r%10>0 then
   local k=cur[1]
   if k<7 then
    say(r%10>1 and "Not Sent" or k==6 and "Page Sent" or "Sent")
    if r%10==1 then
     sc=sc%99+1 sg=cur[3] sk=k*100+cur[2]
     if cur[3]<0 then wt={k,-cur[3],480} end
    end
   elseif k==8 and cur[2]==1 and r%10==1 then say("Emergency Cleared") end
   cur=nil
  end
 elseif #Q>0 then cur=table.remove(Q,1) rq=rq%99+1 end
 if wt then wt[3]=wt[3]-1 if wt[3]<=0 then wt=nil say("No Answer") end end
 for i=1,32 do output.setNumber(i,gn(i)) output.setBool(i,gb(i)) end
 output.setBool(12,on and at>0)
 for i,v in ipairs{cur and rq*10000+1000+cur[1]*100+cur[2] or 0,cur and cur[3] or 0,cr,tab==3 and 1 or 0,sc*1000+sk,sg} do output.setNumber(({14,16,17,18,20,21})[i],v) end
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
function onDraw()
 if not on then return end
 for i,n in ipairs{"Units","Page","Log"} do bt(i,174+i*40,18,38,13,n,tab==i) end
 C(18,23,30) R(214,33,118,108)
 local l,n=items(),9
 for i=1,n do
  local e,y=l[i+off],33+(i-1)*12
  if e then
   if hit==10+i then C(50,64,80) R(214,y,118,12) end
   if tab==1 and not pick then
    if e[1]==su then C(28,80,140) R(214,y,118,12) end
    if e[1]==le then C(255,60,50) elseif e[2] then C(40,200,70) else C(70,78,88) end R(217,y+3,5,5)
    if e[2] then C(235,240,245) else C(120,130,142) end T(cn(e[1]):sub(1,17),226,y+2)
   else C(235,240,245) T(e[1]:sub(1,19),217,y+2) end
  end
 end
 if tab==3 then return end
 bt(4,214,142,38,12,"Up") bt(5,254,142,38,12,tab==1 and not pick and "Roll" or "") bt(6,294,142,38,12,"Down")
 local u,x=UX[su],""
 if nt>0 then C(240,190,30) x=ntx
 elseif pick then C(150,190,230) x="Msg to "..(su>0 and cn(su) or tn(q))
 elseif tab==1 and u then C(150,190,230) x=not u[2] and "Not heard" or (u[4]>0 and sx(u[4]) or "Heard").." ".. age(u[3])
 elseif tab==1 then C(110,124,138) x="No unit picked"
 else C(110,124,138) x="Tap to page" end
 T(x:sub(1,19),217,158)
 if pick then bt(7,214,171,118,38,"Cancel")
 elseif tab==1 then bt(7,214,171,57,18,"Call") bt(8,275,171,57,18,"Alert") bt(9,214,191,57,18,"Check") bt(10,275,191,57,18,"Message") end
end
