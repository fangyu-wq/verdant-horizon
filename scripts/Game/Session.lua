local V=Vector3
local Command=require "Game.Command"
local Pilot=require "Game.Pilot"
local Orbit=require "Game.Orbit"
local Sentry=require "Game.Sentry"
local Meadow=require "Game.Meadow"
---@class ArkSession
---@field scene Scene
---@field journey IslandVoyage
---@field flowers Wildflowers
---@field dial SignalDial
---@field network SignalNetwork
---@field player ArkPilot
---@field orbit SurveyCamera
---@field weather ArkWeather
---@field herd WildMachine[]
---@field puffers PufferShoals
---@field hero ExpeditionPose
---@field watchers WildSentry[]
---@field fx ArkSurge
---@field damage ArkFracture
---@field relay ArkRelay
---@field focus FocusProjector
---@field veiled boolean
---@field tagged boolean
---@field boarded boolean
---@field adjacent number
---@field sequence integer
---@field hp number
---@field bruise number
---@field hurt number
---@field visor ExpeditionConsole|nil
---@field sound CompositeAudio|nil
---@field test any
---@field arrival Arrival|nil
---@field report any
---@field age number
---@field traceTime number
---@field interactive boolean
---@field suspended boolean
---@field exiting boolean
local G={}
G.__index=G

---@param scene Scene
---@param hero ExpeditionPose
---@param weather ArkWeather
---@param animals WildMachine[]
function G.new(scene,hero,weather,animals,opt,report,network)
    weather:exposure(false)
    local orbit=Orbit.new(scene,weather.camera,hero.actor)
    local player=Pilot.new(scene,hero,orbit)
    ---@type ArkSession
    local self=setmetatable({network=network,scene=scene,player=player,orbit=orbit,hero=hero,weather=weather,
        watchers={},veiled=false,tagged=false,boarded=false,adjacent=0.,sequence=0,hp=100.,bruise=0.,hurt=0.,
        herd=animals,interactive=not opt.clean and not opt.route,report=report,age=0.,traceTime=0.,suspended=false,exiting=false},G)
    self.focus=require("Game.Focus").new(scene,animals,weather)
    for i,a in ipairs(animals) do self.watchers[i]=Sentry.new(scene,a,i) end
    self.puffers=require("Game.Puffers").new(scene,orbit.camera)
    self.fx=require("Game.Surge").new(scene,weather)
    self.damage=require("Game.Fracture").new(scene,animals,report)
    self.relay=require("Game.Relay").new(scene,animals,self.watchers,self.damage,report,
        function(k,q,d,f) self:effect(k,q,d,f) end)
    self.flowers=require("Game.Flora").new(scene)
    self.dial=require("Game.Resonance").new(scene)
    self.journey=require("Game.Voyage").new(scene,hero.actor.worldPosition)
    self.sound=require("Game.Sound.Soundscape").new(self)
    self.journey:stage(self,1)
    if opt.route=="tour" or opt.route=="express" or opt.route=="bridge" then
        self.test=require("_proc.JourneyTest").new(opt.route,report,opt.proof,opt.revisit)
    elseif opt.route then self.test=require("_proc.FieldTest").new(opt.route,report) end
    if opt.facing then orbit.yaw=tonumber(opt.facing) or 0 end
    if opt.tilt then orbit.pitch=tonumber(opt.tilt) or 0 end
    if self.interactive or opt.hud or opt.route=="tour" or opt.route=="inspect" or opt.revisit then
        self.visor=require("Game.Interface.Console").new(self,opt)
        self.arrival=require("Game.Interface.Arrival").new(self)
    end
    if self.interactive then Command.cursor(false) end
    return self
end

function G:effect(kind,point,dir,value)
    self.fx:play(kind,point,dir,value)
    if self.sound then self.sound:play(kind,point,value) end
    if self.test and (kind=="plate" or kind=="tank" or kind=="lock") then
        self.report("VH/IMPACT "..kind.." "..point:ToString())
    end
end

function G:actions(dt)
    if self.test then return self.test:read(self,dt) end
    if self.interactive then return Command.read() end
    return Command.neutral()
end

