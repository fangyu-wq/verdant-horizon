-- Black-box traversal of the actual playable entry. This controller only returns
-- the keyboard/mouse actions. No teleports, grants, direct damage or quest writes.
local Command=require "Game.Command"
local V=Vector3
local abs,min,max,sin=math.abs,math.min,math.max,math.sin
local function clamp(x,a,b) return min(b,max(a,x)) end

---@param d Vector3
local function heading(d) return math.deg(math.atan(d.x,d.z)) end
local function delta(a,b) return (b-a+180)%360-180 end
local function mouse(g,c,yaw,pitch,dt,aim)
    local step=min(1.,dt*(aim and 13.6 or 6.81))
    local dx,dy=delta(g.orbit.yaw,yaw),pitch-g.orbit.pitch
    local sensitivity=aim and .077 or .134
    c.dx,c.dy=step*dx/sensitivity,step*dy/sensitivity
    return abs(dx)+abs(dy)
end

---@param position Vector3
local function steer(g,c,position,dt,pitch,stop)
    local d=position-g.player:point() --[[@as Vector3]]
    local v=heading(d)
    local dist=math.sqrt(d.x*d.x+d.z*d.z)
    mouse(g,c,v,pitch or 4.4,dt)
    if dist>(stop or .24) and abs(delta(g.orbit.yaw,v))<41 then c.z=1. end
    return dist
end

---@param target Vector3
local function dive(g,c,target,dt,up)
    local q=g.player:point() --[[@as Vector3]]
    local dist=steer(g,c,target,dt,-1.73,.61)
    if g.player.submerged then
        if up then c.up=true
        else
            c.up=q.y<target.y-.53
            c.boost=q.y>target.y+.47
        end
    end
    return dist
end

---@param g ArkSession
---@param target Vector3
local function focus(g,c,target,dt)
    local d=target-g.orbit.camera.node.worldPosition
    c.aim=true
    return mouse(g,c,heading(d),math.deg(math.asin(-d:Normalized().y)),dt,true)
end

---@class JourneyTest
---@field report any
---@field clock number
---@field mark number
---@field freshness number
---@field scan number
---@field triggered boolean
---@field story boolean
---@field finished boolean
---@field previous integer
---@field time number
---@field nextShot number
---@field before number
---@field step integer
---@field mode string
---@field saves table<number,boolean>
---@field cap string
---@field cover boolean
---@field jumped boolean
---@field gallop boolean
---@field strike boolean
---@field off boolean
---@field tap number
---@field senseAt number
---@field dashes integer
---@field evade number
---@field side number
---@field band integer
---@field leg integer
---@field field integer
---@field leaf integer
---@field changed number
---@field readTime number
---@field sampleTime number
---@field revisit fun(g:ArkSession,c:ArkCommand,dt:number):boolean|nil
local T={}
T.__index=T

function T.new(name,report,file,revisit)
    local self=setmetatable({mode=name,report=report,clock=0.,mark=0.,freshness=0.,scan=0.,
        triggered=false,finished=false,story=name=="tour" or name=="bridge",previous=0,time=0.,nextShot=.0,before=0.,step=0,
        field=1,leaf=0,changed=0.,sampleTime=0.,readTime=0.,leg=1,tap=0.,senseAt=0.,dashes=0,evade=.0,side=1.,band=0,saves={},cap=file or "",cover=false,jumped=false,gallop=false,strike=false,off=false},T)
    if revisit then self.revisit=require("_proc.Revisit")() end
    return self
end

function T:proof(n)
    if self.cap=="" or self.saves[n] or (self.mode=="bridge" and n<50) then return end
    self.saves[n]=true
    local frame=Image:new()
    local ok=graphics:TakeScreenShot(frame)
    if ok then ok=frame:SavePNG(self.cap.."_"..n..".png") end
    self.report("VH/PROOF "..n.." frame="..frame.width.."x"..frame.height.." saved="..tostring(ok))
end

