-- An unbroken journey through one physical scene. Checkpoints remember the gate, the seed
-- and the reactor separately, so a mistimed dive never has to repeat the overland section.
local Book=require "Game.Journal"
local Meadow=require "Game.Meadow"
local deckY=require("Game.Links").deckY
local damage={13,21,27,12}
local V,Q=Vector3,Quaternion
local min,max,abs,sin=math.min,math.max,math.abs,math.sin
local function clamp(x) return max(0.,min(1.,x)) end
local function rise(a,b,x) local t=clamp((x-a)/(b-a)) return t*t*(3.-2.*t) end
local function turn(a,b,v) return a+((b-a+180)%360-180)*v end

---@class IslandVoyage
---@field seed Node
---@field point Vector3
---@field foot Vector3
---@field lift Vector3
---@field core Vector3
---@field initial Vector3
---@field exit Vector3
---@field look Vector3
---@field label string
---@field button string
---@field changed number
---@field idle number
---@field detour boolean
---@field subtitle string
---@field toast string
---@field plate integer|nil
---@field posted number
---@field title string
---@field act integer
---@field step integer
---@field elapsed number
---@field timer number
---@field survive number
---@field visible number
---@field line number
---@field warp number
---@field startYaw number
---@field startPitch number
---@field stroll number
---@field floor number
---@field bay number
---@field breakTime number
---@field counted boolean
---@field seen boolean
---@field tethered boolean
---@field key boolean
---@field coreReady boolean
---@field assisted boolean
---@field up boolean
---@field edge boolean
---@field cleared boolean
---@field lifted boolean
---@field interactive boolean
local J={}
J.__index=J

---@param scene Scene
function J.new(scene,start)
    local seed=scene:GetChild("Keystone",true)
    local core=scene:GetChild("Armature",true):LocalToWorld(V(0,1.58,14.1))
    local lift=scene:GetChild("Lift",true).worldPosition+V.UP*.117
    local self=setmetatable({seed=seed,core=core,lift=lift,initial=start,exit=V.ZERO,look=V.ZERO,
        point=V.ZERO,foot=V.ZERO,title="",button="",label="",changed=0.,detour=false,subtitle="",toast="",survive=0.,
        visible=0.,posted=0.,idle=0.,line=0.,step=1,act=1,elapsed=0.,timer=0.,warp=0.,startYaw=0.,startPitch=0.,
        stroll=0.,floor=0.,bay=0.,breakTime=0.,counted=false,seen=false,tethered=false,key=false,
        coreReady=false,assisted=false,up=false,edge=false,cleared=false,lifted=false,interactive=false},J)
    return self
end

function J:notify(line,seconds,plate)
    self.toast,self.plate,self.posted=line,plate,self.elapsed
    self.visible=seconds or 3.61
end

---@param g ArkSession
function J:stage(g,n,quiet)
    local old=self.step
    self.step=n
    self.act=n<6 and 1 or n<12 and 2 or n<15 and 3 or 4
    self.title,self.label,self.button=Book.quests[n][1],Book.quests[n][2],""
    self.changed,self.detour,self.idle=self.elapsed,false,0.
    self.timer=0.
    if not quiet then
        self.subtitle=Book.quests[n][3]
        self.line=6.24
        g:effect("chapter",g.player:point(),V.ZERO,self.act)
    end
    local p=g.player
    if n==4 then
        p.checkpoint=g.herd[1].node.worldPosition+V(0,.21,0)
    elseif n==5 then
        p.checkpoint=V(-26,12.26,-48)
    elseif n==6 then
        p.checkpoint=V(-26,12.22,-18)
        g.weather:choose("storm",false)
        self:notify("闸门解体  ·  暴雨将至")
    elseif n==7 then
        p.checkpoint=V(-26,-3.9,-1.74)
        g.weather:choose("dive",false)
    elseif n==8 then
        p.checkpoint=V(-26,-8.96,34)
    elseif n==9 then
        p.checkpoint=V(-28,-9.41,48)
    elseif n==10 then
        p.checkpoint=V(-26,-8.847,61.6)
        self:notify("已取得覆盖密钥")
    elseif n==12 then
        p.checkpoint=V(-26,2.21,177.3)
        g.hp=100.
        g.weather.targetStorm=.97
    elseif n==13 then
        p.checkpoint=V(-21,2.24,200)
        self:notify("抱种花母已休眠")
    elseif n==14 then
        p.checkpoint=V(-26,2.22,215.)
    elseif n==15 then
        g.weather:choose("night",false)
        self.startYaw,self.startPitch=p.orbit.yaw,p.orbit.pitch
        self.foot=p:point()
        p:lift()
        g.focus:clear()
        self.up=true
        g:effect("splice",self.lift,V.UP,1)
    elseif n==16 then
        g.report(g.network:check())
        g.report(string.format("VH/END elapsed=%.2f ridden=%s gate=%s key=%s keeper=%d override=%s beacons=%d",
            self.elapsed,tostring(g.boarded),tostring(g.damage.opened),tostring(self.key),
            g.herd[3].damage,tostring(self.coreReady),g.network.count))
    end
    g.report(string.format("VH/STAGE %02d->%02d t=%.2f %s",old,n,self.elapsed,self.title))