---@param c ArkCommand
function G:sentry(dt,c)
    local p=self.player
    if not p.active then return end
    local q=p:point()
    local w=self.weather
    self.veiled=p.crouched and Meadow.cover(q)
    self.bruise=math.max(0.,self.bruise-dt)
    self.hurt=math.max(0.,self.hurt-dt)
    self.adjacent=(q-self.herd[1].node.worldPosition).length
    if c.use and not p.locked and self.journey.step<7 then
        local rider=self.watchers[1]
        if p.riding and not p.jumping then
            p:release()
        elseif self.journey.step>=3 and not p.submerged and self.adjacent<3.46 and
            (rider.owned or rider:answering(p)) then
            rider.owned=true
            self.boarded=true
            p:board(rider.animal)
        end
    end
    for i,watch in ipairs(self.watchers) do
        -- Even a rapid second press is a fresh scan. A single pulse tags each patrol once.
        if p.resonating>0 and w.energy>.0 and w.radius>=(watch.animal.node.worldPosition-w.origin).length
            and watch.sequence~=self.sequence then
            watch.sequence=self.sequence
            watch:tag()
            if i==1 and (self.journey.step>1 or self.veiled) then self.tagged=true end
        end
        watch:update(dt,p,self.veiled)
        if watch.event~="" then
            if watch.event=="strike" then self.journey:blow(self,watch) end
            self:effect(watch.event,watch.animal.node.worldPosition,V.UP,watch.id)
            if self.test then
                self.report(string.format("VH/SENTRY t=%.2f id=%d alert=%d event=%s advance=%.2f",self.age,
                    i,watch.animal.alert,watch.event,watch.meter))
            end
        end
    end
end

function G:update(dt)
    if self.arrival and not self.arrival.ready then
        self.arrival:step(self,dt)
        return
    end
    self.age=self.age+dt
    local c=self:actions(dt)
    if self.arrival then
        local a=self.arrival
        a.tick=a.tick+dt
        a.reveal=a.reveal+dt
        if a.reveal>=.71 or c.inspect or c.menu or c.free or c.x~=0 or c.z~=0 or c.scan or c.aim or c.jump then
            self.arrival=nil
        end
    end
    local orbit,p=self.orbit,self.player
    if self.visor then c=self.visor:update(dt,c) end
    if self.dial.active and not self.suspended and not orbit.free then
        self.dial:read(self,c,dt)
        self.journey.elapsed=self.journey.elapsed+dt
        return
    end
    orbit:look(dt,c)
    if self.suspended or orbit.free then
        self.focus:update(dt)
        self.fx:update(dt,p,self.watchers[3])
        return
    end
    if c.reset then self.journey:recover(self) end
    if self.hp<=0 then c=Command.neutral() end
    if c.scan and not p.locked then
        self.weather:ping(p:point()+V(0,1,0))
        self.sequence=self.sequence+1
        p.resonating=1.1
        self:effect("scan",p:point()+V.UP,V.ZERO,1)
    end
    self.flowers:attend(self,c,dt)
    p:update(dt,c)
    if not p.locked and not self.suspended and not orbit.free then self:sentry(dt,c) end
    local dive=p.active and p.submerged and not p.locked and self.hp>0
    self.puffers:update(self.age,dt,dive and p.root.position or nil,self)
    self.dial:turn(self.age)
    self.focus:update(dt)
    if self.hp>0 and not p.locked then self.focus:observe(self,dt) end
    self.relay:update(dt,p,c)
    local debris=self.damage
    local landing,weight=debris:update(dt,p.submerged and p:point() or nil)
    if landing and weight and self.sound then
        self.sound:emit("clang",landing.position,.12+.53*weight,1.21-.71*weight)
    end
    if debris.plunge>0 then
        local strength=math.min(1.,debris.plunge/19.)
        self.fx:burst("Spray",debris.splash,.37+.45*strength)
        if self.sound then self.sound:emit("paddle",debris.splash,.35+.38*strength,.71) end
        if self.test then self.report(string.format("VH/SPRAY down=%.2f at=%s",debris.plunge,debris.splash:ToString())) end
    end
    if self.journey.step==6 then
        local part=debris:clank(p)
        if part then
            local k=math.min(1.,.083*(part.linearVelocity.length+p.speed))
            if self.sound then self.sound:emit("clang",part.position,.063+.177*k,.482+part.mass*.102) end
            if self.test then
                self.report(string.format("VH/CONTACT part=%s player=%s piece=%s velocity=%s",
                    part.node.name,p.root.position:ToString(),part.position:ToString(),part.linearVelocity:ToString()))
            end
        end
    end
    if not self.suspended and not orbit.free then self.journey:update(self,c,dt) end
    if p.event~="" then self:effect(p.event,p:point()+V.UP*.49,V.ZERO,1) end
    self.fx:update(dt,p,self.watchers[3])
    self.hero:animate(dt,p.stance,p.speed,self.weather.storm)
end

function G:after(dt)
    if self.arrival and not self.arrival.ready then return end
    local p=self.player
    if self.sound then self.sound:update(dt) end
    if self.suspended or self.orbit.free or self.dial.active then return end
    p:position(dt)
    for _,a in ipairs(self.herd) do a:pose(dt) end
    p:settle()
    Meadow.brush(dt,self.hero,self.herd)
    if p.active and self.test and (self.age>=self.traceTime or p.event~="") then
        local trails=self.damage.trails
        self.report(string.format("T%.2f %s %s wakes=%d/%d",self.age,p.event,p:check(),trails.fromBody,trails.count))
        if self.fx.births>0 then self.report(self.fx:check()) end
        self.traceTime=self.age+.389
    end
end
return G
