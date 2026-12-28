local gn,gb=input.getNumber,input.getBool
local ME,SYS,TOT,RT,EM=@ME@,@SYS@,@TOT@,@RT@,@EM@
local SL={@SITES@}
local B={{3,11,22,22},{19,22,25,50},{44,22,25,50},{216,12,26,29},{216,45,26,29},{216,78,26,29},
{74,122,31,24},{108,122,31,24},{142,122,31,24},{176,122,31,24},{214,122,30,24},{11,93,50,50}}
local V={{0,0,0,0,0},{0,0,0,0,0}}
local si,CD,CU=1,SL[1][2],SL[1][3]
local st,F,tm,set,age,nr,lc=0,CD,0,0,99,99,-1
local op,tgt,seq,tries,kf,land,ctr=0,0,math.random(1,9999),0,1,0,0
local lp,lock,ems,code,ct,tpt,bonk=false,false,false,0,0,0,0
local ack={0,0,0}
local er,es,b,h,dn=0,0,0,0,false
-- messages: request number, op, target, result (0 waiting 1 sent 2 failed), last one heard
local mq,mo,mg,mr,mi=0,0,0,1,{0,0,0,0}
-- emergency open mic
local hot,hp,le=0,false,false
-- sound outputs: startup, menu 1, menu 2, scan on, scan off (ticks left), waiting key beep
-- button site search: running, last request
local man,lm=false,false
-- sites heard in a button search {id, percent}, ticks to keep reporting them
local sr,rt,u={},0,0
local so,kp,kd,lw,ls={0,0,0,0,0},0,0,0,false
-- registration: site last registered on, ticks to wait (-1 none), last roll call
local gs,rg,rc=0,-1,0
-- talkaround: talking, last heard radio, ticks until its emergency is forgotten, emergency beacon timer
local dt,ds,et,bt=false,0,0,0
local sk,best,bs,cs,rs,hd=0,nil,0,0,0,0
local function tune(f) if f~=F then F=f set=4 age=99 end end
local function send() seq=seq%9999+1 st=2 tm=0 F=CU end
local function deny(c) code=c ct=120 bonk=25 lock=true end
local function grant(k,g) kf=k land=g st=5 tm=0 tpt=35 code=0 F=V[k][5] end
local function other(g)
 for k=1,2 do local v=V[k] if v[1]==g and v[2]~=ME and v[3]==1 then return true end end
end
-- roaming: listen to each site in turn, keep the strongest
local function nxt()
 sk=sk+1 tm=0 hd=0
 if sk<=#SL then tune(SL[sk][2]) return end
 st=0 rs=600
 if best and best~=si and bs>cs+(man and 0 or .02) then
  si=best CD=SL[si][2] CU=SL[si][3] ems=false nr=0
 elseif cs>0 then nr=0
 end
 tune(CD)
 if man then
  rt=300
  if best then so[4]=20 code=6 ct=120 else bonk=25 code=4 ct=120 end
  man=false
 end