end

---@param g ArkSession
function J:again(g)
    g.player:reset(self.initial)
    g.orbit.free=false
    g.veiled=false
    g.relay.hits,g.relay.shots=0,0
    g.hp,g.bruise,g.hurt,g.boarded,g.tagged=100.,0.,0.,false,false
    g.dial:clear()
    g.puffers:reset()
    g.flowers:clear()
    g.focus:resetJournal()
    g.damage:restore(g.herd)
    for _,w in ipairs(g.watchers) do w:reset() end
    g.focus:clear()
    g.relay:clear()
    g.network:reset()
    g.weather:choose("dusk",true)
    g.fx:clear()
    self.seed.enabled=true
    self.up,self.key,self.coreReady,self.cleared,self.edge=false,false,false,false,false
    self.breakTime,self.stroll,self.floor,self.survive=0.,0.,0.,0.
    self.elapsed,self.visible,self.bay,self.warp=0.,0.,0.,0.
    self.interactive=false
    g.player.checkpoint=self.initial
    self:stage(g,1)
end

-- Reset breakable geometry without discarding the journal or undoing a crossing.
-- Return to the last safe pad only when the gate would close on the traveller.
---@param g ArkSession
function J:restored(g)
    if self.step==6 then
        local at=g.damage.door:WorldToLocal(g.player:point())
        if at.z<1.48 then
            self:stage(g,5,true)
            if at.z> -2.4 or g.player.submerged then self:recover(g) end
        end
    elseif self.step==13 or self.step==14 then
        self.coreReady,self.warp=false,0.
        self:stage(g,12,true)
    end
end

---@param g ArkSession
function J:recover(g)
    local p=g.player
    if self.up then
        -- The lift is the last anchor. Recentring here must not erase the journal.
        g.orbit.yaw,g.orbit.pitch=157.7,6.
        return
    end
    g.hp=100.
    self.breakTime=0.
    self.edge=false
    g.hurt,g.bruise,self.warp,self.survive,self.bay=0.,1.35,0.,0.,0.
    g.relay:clear()
    g.focus:clear()
    g.puffers:reset()
    p:reset()
    for i,w in ipairs(g.watchers) do
        if i~=1 or not w.owned then
            if not w.animal.defeated then w:reset() w.freeze=1.76 end
        end
    end
    if self.step==4 or self.step==5 then
        local a=assert(g.herd[1],"Mount missing at bridge checkpoint")
        if self.step==4 then
            a.node:SetWorldTransform(p.checkpoint,Q.IDENTITY)
            p:board(a)
        else
            a.node:SetWorldTransform(V(-28.3,deckY,-51),Q.IDENTITY)
        end
    elseif self.step==14 then g.orbit.yaw=180. end
    self:notify("已回到最近的同步点",2.66)
    g.report("VH/RECOVER checkpoint="..self.step.." xyz="..p.checkpoint:ToString())
end

