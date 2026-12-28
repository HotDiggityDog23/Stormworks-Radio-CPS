local gn,gb=input.getNumber,input.getBool
-- console radio link. PR 2 asks the site for priority
local ME,SYS,TOT,RT,PR=@ME@,@SYS@,@TOT@,@RT@,@PRI@
local SL={@SITES@}
local V={{0,0,0,0,0,0},{0,0,0,0,0,0}}
local si,CD,CU=1,SL[1][2],SL[1][3]
local st,F,tm,set,age,nr,lc=0,CD,0,0,99,99,-1
local op,tgt,seq,tries,kf,land,ctr=0,0,math.random(1,9999),0,1,0,0
local lp,lock,code,ct,tpt,bonk=false,false,0,0,0,0
local ack={0,0,0}
local er,es=0,0
local mq,mo,mg,mr,mi=0,0,0,1,{0,0,0,0}
local sk,best,bs,cs,rs,hd=0,nil,0,0,0,0
local function tune(f) if f~=F then F=f set=4 age=99 end end
local function send() seq=seq%9999+1 st=2 tm=0 F=CU end
local function deny(c) code=c ct=120 bonk=25 lock=true end
local function grant(k,g) kf=k land=g st=5 tm=0 tpt=35 code=0 F=V[k][5] end
-- a site with the first firmware ignores priority, so every other try is a plain request
local function ask() op=tries%2==0 and PR or 1 code=1 send() end
local function nxt()
 sk=sk+1 tm=0 hd=0
 if sk<=#SL then tune(SL[sk][2]) return end
 st=0 rs=600
 if best and best~=si and bs>cs+.02 then si=best CD=SL[si][2] CU=SL[si][3] nr=0
 elseif cs>0 then nr=0 end
 tune(CD)
end
function onTick()
 local on,sig,mm=gb(3) or @AON@,gn(23),gn(27)
 local p=on and (gb(2) or gb(4))
 local rq=math.floor(mm/10000)
 if rq>0 and rq~=mq then mq=rq mo=mm%10000 mg=gn(28) mr=0 end
 local c=gn(2)
 if set>0 then set=set-1 lc=c
 elseif gn(1)==SYS and gn(17)==SL[st==7 and sk or si][2] and c~=lc then
  lc=c age=0 hd=hd+1
  if st~=7 then
   for k=1,2 do for i=1,5 do V[k][i]=gn(k*5-3+i) end end
   V[1][6]=gn(24)%100 V[2][6]=math.floor(gn(24)/100)
   ack={gn(13),gn(14),gn(16)} er=gn(15) es=gn(18)
   if gn(19)>0 then mi={gn(19),gn(20),gn(21),gn(22)} end
  end
 else age=age+1 end
 local live=age<8
 if live and st~=7 or st==2 or st==5 then nr=0 elseif st~=7 then nr=nr+1 end
 local np=p and not lp
 lp=p
 if not p then lock=false end
 tpt=tpt-1 bonk=bonk-1 ct=ct-1 rs=rs-1 tm=tm+1
 if ct<=0 and code~=1 then code=0 end
 if nr>60 and mr==0 and st~=7 then mr=2 end
 if not on then
  if mr==0 then mr=2 end
  st=0 tune(CD) code=0 tpt=0 bonk=0 nr=99 rs=0
 elseif st==7 then
  if nr>60 then code=4 ct=2 if np then deny(4) end end
  if live and hd>3 then
   local q=sig>0 and sig or .5
   if sk==si then cs=q end
   if q>bs then bs=q best=sk end
   nxt()
  elseif tm>25 then nxt() end
 elseif st==0 then
  tune(CD) land=0
  if code==1 then code=0 end
  if nr>60 then
   for k=1,2 do V[k][1]=0 V[k][3]=0 end
   er=0
   if np then deny(4) end
   code=4 ct=2
  end
  if #SL>1 and not p and (nr>60 and tm>20 or rs<=0 and live and sig>0 and sig<RT) then
   st=7 sk=0 best=nil bs=0 cs=0 nxt()
  elseif live then
   local w=gn(26)
   if mr==0 then op=mo tgt=mg tries=0 send()
   else
    for k=1,2 do
     if w~=0 and V[k][1]==w and V[k][3]>0 then kf=k land=w st=4 tune(V[k][4]) break end
    end
    if st==0 and p and not lock and gn(25)~=0 then tgt=gn(25) tries=0 ask() end
   end
  end
 elseif st==2 then
  if tm>10 then st=3 tm=0 tune(CD) end
 elseif st==3 then
  local mine=live and ack[1]==ME and ack[3]==seq
  if op<3 then
   if not p then st=0
   elseif mine and ack[2]==3 then deny(5) st=0
   elseif mine and ack[2]==2 then
    if code~=2 then bonk=25 end
    code=2 ct=200 st=6 tm=0
   elseif live then
    for k=1,2 do if V[k][1]==tgt and V[k][2]==ME and V[k][3]==1 then grant(k,tgt) break end end
   end
  elseif mine then st=0 mr=ack[2]==1 and 1 or 2 end
  if st==3 and tm>30+ME%5*6 then
   tries=tries+1
   if tries>5 then st=0 if op<3 then deny(3) else mr=2 end
   elseif op<3 then ask() else send() end
  end
 elseif st==6 then
  if not p then st=0 elseif tm>45 then tries=0 ask() code=2 end
 elseif st==4 then
  local v,w=V[kf],gn(26)
  if nr>60 or mr==0 or (live and (v[1]~=land or v[3]==0 or w~=land and tm>10)) then st=0
  elseif np or p and not lock and v[3]==2 then
   if live and (v[3]==2 or v[2]==ME) and land==gn(25) then grant(kf,land)
   elseif PR==2 or land~=gn(25) then tgt=gn(25) tries=0 ask()
   else deny(2) end
  end
 elseif st==5 then
  if not p then st=4 tm=0 tune(V[kf][4])
  elseif tm>TOT*60 then deny(2) st=4 tm=0 tune(V[kf][4]) end
 end
 local tx,v=st==2 or st==5,V[kf]
 -- second antenna: a busy talkgroup other than the selected one
 local fm=CD
 for k=1,2 do if gn(31)~=0 and V[k][1]==gn(31) and V[k][3]>0 then fm=V[k][4] end end
 ctr=ctr%9999+1
 local o={V[1][3]>0 and V[1][1] or 0,V[1][2],V[1][3],V[1][6],V[2][3]>0 and V[2][1] or 0,V[2][2],V[2][3],V[2][6],code,
 live and math.max(1,math.min(4,math.ceil(sig*4))) or 0,er,es,
 tx and SYS or 0,ME,st==5 and 9 or op,st==5 and land or tgt,ctr,seq,nr<=60 and SL[si][1] or 0,F,fm,mq*10+mr,mi[1],mi[2],mi[3],mi[4],gn(29),gn(30),gn(32)}
 for i=1,29 do output.setNumber(i,o[i]) end
 o={on,gb(1),st==5,tx,tpt>0,bonk>0,on and nr<=60,on and st==4 and live and v[3]==1 and v[2]~=ME}
 for i=1,8 do output.setBool(i,o[i]) end
end
