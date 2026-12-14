-- The mooring bell seen end-on. The pointer is solid. The socket stays hollow until tuned.
local P=require "Game.Interface.Pen"
local cos,sin,abs,min,max,pi=math.cos,math.sin,math.abs,math.min,math.max,math.pi
local tau=2*pi
local function theta(k) return k*pi/6-pi*.5 end
local function reach(v,a,start,stop,c,alpha,size)
    local x,y=cos(a),sin(a)
    P.line(v,x*start,y*start,x*stop,y*stop,c,alpha,size)
end
local function glyph(v,k,r,size,c,stroke)
    nvgSave(v)
    nvgRotate(v,theta(k)+pi*.5)
    P.kite(v,0,-r,size,size*1.19,c,255,stroke)
    nvgRestore(v)
end

---@param d SignalDial
local function dial(v,d,i,r)
    local armed=d.cursor==i
    local value=d.angle[i]
    local goal=d.target[i]
    local tuned=d:distance(i)==0
    local c=tuned and P.aqua or armed and P.amber or P.ice
    local tint=armed and 246 or 137
    P.arc(v,0,0,r,0,tau,P.ink,142,39)
    P.arc(v,0,0,r+18,0,tau,c,armed and 167 or 42,1.16)
    P.arc(v,0,0,r-18,0,tau,c,armed and 167 or 42,1.16)
    if armed then
        P.arc(v,0,0,r,0,tau,c,26,34)
        P.arc(v,0,0,r-15,theta(value)-.24,theta(value)+.24,c,205,2)
    end
    for j=0,11 do
        local a=theta(j)
        if j~=goal then
            reach(v,a,r-3.8,r+3.8,c,tint*.64,1.56)
        end
        P.arc(v,0,0,r,a+.074,a+pi/6-.074,c,tint*.68,1.09)
    end
    if not tuned and armed and d.hint>0 then
        local endK=value+d:distance(i)
        P.arc(v,0,0,r+10,theta(min(value,endK)),theta(max(value,endK)),P.amber,223,2.97)
    end
    glyph(v,goal,r,14.,P.cove)
    glyph(v,goal,r,12.61,tuned and P.aqua or P.amber,2.41)
    glyph(v,value,r,7.91,c)
    P.gleam(v,r*cos(theta(value)),r*sin(theta(value)),3.24,armed and P.foam or c,armed and 1.67 or 1.)
end
local function metal(v,d)
    local t=d.clock
    local r=#d.value*58+53
    P.dot(v,0,0,r+22,P.cove,172)
    P.arc(v,0,0,r+14,0,tau,P.ice,84,1)
    for i=0,107 do
        local a=i*tau/108.
        local n=i%9==0 and 14 or i%3==0 and 8 or 4.66
        reach(v,a,r+11,r+11-n,P.ice,i%9==0 and 212 or 69,1.43)
    end
    for i=0,5 do
        local a=t*.074+i*pi/3
        P.arc(v,0,0,r+23,a,a+.26,P.ice,137,1)
        P.arc(v,0,0,r+24,a,a+.071,P.aqua,213,1.54)
    end
    local cap=50.
    P.arc(v,0,0,cap,0,tau,P.aqua,96,1)
    P.arc(v,0,0,cap,theta(.0),theta(12*d:matched()/#d.target),P.aqua,249,2.4)
    P.capsule(v,0,0,61,P.aqua)
    for i=1,#d.value do dial(v,d,i,38+i*58) end
end

local function key(v,x,y,button,desc,width)
    P.band(v,x,y-15,width,30,P.ocean,203,5)
    P.box(v,x,y-15,width,30,P.ice,103,1.13,5)
    P.text(v,x+width*.5,y-1,button,14,P.aqua,P.mid,251,.92,true)
    P.label(v,x+width+12,y,desc,15,P.ice,P.left,239,1.)
end

---@param d SignalDial
return function(v,d,w,h)
    local rx=math.floor(w*.643)
    local y=math.floor(h*.5)
    local x=rx-637
    local step=d:distance(d.cursor)
    local done=d:matched()==#d.value
    nvgSave(v)
    nvgGlobalAlpha(v,min(1,d.clock*6.81))
    P.band(v,0,0,w,h,P.ink,116)
    P.fade(v,0,0,w*.675,h,P.ocean,231,0)
    P.fade(v,0,h-143,w,144,P.ink,0,152,true)
    P.fade(v,0,0,w,137,P.ink,148,0,true)
    P.capsule(v,x+17,y-192,32,P.amber)
    P.label(v,x+49,y-192,"种源信号    /    "..d.letter[1],15,P.amber,P.left,255,1.34,true)
    P.label(v,x,y-132,d.letter[2],31,P.foam,P.left,255,2.6,true)
    P.fade(v,x,y-96,279,1,P.ice,161,0)
    for i=3,5 do P.label(v,x,y-55+(i-3)*35,d.letter[i],17,P.ice,P.left,241,.71) end
    P.label(v,x,y+96,"调谐进度   "..d:matched().." / "..#d.value,14,P.aqua,P.left,250,.97,true)
    for i=1,#d.value do
        local xx=x+66*(i-1)
        local c=d:distance(i)==0 and P.aqua or i==d.cursor and P.amber or P.muted
        P.band(v,xx,y+124,57,4,c,218,2)
        if d.cursor==i then P.kite(v,xx+28,y+126,5,7,c) end
    end
    local cue="将实心游标转入金色菱形槽"
    if done then cue="信号吻合，按 E 写入"
    elseif d.error>0 then cue="还有信号没有对齐"
    elseif d.hint>0 then
        cue=step==0 and "此环已对齐，用 W / S 换环" or
            (step>0 and "向右按 D    " or "向左按 A    ")..math.floor(abs(step)).." 格"
    end
    P.label(v,x,y+175,cue,17,done and P.aqua or P.amber,P.left,255,.55,true)
    nvgSave(v)
    nvgTranslate(v,rx,y)
    nvgScale(v,1.09,1.09)
    metal(v,d)
    nvgRestore(v)
    local ox=w*.5-363
    key(v,ox,h-63,"W  S","切换环",62)
    key(v,ox+163,h-63,"A  D","转动",62)
    key(v,ox+311,h-63,"F","显示方向",34)
    key(v,ox+471,h-63,"E","写入",34)
    key(v,ox+596,h-63,"Esc","断开",49)
    nvgRestore(v)
end