end
function onTick()
 local on,em,sig,mm=gb(4),gb(6),gn(25),gn(29)
 if em and not le then hp=EM>0 end
 if not on or not em then hot=0 end
 local p,D=gb(5) or hot>0,on and gb(9)
 local rq=math.floor(mm/10000)
 if rq>0 and rq~=mq then mq=rq mo=mm%10000 mg=gn(30) mr=0 end
 local d,x,y=gb(1),gn(23),gn(24)
 if gn(32)>200 then x=x-16 y=y/2 end
 if d then
  if not dn then
   b=0 h=0
   for i,r in ipairs(B) do if x>=r[1] and y>=r[2] and x<r[1]+r[3] and y<r[2]+r[4] then b=i end end
  end
  h=h+1
 else b=0 h=0 end
 dn=d
 for i=1,5 do so[i]=so[i]-1 end
 kd=kd-1
 if rg>0 then rg=rg-1 end
 local w,sc=math.floor(gn(28)/100)%10,gb(7)
 if w==1 and lw==0 then so[1]=225 end
 if w==0 then so={0,0,0,0,0} kp=0 end
 lw=w
 if w==2 and d and h==1 and b>3 and b<12 then kp=b==11 and 3 or 2 kd=8 end
 if sc~=ls and w==2 then so[sc and 4 or 5]=20 kp=0 end
 ls=sc
 if em~=le then kp=0 end
 le=em
 if kp>0 and kd<=0 then so[kp]=8 kp=0 end
 local c=gn(st==8 and 16 or 2)
 if set>0 then set=set-1 lc=c
 elseif st==8 then
  if gn(13)==SYS and gn(14)~=ME and gn(15)>6 and gn(15)<9 and c~=lc and not dt then
   lc=c age=0 ds=gn(14)
   if gn(15)==7 then er=ds es=0 et=600 end
  else age=age+1 end
 elseif gn(1)==SYS and gn(17)==SL[st==7 and sk or si][2] and c~=lc then
  lc=c age=0 hd=hd+1
  if st~=7 then
   for k=1,2 do for i=1,5 do V[k][i]=gn(k*5-3+i) end end
   ack={gn(13),gn(14),gn(16)} er=gn(15) es=gn(18)
   if gn(19)>0 then mi={gn(19),gn(20),gn(21),gn(22)} end
  end
 else age=age+1 end
 local live=age<8
 if live and st<7 then
  if SL[si][1]~=gs then gs=SL[si][1] rg=math.random(20,200) end
  if mi[2]==1900 and mi[1]~=rc then rc=mi[1] rg=math.random(20,900) end
 end
 if not on then gs=0 rg=-1 end
 if st==8 then nr=99 elseif live and st~=7 or st==2 or st==5 then nr=0 elseif st~=7 then nr=nr+1 end
 local np=p and not lp
 lp=p
 if not p then lock=false end
 if hot>0 and lock and tm>60 then lock=false end
 if st==5 or dt then hot=hot-1 end
 tpt=tpt-1 bonk=bonk-1 ct=ct-1 rs=rs-1
 if ct<=0 and code~=1 then code=0 end
 tm=tm+1
 if nr>60 and mr==0 and st~=7 then mr=2 end
 local fs=gn(28)>999
 if fs and not lm and on and st~=2 and st~=5 and st~=7 then
  man=true sr={} st=7 sk=0 best=nil bs=0 cs=0 nxt()
 elseif fs and not lm and st==7 and not man then man=true sr={} sk=0 best=nil bs=0 cs=0 nxt() end
 lm=fs
 u=u+1 rt=rt-1
 if not on then rt=0 end
 local rr=man and 1 or rt>0 and 2 or 0
 if rr>0 and #sr>0 then local q=sr[u%#sr+1] rr=rr*100000+q[1]*1000+q[2] else rr=rr*100000 end
 if D and st~=8 then
  st=8 dt=false man=false code=0 er=0 bt=0 rt=0 mi={0,0,0,0} land=0
  for k=1,2 do V[k]={0,0,0,0,0} end
 elseif st==8 and not D then
  st=0 dt=false er=0 code=0 nr=30 hot=0 tpt=0
  if em then ems=false hp=false end
 end
 if not on then
  dt=false man=false
  if mr==0 then mr=2 end
  st=0 tune(CD) code=0 tpt=0 bonk=0 nr=99 rs=0
 elseif st==8 then
  tune(gn(26))
  if mr==0 then mr=2 end
  et=et-1 bt=bt-1
  if et<0 then er=0 end
  if em and hot<=0 and (hp or bt<0 and not live) then hot=hp and EM*60 or 20 hp=false bt=300 end
  if not em then bt=0 end
  if dt then
   age=99
   if not p then dt=false set=4 elseif tm>TOT*60 then dt=false set=4 deny(2) end
  elseif p and not lock and (np or hot>0) then
   if live and hot<=0 then deny(2) else dt=true tm=0 code=0 if hot<=0 then tpt=35 end end
  end
 elseif st==7 then
  if nr>60 or man then code=4 ct=2 if np and nr>60 then deny(4) end end
  if live and hd>3 then
   local q=sig>0 and sig or .5
   if sk==si then cs=q end
   if q>bs then bs=q best=sk end
   if man then sr[#sr+1]={SL[sk][1],sig>0 and math.min(100,math.floor(sig*100+.5)) or 101} end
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
   local w=gn(27)
   if em~=ems then op=em and 3 or 4 tgt=gn(26) tries=0 send()
   elseif mr==0 then op=mo tgt=mg tries=0 send()
   elseif rg==0 and not p then op=5 tgt=0 tries=0 send()
   else
    for k=1,2 do
     if w~=0 and V[k][1]==w and V[k][3]>0 then kf=k land=w st=4 tune(V[k][4]) break end
    end
    if st==0 and p and not lock then op=1 tgt=gn(26) tries=0 code=1 send() end
   end
  end
 elseif (st==3 or st==6) and op==1 and live and other(tgt) then
  deny(2) st=0
 elseif st==2 then
  if tm>10 then st=3 tm=0 tune(CD) end
 elseif st==3 then
  local mine=live and ack[1]==ME and ack[3]==seq
  if op==1 then
   if not p then st=0
   elseif mine and ack[2]==3 then deny(5) st=0
   elseif mine and ack[2]==2 then
    if code~=2 then bonk=25 end
    code=2 ct=200 st=6 tm=0
   elseif live then
    for k=1,2 do if V[k][1]==tgt and V[k][2]==ME and V[k][3]==1 then grant(k,tgt) break end end
   end
  elseif mine then
   st=0
   if op>999 then mr=ack[2]==1 and 1 or 2
   elseif op==5 then rg=-1
   else ems=op==3 if ems and hp then hp=false hot=EM*60 end end
  end
  if st==3 and tm>30+ME%5*6 then
   tries=tries+1
   if tries>5 then st=0 if op==1 then deny(3) elseif op>999 then mr=2 elseif op==5 then rg=900 end else send() end
  end
 elseif st==6 then
  if op==1 and not p then st=0 elseif tm>45+ME%7*5 then tries=0 send() end
 elseif st==4 then
  local v=V[kf]
  if nr>60 or em~=ems or mr==0 and v[3]==2 or (live and (v[1]~=land or v[3]==0 or gn(27)~=land and tm>10)) then st=0
  elseif np then
   if live and (v[3]==2 or v[2]==ME) then grant(kf,land) else deny(2) end
  end
 elseif st==5 then
  if not p then st=4 tm=0 tune(V[kf][4])
  elseif tm>TOT*60 then deny(2) st=4 tm=0 tune(V[kf][4]) end
 end
 local tx=st==2 or st==5 or dt
 local v=V[kf]
 local rx=on and live and (st==8 or st==4 and v[3]==1 and v[2]~=ME)
 ctr=ctr%9999+1
 local o={st==8 and ds or v[2],land,b,h,V[1][3]>0 and V[1][1] or 0,V[2][3]>0 and V[2][1] or 0,code,ME,
 live and math.max(1,math.min(4,math.ceil(sig*4))) or 0,er,es,F,
 tx and SYS or 0,ME,dt and (em and 7 or 8) or st==5 and 9 or op,dt and 0 or st==5 and land or tgt,ctr,seq,nr<=60 and SL[si][1] or 0,sig,gn(28)%100,math.floor(gn(28)/100)%10,mq*10+mr,mi[1],mi[2],mi[3],mi[4],gn(31),rr}
 for i=1,29 do output.setNumber(i,o[i]) end
 o={d,gb(2),rx,gb(3),st==5 or dt,on and nr<=60,tpt>0,bonk>0,on and er~=0 and er~=ME,tx,em,gb(7) and not D,gb(8),so[1]>0,so[2]>0,so[3]>0,so[4]>0,so[5]>0}
 for i=1,18 do output.setBool(i,o[i]) end
end
