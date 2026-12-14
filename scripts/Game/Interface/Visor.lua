local UI=require "urhox-libs/UI"
local P=require "Game.Interface.Pen"
local R=require "Game.Interface.Reticle"
local receiver=require "Game.Interface.Receiver"
local Book=require "Game.Journal"
local min,max,floor,abs,pi,sin=math.min,math.max,math.floor,math.abs,math.pi,math.sin
local Pane=UI.Widget:Extend("ExpeditionVisor")
local compass={"N","NE","E","SE","S","SW","W","NW"}
local function skyline(v,g,x)
    local yaw=g.orbit.yaw
    local tick=floor(yaw/5)
    local y=36
    for i=tick-10,tick+10 do
        local dx=(i*5-yaw)
        local fade=max(0.,1.-(dx/52)^2)
        local ox=x+dx*3.12
        if i%9==0 then
            P.label(v,ox,y,compass[(i//9)%8+1],13,P.foam,P.mid,255*fade,1.2,true)
        else
            local len=i%3==0 and 5 or 2
            P.line(v,ox,y-len,ox,y+len,P.ink,146*fade,2.6)
            P.line(v,ox,y-len,ox,y+len,P.foam,239*fade,1.25)
        end
    end
    P.kite(v,x,y+14,3.2,4.8,P.ink,167,3)
    P.kite(v,x,y+14,2.9,4.5,P.amber)
end

---@param g ArkSession
local function objective(v,g,w)
    local j=g.journey
    nvgSave(v)
    nvgScale(v,2.13,1.)
    nvgBeginPath(v)
    nvgRect(v,0,0,289,247)
    nvgFillPaint(v,nvgRadialGradient(v,55,62,39,231,nvgRGBA(3,12,19,182),nvgRGBA(3,12,19,0)))
    nvgFill(v)
    nvgRestore(v)
    P.fade(v,0,0,w,160,P.ocean,119,0,true)
    local x=43
    P.capsule(v,x+12,64,31,P.amber)
    P.label(v,x+43,39,Book.roman[j.act].."    /    "..Book.acts[j.act],14,P.amber,P.left,251,2.42,true)
    P.label(v,x+42,72,j.title,26,P.foam,P.left,255,1.7,true)
    P.fade(v,x+42,93,293,1,P.amber,194,0)
    P.label(v,x+43,116,j.label,16,P.foam,P.left,255,.26)
    local f=g.flowers
    if f.index~=0 then
        local word=f.track and "Q   返回主线" or "Q   追踪花谱"
        if f.track then
            if f.ready then word=word.."    ·    "..f.name.."已盛开，按 E 采粉"
            elseif f.pollinated[f.index] then word=word.."    ·    靠近"..f.name.."采粉"
            elseif f.dist<19.72 then word=word.."    ·    按 F 唤醒"..f.name
            elseif f.index==3 then word=word.."    ·    从两根桥桩中间向西潜游"
            elseif f.index==4 then word=word.."    ·    绕过巨屏，向东游出展厅"
            else word=word.."    ·    对花冠按 F，再靠近采粉" end
        end
        P.label(v,x+43,148,word.."     "..f.count.." / 5",14,P.aqua,P.left,246,.29,true)
    end
    skyline(v,g,w*.5)
    if j.step==12 then
        local a=g.herd[3]
        local cx=w*.5
        P.label(v,cx,85,a.spec.title,16,P.foam,P.mid,250,3.2,true)
        for i=1,3 do
            local c=a.spent[i] and P.muted or a.unclad[i] and P.aqua or P.amber
            local ox=cx-108+74*(i-1)
            P.band(v,ox,105,68,5,P.ocean,189)
            P.band(v,ox,106,68,3,c,a.spent[i] and 110 or 250)
            P.kite(v,ox+34,107.5,4.,5.,P.ocean)
            P.kite(v,ox+34,107.5,3.,4.,c,a.spent[i] and 110 or 250)
        end
    end
end

---@param g ArkSession
local function vitality(v,g,w,h)
    local p=g.player
    local x,y=56,h-65
    local hp=g.hp
    local c=hp<31 and P.coral or P.aqua
    P.fade(v,0,h-156,w,156,P.ocean,0,147,true)
    P.arc(v,x,y,19,-1.57,4.71,P.cove,219,3.2)
    P.arc(v,x,y,19,-1.57,-1.57+6.28*hp*.01,c,248,2.36)
    P.capsule(v,x,y,19,c)
    P.label(v,x+35,y-9,"涅里斯",14,P.foam,P.left,253,1.,true)
    P.label(v,x+192,y-9,tostring(floor(hp+.5)),16,c,P.right,251,.4,true)
    for i=0,9 do
        local ox=x+35+16*i
        P.band(v,ox,y+7,14,4,P.ink,183)
        P.band(v,ox,y+7,14*max(0,min(1,hp*.1-i)),4,c,240)
    end
    local s=""
    if p.submerged then s=string.format("水深   %.1f m",max(0.,p.depth))
    elseif p.riding then s=string.format("%s   %02d km/h",g.herd[1].spec.title,floor(p.speed*3.6+.5))
    elseif g.veiled then s="藏身银芒"
    elseif p.crouched then s="潜行"
    elseif p.slide>0 then s="滑铲"
    elseif g.focus.pulse>0 then s="花信回响" end
    if s~="" then P.label(v,x+35,y+32,s,14,c,P.left,250,1.,true) end
    local j=g.journey
    P.label(v,w-39,y-5,j.hint,16,P.foam,P.right,247,.65,true)
    P.label(v,w-39,y+25,"Esc   手记      Tab   检视台      F9   自由相机      R   同步点",14,P.ice,P.right,229,.35)
end

local function message(v,x,y,text,sz,c,alpha)
    local width=P.width(v,text,sz,.38)+29
    local left=x-width*.5
    local top=y-sz*.99
    local h=sz*2.15
    nvgSave(v)
    nvgGlobalAlpha(v,max(.005,min(1,alpha)))
    nvgBeginPath(v)
    nvgRect(v,left-48,top-22,width+96,h+44)
    nvgFillPaint(v,nvgBoxGradient(v,left,top,width,h,8,24,nvgRGBA(1,10,15,173),nvgRGBA(1,10,15,0)))
    nvgFill(v)
    P.label(v,x,y,text,sz,c,P.mid,255,.38)
    nvgRestore(v)
end

---@param g ArkSession
local function dialogue(v,g,w,h)
    local j=g.journey
    local x=w*.5
    if j.line>0 and j.subtitle~="" then
        local k=min(1.,j.timer*3.48,j.line*2.18)
        message(v,x,h-78+(1.-k)*7.,j.subtitle,18,P.foam,k)
    end
    if j.visible>0 and j.toast~="" then
        message(v,x,h*.739,j.toast,16,P.amber,j.visible*2.4)
    end
    if j.step==16 then
        local t=max(0,min(1,j.timer/1.7))
        nvgSave(v)
        nvgGlobalAlpha(v,t)
        P.fade(v,0,0,w,183,P.ink,153,0,true)
        local left=64
        local k=min(1,t*1.42)
        nvgBeginPath(v)
        nvgRect(v,0,0,511,267)
        nvgFillPaint(v,nvgRadialGradient(v,left+56,64,19,201,nvgRGBA(1,13,17,161*k),nvgRGBA(1,13,17,0)))
        nvgFill(v)
        P.capsule(v,left+17,83,43,P.amber)
        P.label(v,left+64,63,Book.title,34,P.foam,P.left,255,6.9,true)
        P.label(v,left+65,106,"方舟重启   /   "..g.network.count.." 盏信标已连接",15,P.amber,P.left,255,1.2)
        P.label(v,left+65,139,"野外图鉴   "..g.focus.count.." / 3       野外花谱   "..g.flowers.count.." / 5",14,P.aqua,P.left,250,.83,true)
        if j.timer>5.6 then message(v,x,h-74,"E    再次启程        Esc    手记        F9    自由相机        Tab    检视台",16,P.foam,j.timer-5.6) end
        nvgRestore(v)
    end
end

local function memo(v,s,w,h)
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
    -- The title and quest captions never share a frame.
    if g.arrival and g.arrival.reveal<.49 then
        g.arrival:draw(v,w,h)
        nvgRestore(v)
        return
    end
    if g.arrival then
        nvgSave(v)
        nvgGlobalAlpha(v,max(0.,min(1.,(g.arrival.reveal-.49)/.22)))
    end
    if not s.open and not s.menu then
        if g.orbit.free then
            if s.flyTime>0 then message(v,w*.5,h-48,"自由相机    WASD  移动    空格 / 右键  升降    滚轮  焦距    F9  返回",15,P.ice,s.flyTime) end
        elseif g.dial.active then receiver(v,g.dial,w,h)
        else
            if g.hurt>0 then
                P.fade(v,0,0,w*.19,h,P.coral,147*g.hurt,0)
                P.fade(v,w*.81,0,w*.19,h,P.coral,0,147*g.hurt)
            end
            if not g.journey.up then
                objective(v,g,w)
                vitality(v,g,w,h)
                R.draw(v,g,w,h)
            end
            dialogue(v,g,w,h)
        end
    end
    if s.perf then memo(v,s,w,h) end
    if g.arrival then
        nvgRestore(v)
        g.arrival:draw(v,w,h)
    end
    nvgRestore(v)
end
return Pane