---@param g ArkSession
---@param watch WildSentry
function J:blow(g,watch)
    local p=g.player
    if self.up or watch.animal.defeated then return end
    local who=watch.id
    local target=watch.aimAt
    local center=watch.animal.node.worldPosition
    local q=p:point()
    local radius=who==3 and 4.56 or who==2 and 5.94 or 3.17
    local attack=who==3 and target or center
    local d=q-attack
    local avoid=p.slide>.083 or (p.jumping and p.inertia.y>0)
    if who==3 then
        g:effect("impact",V(attack.x,2.224,attack.z),V.UP,radius)
        g.damage:scorch(V(attack.x,2.082,attack.z),V.UP,2.7)
    end
    if d.length>=radius or g.bruise>0 or avoid or (who==1 and g.veiled) then return end
    if who==2 and not p.submerged then return end
    local harm=assert(damage[who],"Unregistered sentry")
    g.hp=max(0.,g.hp-harm)
    g.hurt,g.bruise,self.survive=.65,1.291,0.
    local dir=q-center
    if dir.length>.1 then p.knock=dir:Normalized()*(who==3 and 15.32 or 9.64) end
    if not p.riding then p.stagger=.52 end
    g.orbit.jiggle=.817
    g:effect("damage",q+V.UP,V.UP,harm)
    if who==2 then self:notify("被探照灯发现  ·  从下方绕过",2.431)
    elseif who==3 then self:notify("离开红圈或滑铲闪避",2.31) end
    g.report("VH/HARM from="..who.." health="..g.hp.." t="..self.elapsed)
end

---@param g ArkSession
function J:ascend(g)
    local gameTime=self.timer
    local t=self.step==16 and (gameTime+17.26) or gameTime
    local net,p=g.network,g.player
    local y=119*rise(1.39,11.47,t)
    if net.height~=y then net:elevate(y) end
    net:illuminate(t-8.56)
    local loc=net.position+V.UP*.139
    local level=rise(.05,1.57,t)
    local q=self.foot:Lerp(loc,level)
    p.root.position=q
    p.stance=level<.997 and "Splice" or "Ground"
    p.yaw=turn(self.startYaw,164.,level)
    p.mode="lift"
    local cam=p.orbit
    if not cam.free and t<16.5 then
        cam.yaw=turn(self.startYaw,145.2,rise(0,5.47,t))+12.5*rise(7.65,15.8,t)
        cam.pitch=self.startPitch*(1.-level)+(-19.+25.*rise(4.12,10.53,t))*level
    end
    if t>=17.26 and self.step==15 then self:stage(g,16) end
    self.point=q
end

local function focusAction(g,gate)
    local p=g.player
    if not gate then
        if g.watchers[3].winding>0 then return "Shift","离开红圈，躲避冲击" end
        if g.watchers[3].mark<=0 and not p.aiming then return "F","用花信照亮甲片" end
    end
    local target=gate and "金色能量锁" or "金甲或青色罐体"
    if not p.aiming then return "右键","按住，瞄准"..target end
    local code=g.relay.aimed and g.relay.aimed.code
    if not (gate and code=="lock" or not gate and (code=="plate" or code=="tank")) then
        return "鼠标","将准星对准"..target
    end
    if p.charge<.95 then return "右键","保持按住，等待蓄满" end
    return "左键","发射光箭"
end

