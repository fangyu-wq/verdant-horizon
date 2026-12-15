-- Repeatable input passes. The game receives the same actions and collision as a live session.
local Command=require "Game.Command"
---@class FieldTest
---@field name string
---@field last number
---@field time number
---@field recalled boolean
---@field reefOrigin Vector3|nil
---@field guard HoneyPuffer|nil
---@field station integer|nil
---@field report any
local F={}
F.__index=F

function F.new(name,report)
    return setmetatable({name=name,last=-1.,time=-.32,recalled=false,report=report},F)
end

function F:cross(mark)
    return self.time>=mark and self.last<mark
end

local function turn(g,c,target,dt)
    local d=target-g.player:point() --[[@as Vector3]]
    local angle=math.deg(math.atan(d.x,d.z))
    local delta=(angle-g.orbit.yaw+180)%360-180
    c.dx=math.min(1.,dt*7.61)*delta/.134
    if math.abs(delta)<53 then c.z=1. end
end

---@param g ArkSession
function F:read(g,dt)
    local c=Command.neutral()
    local p=g.player
    if not p.active then return c end
    local name=self.name
    self.last=self.time
    self.time=self.time+dt
    local t=self.time
    if t<0 then return c end
    local q=p:point() --[[@as Vector3]]
    if name=="reef" or name=="archive" or name=="kiln" then
        -- These three isolated timing stations enter the local objective to avoid the
        -- prologue's path recovery. End-to-end performance always uses JourneyTest.
        if self:cross(0.) then
            g.journey:stage(g,name=="reef" and 7 or name=="archive" and 8 or 12,true)
        end
    elseif name=="walk" then
        if t<10 then c.z=1. end
        c.crouch=self:cross(.84) or self:cross(2.04)
        c.burst=self:cross(3.14) or self:cross(9.1)
        c.boost=(t>=3.14 and t<6.51) or (t>=9.1 and t<9.2)
        if t>=3.14 and t<9.1 then assert(p.slide==0,"Holding Shift triggered a slide") end
        if self:cross(9.5) then assert(p.slide>0,"Tapping Shift did not start a slide") end
        c.jump=self:cross(5.34)
        c.aim=t>6.94 and t<8.
        c.scan=self:cross(8.08)
    elseif name=="chester" or name=="pacer" then
        local ferry=g.herd[1].node.worldPosition
        if g.journey.step==1 then
            turn(g,c,Vector3(-32,0,-233),dt)
        elseif g.journey.step==2 then
            turn(g,c,ferry,dt)
        elseif not p.riding and g.journey.step==3 then
            turn(g,c,ferry,dt)
            c.use=g.adjacent<3.1
        elseif q.z< -47 then
            local z=math.min(-44,q.z+17.5)
            local x=-26-(z< -150 and 5.1*math.sin((z+124)*.046) or 0)
            turn(g,c,Vector3(x,0,z),dt)
            c.boost=true
        else c.use=p.riding and name=="pacer" end
        if self:cross(math.floor(t)) then
            self.report(string.format("VH/MOOR ride=%s wind=%.2f near=%.2f xyz=%s",tostring(p.riding),
                g.pressure.wind,g.adjacent,ferry:ToString()))
        end
    elseif name=="gate" then
        if self:cross(0.) then
            -- The bridge checkpoint follows the first ride. Without ownership
            -- the coastal patrol takes the mount back to the meadow on reset.
            g.watchers[1].owned=true
            g.journey:stage(g,5)
            c.reset=true
        elseif g.journey.step==5 then
            if p.riding then
                turn(g,c,g.journey.point,dt)
                if g.journey.interactive then c.z=0. c.use=t>1.36 end
            elseif g.adjacent<3.1 then c.use=true
            else turn(g,c,g.herd[1].node.worldPosition,dt) end
        elseif g.journey.step==6 and g.journey.timer>2.24 then
            assert(g.damage.opened and p.riding and not g.pressure.wakes[1].enabled)
            self.report("VH/BRIDGE finished=true")
            g.exiting=true
        end
    elseif name=="clash" or name=="echoreset" then
        if self:cross(0.) then g.journey:stage(g,12) c.reset=true
        elseif g.pressure.pending>0 then
            if name=="echoreset" then self.recalled,c.reset=true,true
            elseif (g.pressure.valves[1].center-q).length<7 then c.z=-1. end
        elseif self.recalled and t>5.5 then
            assert(g.hp==100 and g.pressure.count==0 and g.watchers[3].winding==0 and q.z<179)
            assert(g.pressure.valves[1].lift<.01 and not g.pressure.wakes[1].enabled)
            self.report("VH/SURVIVAL returned floor="..tostring(g.player.walk.onGround))
            g.exiting=true
        elseif not self.recalled and g.pressure.count==0 and t<4 then
            if (g.pressure.valves[1].center-q).length>2.4 then
                turn(g,c,g.pressure.valves[1].center,dt)
            else c.use=true end
        elseif name=="echoreset" and t>6 then
            error("No tide was in progress at recall")
        elseif name=="clash" and t>6 then
            assert(g.pressure.count==1 and g.herd[3].damage==0 and g.pressure.valves[1].indicator.enabled)
            if self:cross(6.5) then
                self.report("VH/PRESSURE intact=true")
                g.exiting=true
            end
        end
    elseif name=="echo" then
        if self:cross(.175) then
            g.journey.key=true
            g.journey:stage(g,13)
        end
        if g.journey.step==13 then
            if g.journey.interactive then c.use=t>.38
            else turn(g,c,g.journey.core,dt) end
        elseif g.journey.step==14 and g.journey.timer>1.79 then
            turn(g,c,g.journey.lift,dt)
        end
        if g.journey.step==16 and g.journey.timer>3.4 then g.exiting=true end
    elseif name=="pasture" then
        -- Crossing the hill must not strand the grazer at the third patch.
        local w=g.watchers[1]
        local a=w.animal
        if w.event=="trim" or w.event=="graze" then
            local expected=(self.station or 0)%#w.route+1
            assert(w.cursor==expected and a.weight>.9,"Skipped grazing station")
            self.station=(self.station or 0)+1
            if self.station==#w.route+1 then
                p:reset(a.node.worldPosition+Vector3(0,.5,-3.5))
            end
        end
        if self.station==#w.route+1 and not self.recalled and a.listen>.7 then
            assert(a.weight==0 and a.alert==0,"Grazer failed to pause and listen")
            self.recalled=true
            p:reset()
        elseif self.station==#w.route+2 then
            assert(self.recalled,"Grazer ignored the visitor")
            g.journey:again(g)
            assert(not w.path and w.cursor==1 and a.activity=="" and a.weight==0,"Stale routine after restart")
            self.report("VH/PASTURE loop=true interrupted=true resumed=true reset=true")
            g.exiting=true
        end
        assert(t<50,"Grazer did not return to the ridge")
    elseif name=="shoal" then
        -- Stay between several fish in the return passage, outside the ray's patrol.
        if self:cross(0.) then
            g.journey:stage(g,7,true)
            p:reset(Vector3(-23.39,-9.45,111.61))
        elseif self:cross(.78) then
            local open=0
            for _,fish in ipairs(g.puffers.fish) do
                if fish.mesh.instanceCustomData.y>.5 then open=open+1 end
            end
            assert(open==1 and g.hp==100,"Expected one warning before the pressure front")
            self.guard=assert(g.puffers.active)
        elseif self:cross(1.56) then
            assert(g.hp==98 and g.bruise==0 and p.stagger==0,"Stacked or missing graze")
            c.scan=true
        elseif self:cross(6.24) then
            assert(g.hp==98,"Flower call did not protect the swimmer")
        elseif self:cross(8.53) then
            assert(g.hp==96,"Shoal did not resume after the call")
            self.report("VH/SHOAL calmed=true resumed=true hp="..g.hp)
        elseif t>8.53 then
            -- Back away and watch the same sentry finish a trip without chasing us.
            if q.z>106. then c.z=-1. end
            local fish=assert(self.guard)
            local offset=fish.node.position-fish.home
            if fish.stop==1 and offset.y<-.19 then self.station=1
            elseif self.station==1 and fish.stop==2 and offset.y>.4 then self.station=2
            elseif self.station==2 and offset.length<.06 and fish.stop==0 then
                -- Health regenerates during the trip. Any new hit resets the safety timer.
                assert(g.journey.survive>=t-8.53 and not g.puffers.active,"Swimmer was not clear of the reef")
                self.report("VH/FORAGE fed=true surveyed=true home="..fish.node.name.." hp="..g.hp)
                g.exiting=true
            end
            assert(t<40,"Sentry did not finish foraging and return to its berth")
        end
        for _,fish in ipairs(g.puffers.fish) do
            assert((fish.node.position-fish.home).length<1.53,"Puffer left its reef")
        end
        local shoal=g.puffers
        if shoal.active then
            self.reefOrigin=self.reefOrigin or shoal.active.node.position
            assert((shoal.active.node.position-self.reefOrigin).length<.001 and
                (shoal.wave.node.position-self.reefOrigin).length<.001 and
                (shoal.boundary.node.position-self.reefOrigin).length<.001,"Warning moved during charge")
        else self.reefOrigin=nil end
    elseif name=="lantern" then
        if self:cross(.151) then
            g.journey:stage(g,7)
            p:reset() -- Enter at the dive checkpoint, on the sea side of the closed gate.
        end
        local a=g.herd[2].node.worldPosition
        turn(g,c,a,dt)
        c.up=q.y<a.y-1.41
        c.boost=q.y>a.y-.87
        if g.watchers[2].event=="strike" and g.bruise>0 and g.hp<100 then
            self.report("VH/PURSUIT hp="..g.hp)
            g.exiting=true
        end
    elseif name=="uplink" then
        if self:cross(.102) then
            g.journey.coreReady=true
            g.journey:stage(g,14)
        end
        c.use=self:cross(.683)
    elseif name=="resonate" or name=="unplug" then
        if self:cross(.141) then g.journey:stage(g,7) end
        c.use=self:cross(.533) or (name=="unplug" and self:cross(2.738))
        if name=="unplug" then
            c.menu=self:cross(1.91)
            c.inspect=self:cross(3.77) or self:cross(5.16)
            c.scan=self:cross(5.89)
        end
    elseif name=="flash" then
        c.scan=self:cross(.25)
    elseif name=="exit" then
        if t>3.87 then g.exiting=true end
    elseif name=="inspect" then
        c.inspect=self:cross(.8)
    elseif name=="studio" or name=="pause" or name=="record" or name=="journal" then
        if name=="pause" then c.menu=self:cross(.32)
        else require("_proc.SurveyTest").run(self,g,c) end
    elseif name=="hike" or name=="seal" then
        c.z=1. c.boost=true
    elseif name=="wake" then
        if self:cross(0.) then g.journey:stage(g,7,true) end
        -- Hold the swimmer in full view during an arc across the flooded court,
        -- dive and break the surface again. Also exercises the expiry of old trails.
        if t>3.1 and t<10.16 then c.dx=-dt*15.62/.134 end
        c.z=t<12.63 and 1. or 0.
        c.boost=t>10.1 and t<11.91
        c.up=t<.43 or t>12.62
    elseif name=="dive" or name=="estuary" then
        c.z=1.
        c.jump=self:cross(.53)
        c.boost=p.submerged and q.y> -8.9 and q.z<134
        c.up=p.submerged and q.z>146
    end
    return c
end
return F
