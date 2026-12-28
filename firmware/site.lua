local gn,fl=input.getNumber,math.floor
local SYS,SID,H,NV,ET=@SYS@,@SITEID@,@HANG@*60,@NV@,@EMGMIN@*3600
local CT,CR=@CT@,@CR@
local FT={@V1T@,@V2T@}
local FR={@V1R@,@V2R@}
local NM="@NAME@"
-- linked sites {id, their control TX}
local LK={@LINKS@}
local AL={@ACCESS@}
local OK for _,v in ipairs(AL) do OK=OK or {} OK[v]=true end
-- slot: tg, source, state (0 free 1 talking 2 hang), timer, heard, tail, site the voice comes from, its freq, priority
local function new(t) return {0,0,0,0,false,t or 0,SID,0,0} end
-- BZ: ticks since a radio was last heard on each voice channel. PQ: console waiting {id, tg, ticks}
local BZ,PQ={99,99},{0,0,0}
local V={new(),new()}
local L,S,R,Q,seen,RQ={-1,-1,-1},{},{},{},{},{}
local u,ack,at,er,ea,on,ms,mt=0,{0,0,0},0,0,0,false,{0,0,0,0},0
local li,lt,lf,ls,lc=1,0,0,0,-1
for i=1,#LK do R[i]={u=-9999,er=0} end
local function call(id,g,p)
 local k,x
 if PQ[3]>0 and PQ[1]~=id then return 2 end
 for i=1,2 do if V[i][3]>0 and V[i][1]==g then
  if V[i][3]==1 and V[i][2]~=id then
   if not p or V[i][9]>0 then return 2 end
   if V[i][7]~=SID then k=i else x=i end
  else k=i end
 end end
 for i=1,NV do if not k and V[i][3]==0 and BZ[i]>20 then k=i end end
 for i=1,NV do if not k and (p or er==id) and V[i][3]==2 then k=i end end
 if not k then if p then PQ={id,g,120} end return 2 end
 if x then V[x]=new() end
 if p then PQ[3]=0 end
 V[k]={g,id,1,0,false,0,SID,0,p and 1 or 0}
 return 1
