local s,m=screen,1
local gn,gb=input.getNumber,input.getBool
local b,pw,vol,tx,rx,sc,em,t=0,0,0,false,false,false,false,0
local B={[4]={216,12,26,29},[5]={216,45,26,29},[6]={216,78,26,29},[7]={74,122,31,24},[8]={108,122,31,24},[9]={142,122,31,24},[10]={176,122,31,24},[11]={214,122,30,24}}
function onTick()
 t=t+1 b=gn(3) vol=gn(21) pw=gn(22) rx=gb(3) tx=gb(5) em=gb(11) sc=gb(12)
end
local function C(r,g,u) s.setColor(r,g,u) end
-- the multiplayer screen is 352x320: same picture, two lines per line
local vx,vy=0,1
local function R(x,y,w,h) s.drawRectF(x+vx,y*vy,w,h*vy) end
local function Y(a,b,c,d,e,f) s.drawTriangleF(a+vx,b*vy,c+vx,d*vy,e+vx,f*vy) end
local function Q(x,y,r)
 if vy<2 then s.drawCircleF(x,y,r) return end
 local n=r<3 and 8 or 24
 for i=1,n do
  local a,b=(i-1)*6.2832/n,i*6.2832/n
  Y(x,y,x+math.cos(a)*r,y+math.sin(a)*r,x+math.cos(b)*r,y+math.sin(b)*r)
 end
end
local function O(i)
 local r=B[i]
 if b==i then C(55,60,68) else C(27,30,34) end
 R(r[1]+1,r[2],r[3]-2,r[4]) R(r[1],r[2]+1,r[3],r[4]-2)
 if pw>0 then C(200,205,210) else C(70,74,80) end
end
function onDraw()
 C(0,0,0) s.drawClear()
 if s.getHeight()>200 then vx=16 vy=2 else vx=0 vy=1 end
 C(13,14,16) R(3,0,314,160) R(0,3,320,154)
 if vy>1 then R(-16,0,352,160) end
 C(24,26,29) R(3,2,314,2)
 C(19,20,23) R(70,8,142,110)
 C(20,22,25) Q(14,22,10)
 local function P() if b==1 then C(255,255,255) elseif pw>0 then C(30,210,60) else C(70,74,80) end end
 P()
 if vy<2 then s.drawCircle(14,22,5) else Q(14,22,6) C(20,22,25) Q(14,22,5) P() end
 R(14,15,1,7)
 C(2,2,3) Q(44,47,26) C(26,28,32) Q(44,47,24) C(15,16,19) Q(44,47,18)
 local a=math.rad(135+vol*13.5)
 if pw>0 then C(220,225,230) else C(80,84,90) end
 Q(44+math.cos(a)*21,47+math.sin(a)*21,2)
 C(b==2 and 255 or 90,90,100) R(32,47,7,1)
 C(b==3 and 255 or 90,90,100) R(50,47,7,1) R(53,44,1,7)
 local f=t%30<15
 if tx or (rx or pw==1) and f then C(20,255,40) else C(8,30,10) end R(4,60,3,11)
 if sc and f and not rx and not tx then C(255,170,0) else C(32,24,6) end R(9,60,3,11)
 if em and f then C(255,10,10) else C(34,8,8) end R(14,60,3,11)
 C(2,2,3) Q(36,118,25)
 if b==12 then C(20,110,35) else C(20,22,25) end
 Q(36,118,21) C(5,5,6) Q(36,118,15) C(120,105,50)
 for i=0,7 do R(math.floor(35.5+math.cos(i*.785)*9),math.floor(117.5+math.sin(i*.785)*9),2,2) end
 R(35,117,2,2)
 C(1,1,2) R(72,10,138,106)
 O(4) Y(229,20,222,32,236,32)
 O(6) Y(222,87,236,87,229,99)
 O(5) for i=0,2 do R(219,56+i*3,6,1) end
 for i=7,10 do O(i) end
 O(11) Y(217,134,222,130,222,138) R(222,133,5,2) Y(230,134,241,134,235.5,128) R(232,134,7,5)
 for i=0,3 do
  local v=42+i*27
  C(1,1,2) R(253,v,58,15) Q(253,v+7,7) Q(309,v+7,7)
  C(20,22,25) for j=0,2 do R(253,v+3+j*4,58,1) end
 end
end