---@param g ArkSession
---@param c ArkCommand
function T:collect(g,c,dt)
    local f=g.flowers
    local n=g.journey.step
    local q=g.player:point()
    ---@type (integer|Vector3)[]
    local goals
    if n==1 then
        goals={1,2,V(-41,0,-280),V(-44,0,-268),V(-31,0,-256)}
    elseif n==7 and g.dial.received[1] then
        goals={V(-62,-11.419,13.51),3,V(-64,-10.16,13.21),V(-43,-11.5,14.66)}
    elseif n==10 then
        goals={V(-18.34,-9.247,62.71),V(-18.61,-9.17,81.47),V(-9.81,-8.53,81.48),
            4,V(-14.77,-10.41,84.29),V(-15.75,-10.28,98.73)}
    elseif n==13 then goals={V(-42,2.41,194.26),5,V(-35.1,2.04,216.32),V(-26,2.07,216.27)} end
    if not goals then return false end
    local i=goals[self.field]
    if i==nil then return false end
    if type(i)=="number" then
        ---@cast i integer
        local point=f.flower[i].worldPosition
        local aim=point-q
        local gap=(aim-V.UP*.94).length
        if not f.saved[i] and not f.track then c.botany=true end
        if f.saved[i] then
            -- Take in the vista as the field journal reveals each new find.
            self.readTime=self.readTime+dt
            local u=min(1.,self.readTime/4.75)
            local way=goals[self.field+1] or g.journey.point
            local nextPos=way --[[@as Vector3]]
            if type(way)=="number" then
                ---@cast way integer
                nextPos=f.flower[way].worldPosition
            end
            mouse(g,c,heading(aim)+delta(heading(aim),heading(nextPos-q))*u^2,-.7-11.3*sin(u*3.14),dt)
            if u>=1. then self.field=self.field+1 self.readTime,self.sampleTime=0.,0. end
        elseif gap>3.04 then
            if g.player.submerged then dive(g,c,point-V.UP*.94,dt)
            else steer(g,c,point,dt,5.3,1.61) end
            if gap<8.12 and not f.pollinated[i] and g.weather.pulseTime>2.6 then c.scan=true end
        else
            self.sampleTime=self.sampleTime+dt
            local u=self.sampleTime
            local near=point-g.orbit.camera.node.worldPosition
            mouse(g,c,heading(aim)+8.*sin(1.27*u),math.deg(math.asin(-near:Normalized().y))+4.1*sin(u*1.82),dt)
            if not f.pollinated[i] and g.weather.pulseTime>1.91 then c.scan=true end
            if u>1.457 then self:proof(30+i) end
            c.use=u>3.89 and f.ready
        end
    else
        local dist
        if g.player.submerged then dist=dive(g,c,i,dt)
        else dist=steer(g,c,i,dt,5.46) end
        if dist<1.23 then self.field=self.field+1 end
    end
    return true
end