end
local function post(q,o,g,s)
 local k=s*10000+q
 if q>0 and not (seen[k] and u-seen[k]<1800) then
  local z=o>1900 and RQ or Q
  z[#z+1]={q,o,g,s}
  if o==1801 and er==-g then er=0 end
 end
 seen[k]=u
end
local function remote(j,g,s,f,p)
 local id,k=LK[j][1],nil
 for i=1,2 do if V[i][3]>0 and V[i][1]==g then k=i end end
 if k then
  local v=V[k]
  if v[3]==1 and v[7]~=id and (v[9]>p or v[9]==p and (v[7]~=SID or id>SID)) then return end
 else
  for i=1,NV do if not k and V[i][3]==0 then k=i end end
 end
 if k then V[k]={g,s,1,0,true,0,id,f,p} end
end
local function link()
 lt=lt+1
 local c,id=gn(15),LK[li][1]
 if ls>0 then ls=ls-1 lc=c
 elseif gn(16)==id and c~=lc then
  lc=c lf=lf+1
  local r=R[li]
  r.u=u
  local og,act=gn(25),{}
  for i=0,1 do
   local g=gn(17+i*4)
   if g~=0 and gn(19+i*4)==1 and (i==0 and og%100 or fl(og/100))==id then act[g]=true remote(li,g,gn(18+i*4),gn(20+i*4),fl(gn(32)/(i+1))%2) end
  end
  for i=1,2 do local v=V[i] if v[3]==1 and v[7]==id and not act[v[1]] then v[3]=2 v[4]=0 end end
  local e=gn(27)==id and gn(26) or 0
  if e~=0 and e~=r.er and e==er then er=0 end
  r.er=e
  post(gn(28),gn(29),gn(30),gn(31))
 end
 if #LK>1 and (lf>1 or lt>25) then li=li%#LK+1 lt=0 lf=0 ls=4 end
end
function onTick()
 u=u+1
 on=input.getBool(1)
 if not on then V={new(),new()} er=0 S={} ack={0,0,0} Q={} RQ={} mt=0 ms={0,0,0,0} end
 local id,op,g,c,q=gn(2),gn(3),gn(4),gn(5),gn(6)
 if on and gn(1)==SYS and c~=L[1] and id>0 then
  local s=S[id]
  if not s or s[1]~=q or u-s[2]>120 then
   local r=1
   if OK and not OK[id] then r=3
   elseif op==1 or op==2 then r=call(id,g,op==2)
   elseif op==3 then er=id ea=ET
   elseif op==4 then if er==id then er=0 end
   elseif op==5 then post(q,1900+SID,0,id)
   elseif op>999 then post(q,op,g,id) end
   ack={id,r,q} at=90
   S[id]={q,u}
  end
 end
 L[1]=c
 at=at-1 ea=ea-1 mt=mt-1 PQ[3]=PQ[3]-1
 if at<0 then ack={0,0,0} end
 if ea<=0 then er=0 end
 if on and #LK>0 then link() end
 for k=1,2 do
  local v,b=V[k],k*4+2
  c=gn(b+4)
  local n=gn(b+1)==SYS and c~=L[k+1]
  BZ[k]=n and v[7]==SID and 0 or BZ[k]+1
  n=n and gn(b+3)==v[1]
  L[k+1]=c
  id=gn(b+2)
  v[4]=v[4]+1 v[6]=v[6]-1
  if v[3]==1 and v[7]~=SID then
   for j=1,#LK do if LK[j][1]==v[7] and u-R[j].u>60+30*#LK then v[3]=2 v[4]=0 end end
  elseif v[3]>0 and n and (v[3]==2 and v[4]>9 or id==v[2]) then
   if id~=v[2] then v[9]=0 end
   v[2]=id v[3]=1 v[4]=0 v[5]=true v[7]=SID
  elseif v[3]==1 and v[4]>(v[5] and 12 or 90) then
   if v[5] then v[3]=2 v[4]=0 else V[k]=new(30) end
  elseif v[3]==2 and v[4]>H then V[k]=new(30) end
 end
 if mt<=0 then ms=table.remove(Q,1) or table.remove(RQ,1) or {0,0,0,0} mt=ms[1]>0 and 90 or 0 end
 local e,es=er,er~=0 and SID or 0
 for j=1,#LK do if e==0 and R[j].er~=0 and u-R[j].u<600 then e=R[j].er es=LK[j][1] end end
 local o={SYS,u%9999+1}
 for k=1,2 do local v=V[k] for _,x in ipairs{v[1],v[2],v[3],FT[k],FR[k]} do o[#o+1]=x end end
 local function rx(k) local v=V[k] return v[3]==1 and v[7]~=SID and v[8] or FR[k] end
 for _,x in ipairs{ack[1],ack[2],e,0,ack[3],CT,CR,SID,V[1][7]+V[2][7]*100,FT[1],es,rx(1),rx(2),#LK>0 and LK[li][2] or 0,ms[1],ms[2],ms[3],ms[4],FT[2]} do o[#o+1]=x end
 for i=1,#o do output.setNumber(i,o[i]) end
 output.setNumber(32,V[1][9]+V[2][9]*2)
 output.setBool(1,on)
 for k=1,2 do output.setBool(k+1,on and (V[k][3]>0 or V[k][6]>0)) end
end
function onDraw()
 local s=screen
 local function T(y,x) s.drawText(2,y,x) end
 s.setColor(3,5,8) s.drawClear()
 s.setColor(120,160,200) T(2,SID.." "..NM)
 if on then s.setColor(20,200,50) T(9,"CTL ON AIR") else s.setColor(90,90,90) T(9,"OFF") end
 for k=1,NV do
  local v=V[k]
  if v[3]==1 then s.setColor(220,40,30) elseif v[3]==2 then s.setColor(200,140,0) else s.setColor(70,80,90) end
  T(k*16+3,"V"..k..(v[3]==1 and (v[7]==SID and " TALK" or " LINK"..fl(v[7])) or v[3]==2 and " HANG" or " FREE"))
  if v[3]>0 then T(k*16+10,(v[1]<0 and "P" or "T")..fl(math.abs(v[1])).." "..fl(v[2])) end
 end
 for j=1,#LK do
  if on and u-R[j].u<300 then s.setColor(20,200,50) else s.setColor(200,40,30) end
  T(46+j*7,"LK"..LK[j][1]..(on and u-R[j].u<300 and " UP" or " DOWN"))
 end
 if er~=0 and u%30<15 then s.setColor(255,20,20) T(51,"EMRG "..fl(er)) end
end