---@param g ArkSession
function J:guide(g,position)
    local n=self.step
    local q=position
    local animal=g.herd[1]
    local a=g.herd[3]
    local key,text="",Book.quests[n][2]
    local p=g.player
    local target=V.ZERO
    local touch=false
    if n==1 then
        target=V(-31.2,22.63,-239)
        if Meadow.cover(q) then
            if p.speed>=5.4 or p.slide>0 then text="停下脚步，留在银芒丛中"
            elseif p.jumping then text="落在银芒丛中"
            else key,text="C","蹲下，藏进银芒丛" end
        else key,text="W A S D",p.crouched and "保持蹲姿，靠近白色草穗" or "走进前方的白穗草丛" end
    elseif n==2 or n==3 then
        target=animal.bone.Saddle.worldPosition+V.UP*.59
        local answering=g.watchers[1]:answering(p)
        touch=n==3 and g.adjacent<3.46 and answering
        if touch then key,text="E","骑上渡穗"
        elseif n==3 and answering then key,text="W","靠近渡穗的鞍座"
        elseif g.adjacent>30 then key,text="W","向蓝绿色的双帆靠近"
        elseif p.resonating>0 then text="等待渡穗回应花信"
        else key,text="F",n==2 and "用花信呼唤渡穗" or "再次呼唤渡穗" end
    elseif n==4 then
        target=q.z< -132 and V(-26,13.76,-122) or V(-26,13.97,-48)
        if not p.riding then
            target=animal.node.worldPosition+V.UP*2.57
            touch=g.adjacent<3.46
            key,text=touch and "E" or "W",touch and "重新上鞍" or "回到渡穗身边"
        elseif p.speed<1 then key,text="W","骑着渡穗向断桥出发"
        elseif p.speed>12 then text=q.z< -132 and "沿草甸驰向断桥" or "穿过断桥，靠近闸门"
        else key,text="Shift","按住，加速前进" end
    elseif n==5 then
        target=g.damage.lock:LocalToWorld(V(0,2.65,-1.24))
        if p.riding then key,text="E","下鞍，检查闸门"
        elseif q.z> -30.4 and not p.aiming then key,text="S","后退几步，看向闸门中央"
        else key,text=focusAction(g,true) end
    elseif n==6 then
        target=V(-25.9,10.91,-5.7)
        if p.riding then key,text="E","下鞍，准备跃海"
        elseif q.z< -14 then key,text="W","穿过闸门，跑向断桥尽头"
        elseif p.jumping then text="向着海面落下"
        else key,text="空格","向前跳入海中" end
    elseif n==7 then
        local d=g.dial
        target=d:nearest(q+V.UP*.94)
        touch=p.submerged and (q+V.UP*.94-target).length<3.74
        if touch then key,text="E","接入观测站"
        elseif p.depth<5.5 then key,text="Shift","按住，下潜到水下 8 米"
        elseif p.depth>11 then key,text="空格","向金色灯芯上浮"
        elseif g.watchers[2].animal.alert==2 then key,text="Shift","潜到探照光下方"
        else key,text="W",(d.received[1] or d.received[2]) and "游向另一座观测站" or "游向金色灯芯" end
    elseif n==8 then
        target=(q.z<37.8 and abs(q.x+26)>3.46) and V(-26,-8.63,38.64) or V(-26,-8.63,51)
        key,text="W","游进蓝色展厅"
    elseif n==9 then
        target=self.seed.worldPosition
        touch=(q+V.UP*.94-target).length<3.67
        if touch then key,text="E","取走覆盖密钥"
        elseif abs(q.y+.94-target.y)>3.5 and abs(q.z-target.z)<7 then
            key,text=q.y<target.y and "空格" or "Shift",q.y<target.y and "向密钥上浮" or "向密钥下潜"
        else key,text="W","靠近悬浮的金色棱晶" end
    elseif n==10 then
        local aisle=q.x< -25.9 and -32.87 or -18.47
        if q.z<64. and abs(q.x+26)<6.29 then target=V(aisle,-9.15,62.99)
        elseif q.z<72.23 then target=V(aisle,-9.04,74.33)
        elseif q.z<81.4 then target=V(aisle,-9.52,83.85)
        elseif q.z<95.4 then target=V(q.x< -25.9 and -33.91 or -15.42,-9.62,98.34)
        elseif abs(q.x+26)>1.65 then target=V(-26,-9.56,103)
        else target=V(-26,-9.76,107) end
        key,text="W",q.z<72.23 and "绕过巨屏，游入侧廊" or "朝海蚀洞的蓝灯游去"
    elseif n==11 then
        target=q.z<144 and V(-26,-8.77,144) or V(-26,2.84,173)
        if q.z<144 then key,text="W","从蓝色光圈中央游过"
        elseif p.submerged then key,text="W + 空格","向前游，同时上浮"
        else key,text="W","沿金色灯带上岸" end
    elseif n==12 then
        target=a.bone.Hull.worldPosition+V(0,3.48,0)
        key,text=focusAction(g,false)
    elseif n==13 then
        target=self.core touch=(q+V.UP-target).length<3.26
        key,text=touch and "E" or "W",touch and "覆盖核心指令" or "靠近主轴下的控制台"
    elseif n==14 then
        target=self.lift touch=(q-target).length<2.29 and not p.jumping
        key,text=touch and "E" or "W",touch and "启动升降台" or "走到圆台中央"
    end
    local f=g.flowers
    self.detour=f.track and f.index~=0 and not self.edge
    if self.edge then
        key,text="R","已偏离路线，返回同步点"
        target=p.checkpoint
        touch=false
    elseif self.detour then
        if f.ready then key,text="E","采集花粉"
        elseif f.index==3 and p.depth<6 then key,text="Shift","向桥桩下的青光下潜"
        elseif f.pollinated[f.index] then key,text="W","靠近盛开的花朵"
        elseif f.dist<19.72 and p.resonating>0 then text="等待花朵绽放"
        elseif f.dist<19.72 then key,text="F","用花信唤醒花朵"
        else key,text="W",f.index==4 and "绕过巨屏，向东游" or "跟随青色花标" end
    end
    if (key=="W" or key=="W A S D" or key=="W + 空格") and not p.aiming then
        local destination=self.detour and f.flower[f.index].worldPosition or target
        local delta=destination-q
        local bearing=math.deg(math.atan(delta.x,delta.z))
        local angle=(bearing-g.orbit.yaw+180)%360-180
        if abs(angle)>59 and delta.x^2+delta.z^2>16 then
            key,text="鼠标",angle>0 and "向右转，找到路标" or "向左转，找到路标"
        end
    end
    if key~=self.button or text~=self.label then self.changed,self.idle=self.elapsed,0. end
    self.button,self.label=key,text
    self.point=target
    self.interactive=touch