---@param g ArkSession
function T:read(g,dt)
    local p,j=g.player,g.journey
    local c=Command.neutral()
    if not p.active then return c end
    if self.clock==0. then
        local options=require "Game.Options"
        if options.riding then require("_proc.HeroStudy").ride(g,options) end
    end
    local q=p:point() --[[@as Vector3]]
    local n,t=j.step,j.timer
    self.clock=self.clock+dt
    if n~=self.step then
        self.triggered=false
        self.leg,self.field=1,1
        self.readTime,self.sampleTime=0.,0.
        self.previous,self.step=self.step,n
        self.mark,self.scan,self.before=self.clock,0.,-1.
    end
    if self.revisit and self.revisit(g,c,dt) then return c end
    local last=self.before
    self.before=t
    local function once(time) return last<time and t>=time end
    local m=self.story
    -- First reading of the captions, inspection of landmarks and deliberate aiming.
    -- "express" uses continuous input and the shortest solution as a separate regression.
    local wait=m and ({6,4.4,4.15,3.8,7,5,3,4.5,11,4.3,2.3,4,4.3,4.2,0,7})[n] or .23
    local board=g.dial
    if board.active then
        local j0=board.cursor
        local dist=board:distance(j0)
        if self.band~=board.station then
            self.band=board.station
            self.tap=m and 6.74 or .465
            self.senseAt=m and 3.65 or .24
        end
        if board.clock>=self.senseAt then
            c.scan=true
            self.senseAt=math.huge
        elseif board.clock>=self.tap then
            if dist~=0 then
                c.x=dist>0 and 1. or -1.
                self.tap=board.clock+(m and .73 or .087)
            elseif board:matched()==#board.value then
                c.use=true
            else
                c.z=-1.
                self.tap=board.clock+(m and 2.32 or .176)
                self.senseAt=self.tap-(m and 1.19 or .072)
            end
        end
        if board.clock>.85 and board.cursor==2 then self:proof(board.station+20) end
        return c
    else self.band=0 end
    if g.veiled then self.cover=true end
    if p.riding and p.speed>12.4 then self.gallop=true end
    if p.slid then self.strike=true self.dashes=self.dashes+1 end
    if m and t>wait and self:collect(g,c,dt) and self.clock<534. then return c end
    if n<=3 then
        local deer=g.herd[1].node.worldPosition
        local gap=(deer-q).length
        if t>wait then
            if n==1 and q.z< -239 then
                steer(g,c,V(-32.4,0,-236.9),dt,5)
                if q.z> -244 and not p.crouched then c.crouch=true end
            else
                if not p.crouched and p.speed<5.1 then c.crouch=true end
                if gap<17 and g.watchers[1].mark<6 and g.weather.pulseTime>3.1 then c.scan=true end
                steer(g,c,deer,dt,4.6,2.016)
                if n==3 and gap<2.756 and not p.riding then c.use=true end
            end
        elseif m and n==1 then mouse(g,c,18.*sin(t*.68),7.-9.*sin(t*.51),dt)
        else mouse(g,c,heading(deer-q),4,dt) end
        if n==3 and gap>5.3 and g.weather.pulseTime>.283 and g.weather.pulseTime<.85 then self:proof(n) end
        if m and n==2 and t<wait then
            mouse(g,c,heading(deer-q)+13.1*sin(t*1.43),4.,dt)
        end
    elseif n==4 then
        local z=min(-49.,q.z+19.)
        local x=-26.-(z< -150 and 4.97*sin((z+124)*.046) or 0.)
        steer(g,c,V(x,0,z),dt,5.1)
        if t<wait then c.z=0. mouse(g,c,29.1*sin(t*.88),4.2-11.3*sin(t*.82),dt) end
        c.boost=t>=wait and (not m or q.z> -163 or q.z< -204)
        if q.z> -107 then self:proof(n) end
    elseif n==5 then
        if p.riding then
            mouse(g,c,0.,4.,dt)
            if q.z< -46 then c.z=1. elseif p.speed<1.2 then c.use=true end
        else
            if once(3.42) then c.scan=true end
            local err=focus(g,c,g.damage.lock:LocalToWorld(V(0,2.65,-.887)),dt)
            c.fire=t>wait+.86 and p.charge>=.947 and err<.93
            if self.mode=="bridge" then
                -- Distinguish the parked mount and the attacking pursuer. A camera
                -- position is a poor substitute for the player's physical position.
                local hit=g.relay.aimed
                local camera=g.orbit.camera.node
                local parked,hunter=g.herd[1].node,g.herd[4].node
                local id=hit and hit.target and hit.target.node.name or (hit and hit.name or "none")
                if once(3.13) or once(5.15) or once(7.36) or
                    (c.fire and g.relay.cooldown<=0. and not g.relay.pending) then
                    local aim=g.orbit:ray()
                    local depth=(q-aim.origin):DotProduct(aim.direction)
                    self.report(string.format("VH/SHOULDER t=%.3f pressing=%s aimed=%s dist=%.3f playerDepth=%.3f cam=%s player=%s mount=%s pursuer=%s",
                        t,tostring(c.fire),id,hit and hit.distance or -1.,depth,camera.position:ToString(),q:ToString(),
                        parked.position:ToString(),hunter.position:ToString()))
                    self:proof(c.fire and 54+math.min(g.relay.shots,3) or 50+math.floor((t-2.)/2))
                end
            end
        end
    elseif n==6 then
        if self.mode=="bridge" and t>.68 then
            self.report("VH/BRIDGE finished="..tostring(g.damage.opened).." shots="..g.relay.shots)
            g.exiting=true
            return c
        end
        if t>.247 then self:proof(n) end
        -- Sample both sides of the lighting transition, apart from frame metering.
        if q.z> -20 and q.z< -16 then self:proof(56) end
        if q.z> -6 and q.y>6.6 and q.y<9.4 then self:proof(57) end
        if m and t<wait then mouse(g,c,27.76*sin(t*.673),1.41-13.*sin(t*.628),dt) end
        if t>wait+.76 then
            steer(g,c,V(-26,0,11.62),dt,8.1)
            c.boost=true
            c.jump=q.z> -11.82 and not self.jumped
            if c.jump then self.jumped=true end
        end
    elseif n==7 then
        if t>1.17 and t<2. then self:proof(58) end
        local bell=board.buoy[board.selected].worldPosition
        local goal=bell-V.UP*.94
        local gap=(q-goal).length
        if m and self.leg==1 and t<17.4 then
            -- Read the patrol cone from below before swimming to the first listening post.
            local croc=g.herd[2].node.worldPosition
            if t<wait then mouse(g,c,3,15,dt)
            elseif q.y> -9.671 and t<8.5 then dive(g,c,V(-32,-11.72,9.),dt)
            else
                local deltaEye=croc-g.orbit.camera.node.worldPosition
                mouse(g,c,heading(deltaEye),math.deg(math.asin(-deltaEye:Normalized().y)),dt)
                if g.weather.pulseTime>4.83 then c.scan=true end
                if p.depth<8.4 then c.boost=true end
                if (t>11.94 and g.focus.studied[2]) or g.herd[2].alert==2 then self.leg=2 end
            end
        elseif t>wait then
            local ahead=goal
            local second=board.received[1] or board.received[2]
            if m and second and gap>14. then
                ahead=V(goal.x,-11.9,goal.z-2.87)
                if g.watchers[2].animal.alert==2 then ahead=V(goal.x,-13.91,goal.z-3.) end
            end
            dive(g,c,ahead,dt)
            if gap<3.12 and j.interactive then c.use=true end
            if m and gap>4 and g.weather.pulseTime>10.1 then c.scan=true end
        else mouse(g,c,0,8,dt) end
        if gap<11.7 and p.depth>6 then self:proof(n) end
    elseif n==8 then
        if t>wait then
            if q.z<38.3 then dive(g,c,V(-26,-9.56,38.9),dt)
            else dive(g,c,V(-26,-9.647,50),dt) end
        else mouse(g,c,heading(V(-26,-8.6,51)-q),1,dt) end
        if q.z>36 then self:proof(n) end
    elseif n==9 then
        local pos=V(-26,-9.62,59.15)
        if q.z<56.7 or not j.interactive then dive(g,c,pos,dt)
        elseif m then mouse(g,c,24.*sin(t*1.22)*(1.-min(1.,t/10.)),1.12*sin(t*2.)-4.,dt)
        else mouse(g,c,0,-1.86,dt) end
        if t>wait and j.interactive then c.use=true end
        if q.z>52 then self:proof(n) end
    elseif n==10 then
        if t>wait then
            if q.z<62.3 then dive(g,c,V(-18.47,-9.15,62.99),dt)
            elseif q.z<80 then dive(g,c,V(-18.43,-9.04,82.33),dt)
            elseif q.z<96.32 then dive(g,c,V(-15.86,-9.63,98),dt)
            else dive(g,c,j.point,dt) end
        end
    elseif n==11 then
        for _,wheel in ipairs(g.network.impellers) do
            local d=p.root.worldPosition-wheel.worldPosition
            if abs(d.z)<.64 then
                assert(d.x*d.x+d.y*d.y<3.2^2,"Pilot missed the bore of "..wheel.name)
            end
        end
        if m and t<wait then mouse(g,c,1,-1,dt)
        elseif q.z<145 then dive(g,c,V(-26,-9.47,150),dt)
        else dive(g,c,V(-26,2,180),dt,true) end
        if q.z>152 and q.z<162 then self:proof(n) end
        if q.z>163.34 and q.z<164.34 then self:proof(59) end
        if not p.submerged and q.z>165.71 and q.z<166.86 then self:proof(60) end
    elseif n==12 then
        local boss=g.herd[3]
        if q.z<183.31 then
            steer(g,c,V(-26,2,190),dt,-2)
            c.boost=q.z>175 and q.z<181.8
            c.crouch=c.boost and p.speed>=5.4 and not self.triggered
            if c.crouch then self.triggered=true end
        elseif not boss.defeated then
            local i=1
            for k=1,3 do if not boss.spent[k] then i=k break end end
            local name=(boss.unclad[i] and "Tank" or "Plate")..i
            local target=boss.bone[name]
            local err=focus(g,c,target.worldPosition,dt)
            local gap=m and 6.13 or .84
            if self.scan<=0 then c.scan=true self.scan=6.1 end
            self.scan=self.scan-dt
            local warning=g.watchers[3].winding
            if warning>.014 and warning<.673 and self.evade<=0 then
                self.evade=.702
                self.side=q.x< -26 and 1. or -1.
            end
            if self.evade>0 then
                self.evade=self.evade-dt
                c.x=self.side
                c.crouch=p.speed>=5.4 and p.slide<=0
                c.boost=true c.aim=false
            end
            if t>wait and err<1.77 and p.charge>.9 and self.clock>self.nextShot and c.aim then
                c.fire=true self.nextShot=self.clock+gap
            end
            if boss.damage>0 and boss.unclad[2] then self:proof(n) end
        end
    elseif n==13 then
        if t>wait then
            if q.z<210 then steer(g,c,V(-20,2,213),dt,4)
            else steer(g,c,V(-26,2,216.32),dt,1.4,.62) end
            if j.interactive then c.use=true end
        end
    elseif n==14 then
        if t>wait+.742 then
            steer(g,c,j.lift,dt,12,.36)
            c.use=j.interactive
        end
    elseif n==15 then
        if t>9.77 then self:proof(n) end
    elseif n==16 and t>wait+.4 then
        self:proof(n)
        if self.cap~="" and self.story and self.leaf<10 then
            -- The trace branch reopens all recovered entries at the final anchor
            -- with ordinary key edges. Do not charge photo review to timed runs.
            local s=assert(g.visor)
            if self.leaf==0 then
                c.menu=true
                self.leaf,self.changed=1,self.clock
            elseif self.clock-self.changed>.57 then
                local page=self.leaf
                if page<=8 then
                    assert(s.menu and g.suspended and not p.physics.updateEnabled)
                    self:proof(40+page)
                    if page==3 then c.z=1.
                    elseif page==8 then c.reset=true
                    else c.x=-1. end
                else
                    assert(not s.menu and p.physics.updateEnabled and j.up and g.flowers.count==5)
                    self.report("VH/LOGBOOK letters=3 flowers=5 recenter=true resumed=true")
                    self:proof(49)
                end
                self.leaf,self.changed=page+1,self.clock
            end
            return c
        end
        self.finished=j.key and j.coreReady and g.boarded and self.gallop and self.jumped and g.damage.opened
            and g.herd[3].damage==3 and g.network.count==100 and self.cover and self.strike
            and board.received[1] and board.received[2] and board.received[3]
        if m then self.finished=self.finished and g.flowers.count==5 end
        self.report("VH/FIELDNOTES flowers="..g.flowers.count.." records="..g.focus.count)
        self.report(string.format("VH/JOURNEY finished=%s hidden=%s gallop=%s jump=%s slide=%s hits=%d shots=%d seconds=%.3f",
            tostring(self.finished),tostring(self.cover),tostring(self.gallop),tostring(self.jumped),
            tostring(self.strike),g.relay.hits,g.relay.shots,self.clock))
        g.exiting=true
    end
    if t>(m and 135. or 48.) or self.clock>(m and 549. or 239.) then
        self.report("VH/ROUTE_STALLED n="..n.." xyz="..q:ToString().." target="..j.point:ToString())
        g.exiting=true
    end
    return c
end
return T
