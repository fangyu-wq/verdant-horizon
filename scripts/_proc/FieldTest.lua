-- Repeatable input passes. The game receives the same actions and collision as a live session.
local Command=require "Game.Command"
---@class FieldTest
---@field name string
---@field last number
---@field time number
---@field report any
local F={}
F.__index=F

function F.new(name,report)
    return setmetatable({name=name,last=-1.,time=-.32,report=report},F)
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
-- Move the crosshair through ordinary mouse deltas. A miss stays a miss.
---@param g ArkSession
---@param c ArkCommand
---@param point Vector3
local function track(g,c,point,dt)
    local d=point-g.orbit.camera.node.worldPosition
    local yaw=math.deg(math.atan(d.x,d.z))
    local elev=math.deg(math.asin(-d:Normalized().y))
    local drift=(yaw-g.orbit.yaw+180)%360-180
    local pitch=elev-g.orbit.pitch
    c.aim=true
    c.dx=drift*math.min(1.,dt*13.5)/.077
    c.dy=pitch*math.min(1.,dt*13.5)/.077
    return math.abs(drift)+math.abs(pitch)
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
        local deer=g.herd[1].node.worldPosition
        if not p.riding then
            if q.z< -237 and (q-deer).length>14 then
                turn(g,c,Vector3(-32,0,-236),dt)
            else
                if not p.crouched then c.crouch=true end
                if (q-deer).length<15 and g.watchers[1].mark<10 and g.weather.pulseTime>2.7 then c.scan=true end
                turn(g,c,deer,dt)
                if (q-deer).length<2.59 then c.use=true end
            end
        elseif q.z< -47 then
            local z=math.min(-44,q.z+17.5)
            local x=-26-(z< -150 and 5.1*math.sin((z+124)*.046) or 0)
            turn(g,c,Vector3(x,0,z),dt)
            c.boost=true
        else c.use=p.riding and name=="pacer" end
        if self:cross(math.floor(t)) then
            self.report(string.format("VH/MOOR ride=%s grass=%s near=%.2f mark=%.1f xyz=%s",tostring(p.riding),
                tostring(g.veiled),g.adjacent,g.watchers[1].mark,deer:ToString()))
        end
    elseif name=="gate" then
        local error=track(g,c,g.damage.lock:LocalToWorld(Vector3(0,2.65,-.87)),dt)
        c.fire=not g.damage.opened and t>1.36 and error<.8 and p.charge>.827
        c.scan=self:cross(.152)
        if t>3.07 and g.damage.opened then c.aim=false end
    elseif name=="clash" then
        -- A combat close-up needs the foundry's objective and return point.
        if self:cross(0.) then g.journey:stage(g,12) end
        local a=g.herd[3]
        if not a.defeated then
            local i=1
            for j=1,3 do if not a.spent[j] then i=j break end end
            local key=(a.unclad[i] and "Tank" or "Plate")..i
            local n=a.bone[key]
            local error=track(g,c,n.worldPosition,dt)
            c.scan=self:cross(.19) or self:cross(7.42)
            c.fire=t>1.259 and error<1.34 and p.charge>.951 and g.relay.cooldown<=.001 and not c.scan
            if self:cross(math.floor(t)) then
                local hit=g.relay.aimed
                self.report("VH/TRACK "..key.." result="..(hit and hit.name or "none").." offset="..error)
            end
        end
    elseif name=="echo" then
        if self:cross(.175) then
            g.journey.key=true
            g.journey:stage(g,13)
        end
        local d=g.dial
        if d.active then
            if d.clock>.54 and self:cross(math.floor(t*6.)/6.) then
                local drift=d:distance(d.cursor)
                if drift==0 then
                    if d:matched()==#d.target then c.use=true else c.z=-1. end
                else c.x=drift>0 and 1. or -1. end
            end
        elseif g.journey.step==13 then
            -- Reproduce a second interact edge arriving as the decoder returns.
            c.use=t>.38
        elseif g.journey.step==14 and g.journey.timer>1.79 then
            turn(g,c,g.journey.lift,dt)
            c.use=g.journey.interactive
        end
        if g.journey.step==16 and g.journey.timer>3.4 then g.exiting=true end
    elseif name=="echoreset" then
        if self:cross(.105) then g.journey:stage(g,12) end
        if t>5.51 and g.hp==100. and g.journey.step==12 and g.player:point().z<179 then
            self.report("VH/SURVIVAL returned floor="..tostring(g.player.walk.onGround))
            if t>6.5 then g.exiting=true end
        end
    elseif name=="shoal" then
        -- Stay between several fish in the return passage, outside the ray's patrol.
        if self:cross(0.) then
            g.journey:stage(g,7,true)
            p:reset(Vector3(-23.39,-9.45,111.61))
        elseif self:cross(1.56) then
            assert(g.hp==98 and g.bruise==0 and p.stagger==0,"Stacked or missing graze")
            c.scan=true
        elseif self:cross(6.24) then
            assert(g.hp==98,"Flower call did not protect the swimmer")
        elseif self:cross(8.53) then
            assert(g.hp==96,"Shoal did not resume after the call")
            self.report("VH/SHOAL calmed=true resumed=true hp="..g.hp)
            g.exiting=true
        end
    elseif name=="lantern" then
        if self:cross(.151) then g.journey:stage(g,7) end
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
