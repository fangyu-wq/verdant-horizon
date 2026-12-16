local UI=require "urhox-libs/UI"
local P=require "Game.Interface.Pen"
local R=require "Game.Interface.Reticle"
local watermark=require "Game.Interface.Receiver"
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
        local p=g.pressure
        shade(v,x,44,186,74,185)
        P.line(v,x-78,51,x+78,51,P.ocean,237,7)
        P.line(v,x-78,51,x+78,51,P.amber,203,1.5)
        for order,i in ipairs({1,p.lead,5-p.lead}) do
            local ox=x+78*(order-2)
            local opened=p.valves[i].opened
            local active=not opened and i==p:nextValve()
            local c=opened and P.mint or active and P.sun or P.note
            if opened and order<3 then P.line(v,ox,51,ox+78,51,c,244,3) end
            P.dot(v,ox,51,25,P.ocean,249)
            P.arc(v,ox,51,23,0,6.284,c,217,1.3)
            if active then
                P.dot(v,ox,51,19,c,255)
                P.kite(v,ox,20,4,6,c)
            elseif opened then P.arc(v,ox,51,19,0,6.284,c,249,3) end
            P.text(v,ox,51,({"主","西","东"})[i],17,active and P.ink or c,P.mid,255,0,true)
        end
        return
    end
    if g.journey.idle<6 and not g.journey.detour then return end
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
    local d=g.dial
    local stamp=j.step<=6 and 1 or j.step==7 and d.selected+1 or j.step<=11 and 3 or 4
    local tag=Book.acts[j.act]
    if j.detour then tag="野外花谱    "..f.count.." / 5"
    elseif j.step==1 then tag=tag.."    "..floor(g.pressure.wind*100).."%"
    elseif j.step==12 then tag=tag.."    "..g.pressure.count.." / 3" end
    shade(v,107,103,393,help and 182 or 111,150)
    nvgSave(v)
    nvgTranslate(v,-21*(1-k),0)
    P.print(v,"Breakers.png",0,1,490,143)
    if j.detour then
        P.dot(v,75,72,43,P.lagoon)
        P.dot(v,75,72,39,P.paper)
        P.posy(v,f.index,75,72,69)
        P.arc(v,75,72,42,0,6.284,c,246,1.8)
    else
        P.stamp(v,stamp,76,71,75+8*(1-k),-.116-.17*(1-k))
        P.seal(v,108,107,14)
    end
    P.band(v,137,28,34,23,j.detour and P.lagoon or P.wax,250,2)
    if j.detour then P.floret(v,154,39,10,P.foam)
    else P.text(v,154,39,Book.roman[j.act],15,P.foam,P.mid,255,1.2,true) end
    P.text(v,182,39,tag,16,c,P.left,255,1.65,true)
    if j.step==7 and not j.detour then
        for i=1,2 do
            P.envelope(v,254+i*29,39,20,d.received[i] and P.mint or P.sand,d.received[i])
        end
        if d.selected==2 then
            P.band(v,297,60,70,30,P.ocean,209,15)
            for i,rib in ipairs(d.ribs) do
                local dx=296+i*18
                if rib.enabled then
                    P.kite(v,dx,76,5,8,P.mint)
                    P.gleam(v,dx,76,3.2,P.mint,1.53)
                else P.kite(v,dx,76,5,8,P.sand,245,1.3) end
            end
        end
    end
    local title=j.detour and f.name or j.title
    P.title(v,135,80,title,35,P.ink,P.left,3.1,210)
    P.title(v,135,78,title,35,P.foam,P.left,3.1)
    local y=148+6*(1-P.ease(age/.27))
    local x=42
    local accent=j.interactive and P.mint or c
    local width=P.width(v,j.label,19,.55,true)+(j.button~="" and P.width(v,j.button,16,.7,true)+41 or 29)
    shade(v,0,y,width+77,39,182)
    shade(v,x+width*.52,y,width*.82,37,193)
    if j.button~="" then
        local key=P.key(v,x,y,j.button,accent)
        if age<.48 and not g.player.aiming then
            local r=P.ease(age/.48)
            P.box(v,x-7*r,y-14-7*r,key+14*r,28+14*r,accent,190*(1-r),1.5,7+4*r)
        end
        x=x+key+14
    else
        P.kite(v,x+7,y,6,9,P.mint)
        P.kite(v,x+7,y,10,14,P.mint,158,1.2)
        x=x+28
    end
    P.label(v,x,y,j.label,19,P.foam,P.left,255,.55,true)
    if help then P.label(v,43,193,Book.help[j.step],16,P.foam,P.left,255*P.ease(j.idle-6),.35) end
    nvgRestore(v)
    skyline(v,g,w*.5)
end

