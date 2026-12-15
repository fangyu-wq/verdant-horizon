local UI=require "urhox-libs/UI"
local P=require "Game.Interface.Pen"
local R=require "Game.Interface.Reticle"
local receiver=require "Game.Interface.Receiver"
local Book=require "Game.Journal"
local min,max,floor=math.min,math.max,math.floor
local Pane=UI.Widget:Extend("ExpeditionVisor")
local compass={"N","NE","E","SE","S","SW","W","NW"}

local function shade(v,x,y,w,h,alpha)
    nvgSave(v)
    nvgTranslate(v,x,y)
    nvgScale(v,w*.01,h*.01)
    nvgBeginPath(v)
    nvgRect(v,-100,-100,200,200)
    nvgFillPaint(v,nvgRadialGradient(v,0,0,29,100,nvgRGBA(1,14,19,alpha),nvgRGBA(1,14,19,0)))
    nvgFill(v)
    nvgRestore(v)
end

local function skyline(v,g,x)
    if g.journey.step==12 then
        local a=g.herd[3]
        shade(v,x,46,250,77,175)
        P.label(v,x,35,a.spec.title,17,P.foam,P.mid,250,3.2,true)
        for i=1,3 do
            local c=a.spent[i] and P.muted or a.unclad[i] and P.aqua or P.amber
            local ox=x-108+74*(i-1)
            P.band(v,ox,57,68,4,c,a.spent[i] and 110 or 250)
            P.kite(v,ox+34,59,4,6,P.ocean)
            P.kite(v,ox+34,59,3,4,c)
        end
        return
    end
    if g.journey.step==1 and not g.journey.detour then return end
    local yaw=g.orbit.yaw
    local tick=floor(yaw/5)
    shade(v,x,34,232,54,137)
    for i=tick-10,tick+10 do
        local dx=i*5-yaw
        local fade=max(0.,1.-(dx/52)^2)
        local ox=x+dx*3.4
        if i%9==0 then
            P.label(v,ox,34,compass[(i//9)%8+1],15,P.foam,P.mid,255*fade,1.2,true)
        else
            local len=i%3==0 and 5 or 2
            P.line(v,ox,34-len,ox,34+len,P.foam,233*fade,1.3)
        end
    end
    P.kite(v,x,51,3.2,5.4,P.amber)
end

---@param g ArkSession
local function objective(v,g,w)
    local j,f=g.journey,g.flowers
    local age=j.elapsed-j.changed
    local k=P.ease(j.timer/.63)
    local c=j.edge and P.coral or j.detour and P.aqua or P.amber
    local help=not j.edge and not j.detour and j.idle>6 and not j.interactive and not g.player.aiming
        and j.button~="C" and j.button~="鼠标"
    local tag=Book.roman[j.act].."    /    "..Book.acts[j.act]
    if j.detour then tag="野外花谱    /    "..f.count.." / 5"
    elseif j.step==7 then tag=tag..((g.dial.received[1] or g.dial.received[2]) and "    1 / 2" or "    0 / 2") end
    shade(v,92,54,480,help and 250 or 209,174)
    nvgSave(v)
    nvgTranslate(v,46-17*(1-k),0)
    if j.detour then
        P.dot(v,13,66,30,P.paper,242*k)
        P.posy(v,f.index,13,66,47,k)
    else P.crest(v,19,66,45,c,k) end
    P.label(v,57,43,tag,15,c,P.left,250,2.4,true)
    local title=j.detour and f.name or j.title
    P.title(v,55,82,title,33,P.ink,P.left,2.8,144)
    P.title(v,55,80,title,33,P.foam,P.left,2.8)
    P.kite(v,1,109,4,2.6,c)
    P.fade(v,2,108,326*k,1.4,c,214,0)
    if k<.99 then P.gleam(v,214*k,109,2,c,1.52) end
    local y=140+6*(1-P.ease(age/.27))
    local x=0
    if j.button~="" then
        local width=P.key(v,x,y,j.button,c)
        if age<.48 and not g.player.aiming then
            local r=P.ease(age/.48)
            P.box(v,-7*r,y-14-7*r,width+14*r,28+14*r,c,190*(1-r),1.5,4+4*r)
        end
        x=width+13
    end
    P.label(v,x,y,j.label,18,P.foam,P.left,255,.55,true)
    if help then P.label(v,1,177,Book.help[j.step],16,P.foam,P.left,255*P.ease(j.idle-6),.35) end
    nvgRestore(v)
    skyline(v,g,w*.5)
end

---@param g ArkSession
local function vitality(v,g,w,h)
    local p,j=g.player,g.journey
    local hp=g.hp
    local c=hp<31 and P.coral or P.aqua
    local s=""
    if p.submerged then s=string.format("水深   %.1f m",max(0.,p.depth))
    elseif p.riding then s=string.format("%s   %02d km/h",g.herd[1].spec.title,floor(p.speed*3.6+.5))
    elseif g.veiled then s="已藏身银芒"
    elseif p.crouched then s="潜行"
    elseif p.slide>0 then s="滑铲"
    elseif g.focus.pulse>0 then s="花信回响" end
    if hp<100 or s~="" or j.step==12 then
        local x,y=49,h-57
        shade(v,105,y,247,104,166)
        P.crest(v,x+9,y,32,c)
        P.label(v,x+40,y-9,s~="" and s or "涅里斯",16,P.foam,P.left,253,.6,true)
        P.label(v,x+221,y-9,tostring(floor(hp+.5)),16,c,P.right,251,.4,true)
        for i=0,9 do
            local ox=x+40+18.4*i
            P.band(v,ox,y+10,16,4,P.ink,183)
            P.band(v,ox,y+10,16*max(0,min(1,hp*.1-i)),4,c,240)
        end
    end
    if not p.aiming then
        local pinned=j.detour
        local key,word=pinned and "Q" or "Esc",pinned and "返回主线" or "手记"
        local x,y=w-(pinned and 170 or 153),h-51
        shade(v,w-79,y,167,73,169)
        P.box(v,x,y-12,43,25,P.foam,194,1.4,4)
        P.label(v,x+21,y,key,15,P.foam,P.mid,247,.5,true)
        P.label(v,x+55,y,word,16,P.foam,P.left,249,1.1)
    end
end

local function message(v,x,y,text,sz,c,alpha)
    local width=P.width(v,text,sz,.5)+31
    nvgSave(v)
    nvgGlobalAlpha(v,max(0,min(1,alpha)))
    nvgBeginPath(v)
    nvgRect(v,x-width*.5-52,y-49,width+104,98)
    nvgFillPaint(v,nvgBoxGradient(v,x-width*.5,y-20,width,42,10,26,nvgRGBA(1,10,15,175),nvgRGBA(1,10,15,0)))
    nvgFill(v)
    P.label(v,x,y,text,sz,c,P.mid,255,.5)
    nvgRestore(v)
end

---@param g ArkSession
local function dialogue(v,g,w,h)
    local j=g.journey
    local x=w*.5
    if j.line>0 and j.subtitle~="" then
        local k=min(1.,j.timer*3.48,j.line*2.18)
        if g.arrival then k=k*P.ease((g.arrival.reveal-.43)/.28) end
        message(v,x,h-57+(1.-k)*8,j.subtitle,20,P.foam,k)
    end
    if j.visible>0 and j.toast~="" then
        local k=P.ease((j.elapsed-j.posted)*3.6)*min(1,j.visible*2.6)
        local y=110-13*(1-k)
        if j.plate then
            local f=g.flowers
            local open=P.ease((j.elapsed-j.posted)*1.6)
            nvgSave(v)
            nvgGlobalAlpha(v,k)
            nvgTranslate(v,x,y+4-14*(1-open))
            P.print(v,"Ink.png",-193,-52,386,104)
            P.posy(v,j.plate,-122,0,53+27*open)
            P.title(v,-57,-15,j.toast,26,P.carbon)
            P.text(v,-56,19,"花粉已入册",16,P.graphite,P.left,255,1.1)
            P.floret(v,68,19,13,P.oxide,f.saved)
            P.text(v,90,19,f.count.." / 5",16,P.carbon,P.left,255,1,true)
            nvgRestore(v)
        else message(v,x,y,j.toast,17,P.sand,k) end
    end
    if j.step==16 then
        local t=P.ease(j.timer/2.1)
        nvgSave(v)
        nvgGlobalAlpha(v,t)
        nvgTranslate(v,0,24*(1-t))
        shade(v,149,93,513,285,196)
        P.crest(v,81,92,56,P.amber,t)
        P.title(v,130,92,Book.title,46,P.foam,P.left,7)
        P.fade(v,57,144,344*t,1,P.amber,233,0)
        P.label(v,57,178,"方舟重启    /    "..g.network.count.." 盏信标已连接",18,P.amber,P.left,255,1.2)
        P.label(v,57,211,"机巧图鉴   "..g.focus.count.." / 3       野外花谱   "..g.flowers.count.." / 5",16,P.ice,P.left,250,.83)
        nvgRestore(v)
        if j.timer>5.6 and j.line<=0 then message(v,x,h-57,"E    再次启程          Esc    远征手记",17,P.foam,j.timer-5.6) end
    end
end

local function memo(v,s,w)
    local y=s.open and 29 or 48
    local x=s.open and w*.5 or w-205
    local a=string.format("%.1f FPS    %.2f ms    %d 次绘制",s.fps,1000./max(s.fps,.1),floor(graphics.numBatches))
    local b=string.format("三角形 %.2f M    静态阴影拷贝 %d",graphics.numPrimitives*.000001,
        floor(renderer:GetTemporalShadowStaticCacheStatistics().y))
    P.band(v,x-150,y-23,300,54,P.ocean,220,2)
    P.text(v,x,y-7,a,14,P.foam,P.mid,255,.8,true)
    P.text(v,x,y+14,b,13,P.aqua,P.mid,248,.7)
end

function Pane:Render(v)
    local s=self.props.owner
    local g=s.g --[[@as ArkSession]]
    local x,y,w,h=self:GetAbsoluteRect()
    if w<=0 or h<=0 then return end
    nvgSave(v)
    nvgTranslate(v,x,y)
    if not s.open and not s.menu and (not g.arrival or g.arrival.reveal>0) then
        if g.orbit.free then
            if s.flyTime>0 then message(v,w*.5,h-48,"自由相机    WASD  移动    空格 / 右键  升降    滚轮  焦距    F9  返回",15,P.ice,s.flyTime) end
        elseif g.dial.active then receiver(v,g.dial,w,h)
        else
            if g.hurt>0 then
                P.fade(v,0,0,w*.19,h,P.coral,147*g.hurt,0)
                P.fade(v,w*.81,0,w*.19,h,P.coral,0,147*g.hurt)
            end
            P.fade(v,0,h-135,w,135,P.ink,0,133,true)
            if not g.journey.up and g.hp>0 and g.player.active then
                objective(v,g,w)
                vitality(v,g,w,h)
                R.draw(v,g,w,h)
            end
            dialogue(v,g,w,h)
        end
    end
    if s.perf then memo(v,s,w) end
    if g.arrival then g.arrival:draw(v,w,h) end
    nvgRestore(v)
end
return Pane