end

---@param g ArkSession
---@param c ArkCommand
function J:update(g,c,dt)
    local p=g.player
    local aging=self.elapsed+dt
    self.elapsed=aging
    self.idle=p.speed<.5 and self.idle+dt or 0.
    self.timer=self.timer+dt
    self.line=max(0.,self.line-dt)
    self.visible=max(0.,self.visible-dt)
    self.survive=self.survive+dt
    if self.survive>8.6 and g.hp>0 then g.hp=min(100.,g.hp+dt*3.216) end
    if self.coreReady then self.warp=min(1.,self.warp+dt*.48) end
    g.network:turn(self.elapsed,self.warp)
    if not p.active then return end
    if self.up then
        self:ascend(g)
        if self.step==16 and c.use and self.timer>5.6 then self:again(g) end
        return
    end
    if g.hp<=0 then
        if self.bay==0 then self:notify("同步中断  ·  正在恢复",1.83) end
        self.bay=self.bay+dt
        if self.bay>1.83 then self:recover(g) end
        return
    end
    local q=p:point()
    local n=self.step
    self.edge=(p.submerged and n<6 and not g.damage.opened) or (not p.riding and n<=3 and q.z> -144)
    if self.edge or q.y< -30. or abs(q.x+26)>147 or q.z< -362 or q.z>264 then
        self.breakTime=self.breakTime+dt
        self.edge=true
        if self.breakTime>5.61 then self:recover(g) return end
    else self.breakTime=0. end
    local answer=g.dial.answer
    g.dial.answer=0
    if n<4 and g.boarded then self:stage(g,4)
    elseif n==1 and g.veiled then self:stage(g,2)
    elseif n==2 and g.tagged then self:stage(g,3)
    elseif n==4 and q.z> -62 then self:stage(g,5)
    elseif n==5 and g.damage.opened then self:stage(g,6)
    elseif n==6 then
        if p.submerged then self:stage(g,7)
        elseif g.weather.approachingBay and g.damage.door:WorldToLocal(q).z>1.48 then
            g.weather:revealBay()
        end
    elseif n==7 then
        local d=g.dial
        if d.received[1] and d.received[2] then
            self:stage(g,8)
            self:notify("观测站重新联网  ·  密钥已激活")
        elseif answer>0 then
            self:notify("记录已接入  ·  还剩一座观测站")
            self.subtitle=answer==1 and "第七层……母亲的信里也写过那个地方。" or "那盏灯又亮了。另一份记录还在海带林里。"
            self.line=5.84
        elseif c.use and p.submerged and (q+V.UP*.94-d:nearest(q+V.UP*.94)).length<3.74 then
            d:enter(g,d.selected)
        end
    elseif n==8 and q.z>43 then self:stage(g,9)
    elseif n==9 and c.use and (q+V.UP*.94-self.seed.worldPosition).length<3.67 then
        self.key=true
        self.seed.enabled=false
        g:effect("remember",self.seed.worldPosition,V.UP,1)
        self:stage(g,10)
    elseif n==10 and q.z>104 then self:stage(g,11)
    elseif n==11 and not p.submerged and q.z>169 then self:stage(g,12)
    elseif n==12 and g.herd[3].defeated then self:stage(g,13)
    elseif n==13 and g.dial.received[3] and self.key then
        self.coreReady=true
        p.hold=1.532
        g:effect("splice",self.core,V.UP,1)
        self:stage(g,14)
    elseif n==13 and c.use and self.key and (q+V.UP-self.core).length<3.26 then
        g.dial:enter(g,3)
    elseif n==14 and c.use and (q-self.lift).length<2.29 and not p.jumping then
        self:stage(g,15)
        self:ascend(g)
    end
    self:guide(g,q)
end
return J