---@param g ArkSession
local function vitality(v,g,w,h)
    local p,j=g.player,g.journey
    local hp=g.hp
    local c=hp<31 and P.coral or p.riding and P.sun or P.mint
    local s=""
    if p.submerged then s=string.format("%.1f",max(0.,p.depth))
    elseif p.riding then s=tostring(floor(p.speed*3.6+.5))
    elseif p.crouched then s="蹲行"
    elseif p.slide>0 then s="滑铲"
    elseif g.focus.pulse>0 then s="潮音回响" end
    if hp<100 or s~="" then
        local x,y=67,h-66
        shade(v,94,y,209,83,208)
        if p.submerged or p.riding then
            local level=min(1,p.riding and p.speed/22 or max(0,p.depth)/20)
            P.dot(v,x,y,28,P.ocean,215)
            P.arc(v,x,y,28,2.32,7.1,P.foam,112,3)
            P.arc(v,x,y,28,2.32,2.32+level*4.78,c,255,4)
            for i=0,8 do
                local a=2.32+.5975*i
                P.line(v,x+32*math.cos(a),y+32*math.sin(a),x+36*math.cos(a),y+36*math.sin(a),P.sand,222,1.4)
            end
            if p.submerged then
                for i=-1,1 do
                    local dy=y+6*i
                    nvgBeginPath(v)
                    nvgMoveTo(v,x-13,dy)
                    nvgBezierTo(v,x-2,dy-8,x+2,dy+8,x+13,dy)
                    nvgStrokeColorRGBA(v,c[1],c[2],c[3],249)
                    nvgStrokeWidth(v,2.5)
                    nvgStroke(v)
                end
            else P.crest(v,x,y,32,c) end
            P.label(v,x+48,y-14,p.riding and g.herd[1].spec.title or "水深",14,c,P.left,255,2,true)
            P.label(v,x+47,y+9,s,25,P.foam,P.left,255,.4,true)
            P.label(v,x+53+P.width(v,s,25,.4,true),y+12,p.riding and "km/h" or "m",16,P.ice,P.left,255,.3,true)
        else
            P.crest(v,x,y,32,c)
            P.label(v,x+35,y,s~="" and s or "涅里斯",16,P.foam,P.left,253,.6,true)
        end
        if hp<100 then P.label(v,x+220,y+9,tostring(floor(hp+.5)),16,c,P.right,251,.4,true) end
        for i=0,hp<100 and 9 or -1 do
            local ox=x+47+17.4*i
            P.band(v,ox,y+30,15,4,P.ink,183)
            P.band(v,ox,y+30,15*max(0,min(1,hp*.1-i)),4,c,240)
        end
    end
    if not p.aiming and (j.detour or j.idle>6 or j.step==1) then
        local pinned=j.detour
        local key,word=pinned and "Q" or "Esc",pinned and "返回主线" or "手记"
        local x,y=w-(pinned and 170 or 153),h-51
        shade(v,w-79,y,167,73,169)
        local keyWidth=P.key(v,x,y,key,pinned and P.aqua or P.paper)
        P.label(v,x+keyWidth+11,y,word,16,P.foam,P.left,249,1.1,true)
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
    for sign=-1,1,2 do
        local endX=x+sign*(width*.5+7)
        P.kite(v,endX,y,3,5,P.amber,229)
        P.line(v,endX+sign*5,y,endX+sign*23,y,P.amber,172,1)
    end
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
        elseif j.mail then
            nvgSave(v)
            nvgGlobalAlpha(v,k)
            nvgTranslate(v,x,y+5)
            P.print(v,"Ink.png",-184,-40,368,80)
            P.stamp(v,j.mail+1,-130,0,61,-.12-.32*(1-k))
            P.text(v,-81,0,j.toast,18,P.carbon,P.left,255,.5,true)
            P.seal(v,144,1,19*P.ease((j.elapsed-j.posted-.17)*5)+.1)
            nvgRestore(v)
        else message(v,x,y,j.toast,17,P.sand,k) end
    end
    if j.step==16 then
        local t=P.ease(j.timer/2.1)
        nvgSave(v)
        nvgGlobalAlpha(v,t)
        nvgTranslate(v,0,24*(1-t))
        shade(v,149,130,503,249,178)
        P.print(v,"Breakers.png",0,17,581,199)
        P.stamp(v,4,102,117,107,-.14-.28*(1-t))
        P.seal(v,151,171,20)
        P.text(v,187,65,Book.wordmark,14,P.amber,P.left,255,5,true)
        P.title(v,184,112,Book.title,46,P.foam,P.left,5)
        P.label(v,50,227,"航道重开    /    "..g.network.count.." 座灯塔已点亮",19,P.amber,P.left,255,1.1,true)
        if g.dial.passage~="" then
            watermark(v,g.dial.passage,72,268,46,P.aqua)
            P.label(v,108,268,g.dial.passage,17,P.ice,P.left,250,1.4)
        end
        nvgRestore(v)
        if j.line<=0 then
            local y=h-57
            if not j.reply then
                P.key(v,x-142,y,"E",P.mint)
                P.label(v,x-94,y,"回三闪",18,P.foam,P.left,255,1,true)
            end
            local left=j.reply and x-71 or x+7
            local width=P.key(v,left,y,"Esc",P.paper)
            P.label(v,left+width+13,y,"远征手记",17,P.foam,P.left,255,1,true)
        end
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
        else
            if g.hurt>0 then
                P.fade(v,0,0,w*.19,h,P.coral,147*g.hurt,0)
                P.fade(v,w*.81,0,w*.19,h,P.coral,0,147*g.hurt)
            end
            P.fade(v,0,h-135,w,135,P.ink,0,133,true)
            local j=g.journey
            if not j.up and g.hp>0 and g.player.active then
                local sketch=j.visible>0 and (j.plate==3 or j.plate==4) and not j.edge
                if not sketch then objective(v,g,w) end
                vitality(v,g,w,h)
                if not sketch then R.draw(v,g,w,h) end
            end
            dialogue(v,g,w,h)
        end
    end
    if s.perf then memo(v,s,w) end
    if g.arrival then g.arrival:draw(v,w,h) end
    nvgRestore(v)
end
return Pane
