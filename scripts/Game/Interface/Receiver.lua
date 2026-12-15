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
    P.crest(v,0,0,60,P.aqua,P.ease(d.clock*2))
    for i=1,#d.value do
        local k=P.ease((d.clock-.05*i)*3.5)
        dial(v,d,i,38+i*58+19*(1-k))
    end
end

local function key(v,x,y,button,desc,width)
    P.band(v,x,y-15,width,30,P.ocean,203,5)
    P.box(v,x,y-15,width,30,P.ice,103,1.13,5)
    P.text(v,x+width*.5,y-1,button,14,P.aqua,P.mid,251,.92,true)
    P.label(v,x+width+12,y,desc,15,P.ice,P.left,239,1.)
end

---@param d SignalDial
return function(v,d,w,h)
    local rx=math.floor(w*.5+235)
    local y=math.floor(h*.5)
    local x=rx-753-23*(1-P.ease(d.clock*3.1))
    local step=d:distance(d.cursor)
    local done=d:matched()==#d.value
    nvgSave(v)
    nvgGlobalAlpha(v,min(1,d.clock*6.81))
    P.band(v,0,0,w,h,P.ink,151)
    P.fade(v,0,0,w*.75,h,P.ocean,242,0)
    P.fade(v,0,h-143,w,144,P.ink,0,152,true)
    P.fade(v,0,0,w,137,P.ink,148,0,true)
    P.crest(v,x+17,y-218,38,P.amber)
    P.label(v,x+53,y-218,"方舟收讯    /    "..d.letter[1],16,P.amber,P.left,255,1.34,true)
    P.title(v,x,y-143,d.letter[2],42,P.foam)
    P.fade(v,x,y-96,344,1,P.amber,220,0)
    for i=3,5 do P.label(v,x,y-55+(i-3)*37,d.letter[i],20,P.ice,P.left,248*P.ease((d.clock-.064*i)*3),.71) end
    P.label(v,x,y+98,"已对齐   "..d:matched().." / "..#d.value,16,P.aqua,P.left,250,.97,true)
    for i=1,#d.value do
        local xx=x+66*(i-1)
        local c=d:distance(i)==0 and P.aqua or i==d.cursor and P.amber or P.muted
        P.band(v,xx,y+124,57,4,c,218,2)
        if d.cursor==i then P.kite(v,xx+28,y+126,5,7,c) end
    end
    local button,cue="A  D","转动亮起的圆环，让实心菱形入槽"
    if done then button,cue="E","信号吻合，写入手记"
    elseif step==0 then button,cue="W  S","这一环已对齐，切换到下一环"
    elseif d.hint>0 then
        button=step>0 and "D" or "A"
        cue=(step>0 and "向右转 " or "向左转 ")..math.floor(abs(step)).." 格"
    end
    local offset=P.key(v,x,y+182,button,done and P.aqua or P.amber)
    P.label(v,x+offset+13,y+182,cue,18,P.foam,P.left,255,.36,true)
    if d.error>0 then P.label(v,x,y+226,"尚未对齐，已选中需要调整的圆环",16,P.coral) end
    nvgSave(v)
    nvgTranslate(v,rx,y)
    nvgScale(v,1.09,1.09)
    metal(v,d)
    nvgRestore(v)
    local ox=w*.5-243
    key(v,ox,h-63,"W  S","切换环",62)
    key(v,ox+182,h-63,"F","显示方向",34)
    key(v,ox+358,h-63,"Esc","断开",49)
    nvgRestore(v)
end
