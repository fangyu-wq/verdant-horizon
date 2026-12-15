-- A single Detour surface, three ecologies. Pursuer and rideable grazer are independent
-- individuals. Underwater navigation is horizontal with a separate depth controller.
local V,Q=Vector3,Quaternion
local min,max,abs,cos,sin,rad=math.min,math.max,math.abs,math.cos,math.sin,math.rad
local range=V(3,6,3)
local function clamp(x,a,b) return min(b,max(a,x)) end
local function norm(x,z) return math.sqrt(x*x+z*z) end
local function toward(x,y,k,dt) return x+(y-x)*(1.-math.exp(-dt*k)) end
local function aim(x,z) return math.deg(math.atan(x,z)) end
local routes={
    {V(-30,21,-224),V(-36,21,-227),V(-41,20,-220),V(-34,19,-214)},
    {V(-40,-7,9),V(-50,-7,24),V(-36,-7,34),V(-8,-7,22),V(-10,-7,7)},
    {V(-34,2,201),V(-28,2,195),V(-16,2,201),V(-21,2,211),V(-34,2,210)},
    {V(-24,12,-108),V(-29,12,-83),V(-24,12,-75),V(-27,12,-123)},
}

---@class WildSentry
---@field animal WildMachine
---@field nav NavigationMesh
---@field body PhysicsWorld
---@field cursor integer
---@field id integer
---@field route Vector3[]
---@field location Vector3
---@field notice number
---@field staticTime number
---@field mark number
---@field freeze number
---@field cooldown number
---@field threat number
---@field sense number
---@field speed number
---@field age number
---@field sequence integer
---@field heading number
---@field lane integer
---@field aimAt Vector3
---@field latest Vector3
---@field winding number
---@field retreat number
---@field stage number
---@field line boolean
---@field owned boolean
---@field hidden boolean
---@field busy boolean
---@field crossing boolean
---@field event string
---@field meter number
local A={}
A.__index=A
---@param scene Scene
---@param a WildMachine
---@param id integer
function A.new(scene,a,id)
    local nav=scene:GetComponent("NavigationMesh")
    assert(nav.initialized,"missing baked routes")
    local self=setmetatable({nav=nav,animal=a,body=scene:GetComponent("PhysicsWorld"),id=id,
        route=routes[id],location=a.spawn,aimAt=a.spawn,latest=a.spawn,age=0.,meter=0.,
        notice=0.,mark=0.,sense=0.,freeze=0.,threat=0.,speed=0.,crossing=false,
        heading=0.,cursor=1,cooldown=0.,retreat=0.,winding=0.,staticTime=0.,stage=0.,
        owned=false,hidden=false,busy=false,line=false,event=""},A)
    self:reset()
    return self
end

function A:reset()
    local a=self.animal
    a.node:SetWorldTransform(a.spawn,a.orientation)
    a.speed,a.nod,a.lean,a.t=0.,0.,0.,0.
    a.cycle,a.bloom,a.gait=0.,0.,0.
    a.listen,a.brace,a.strike=0.,0.,1.
    a.recoil,a.side=1.,0.
    a.lastRoot,a.lastForward,a.feet=nil,nil,{}
    a.rider=false
    self.location=self.nav:FindNearestPoint(a.spawn,range)
    self.heading=a.orientation.yawAngle
    self.lane=0
    self.notice,self.age,self.cursor,self.mark=0.,0.,1,0.
    self.sequence=-1
    self.staticTime,self.freeze,self.sense,self.winding=1.58,0.,0.,0.
    self.owned,self.busy,self.crossing=false,false,false
    self.cooldown,self.retreat,self.meter=1.8,0.,0.
    a:signal(0)
end

function A:tag()
    if self.animal.defeated then
        if self.id~=1 then return end
        -- The call restarts the saddle drive without replacing spent cells.
        self.animal.defeated=false
    end
    self.mark=15.
    if self.id==1 and not self.owned then
        self.freeze=6.6
        self.notice=0.
        self.winding=0.
        self.animal:signal(0)
    end
end

function A:answering(player)
    return self.id==1 and self.mark>0 and (self.freeze>0 or player.crouched)
end

---@param p Vector3
---@param q Vector3
function A:visible(p,q)
    local delta=q-p
    if delta.length<.49 then return true end
    local h=self.body:RaycastSingle(Ray(p,delta:Normalized()),delta.length-.34,CollisionLayerStatic)
    return not h.body
end

---@param player ArkPilot
function A:sight(player,veiled)
    local a,id=self.animal,self.id
    local n=a.node
    local p=player:point()
    local q=n.worldPosition
    local d=p-q
    local h=norm(d.x,d.z)
    local own=id==1
    local strike=id==3
    local open=id==4
    if own and (veiled or p.z> -167 or (player.crouched and self.mark>0)) then return false end
    if open and (p.z> -36 or p.z< -156 or p.y<6) then return false end
    if strike and (p.z<173.5 or p.y<.2 or p.y>9) then return false end
    if id==2 then
        if not player.submerged or p.z>40.5 or p.z< -3.5 then return false end
        local lamp=a.bone.Lantern
        local u=p+V(0,1,0)-lamp.worldPosition --[[@as Vector3]]
        return (u.length<23 and lamp.worldDirection:DotProduct(u:Normalized())>.949 or
            d.length<4.91 or (self.notice>.91 and d.length<13)) and self:visible(lamp.worldPosition,p+V.UP)
    end
    local radius=strike and 34 or open and 45 or player.crouched and 7 or 18
    if h>radius then return false end
    local f=n.worldDirection:DotProduct(d:Normalized())
    local hearing=player.crouched and 1.35 or player.speed>4.5 and 14.78 or 5.54
    return (strike or open or f>.313 or h<hearing or self.notice>.95)
        and self:visible(q+V(0,strike and 2.93 or 1.86,0),p+V(0,1.09,0))
end

-- Space for the explorer and a dismounted grazer in the narrow causeway.
-- Project inward motion onto the contact tangent, then constrain it to Detour.
---@param candidate Vector3
---@param center Vector3
local function separate(candidate,center,radius,limit)
    if abs(center.y-candidate.y)>3.1 then return candidate end
    local x,z=candidate.x-center.x,candidate.z-center.z
    local gap=norm(x,z)
    if gap>=radius or gap<.001 then return candidate end
    local k=min(limit,radius-gap)/gap
    return candidate+V(x*k,0,z*k)
end

-- Hold a lane through the charge and peel off towards the rail. Orienting
-- the head toward the player must not drive the body through them.
---@param q Vector3
---@param point Vector3
---@param player ArkPilot
function A:pass(q,point,player)
    if self.lane==0 or (q-point).length>8. then
        if point.x> -25.38 then self.lane=-1
        elseif point.x< -26.62 then self.lane=1
        elseif self.lane==0 then self.lane=-1 end
    end
    local rail=-26.+3.28*self.lane
    local side=player.riding and 2.58 or 2.32
    local lead=1.13
    if not player.riding and player.mount and q.z>=point.z-.64 then
        -- The inside of this lane may be occupied by the stationary mount.
        -- Round its far shoulder before turning, keeping the rear camera clear.
        local parked=player.mount.node.worldPosition
        if (parked-point).length<3.9 and (parked.x-point.x)*self.lane>0. then
            side,lead=1.05,2.14
        end
    end
    local goal=V(clamp(point.x+self.lane*side,-29.28,-22.72),12,clamp(point.z+lead,-125,-34.2))
    if self.retreat>0 then
        goal=V(rail,12,clamp(self.aimAt.z+4.46,-125,-32.4))
    elseif q.z<point.z-.64 then
        goal=V(rail,12,goal.z)
    end
    return goal, (q-goal).length>1.72 and goal or point
end

---@param player ArkPilot
---@param nextPoint Vector3
---@param look Vector3
function A:move(dt,nextPoint,look,speed,player)
    local a,id=self.animal,self.id
    local n=a.node
    local q=n.worldPosition
    local delta=nextPoint-q
    local gaze=look-q
    local maxRate=id==2 and 69 or id==3 and 96 or 163
    local turn=norm(gaze.x,gaze.z)>.01 and ((aim(gaze.x,gaze.z)-self.heading+180)%360-180) or 0
    local bend=clamp(turn*6.2,-maxRate,maxRate)
    self.heading=self.heading+dt*bend
    a.lean=toward(a.lean,bend/maxRate*(id==3 and -.51 or .79),6,dt)
    local target=norm(delta.x,delta.z)
    local glide=id==2
    local yaw=rad(self.heading)
    local factor=id==3 and 1. or clamp(1.-abs(turn)/136,.08,1.)
    a.speed=toward(a.speed,min(target*3.,speed)*factor,glide and 2.6 or 4.7,dt)
    local course=V(sin(yaw),0,cos(yaw))
    if (id==3 or id==4) and target>.035 then course=V(delta.x/target,0,delta.z/target) end
    local last=self.location
    if a.speed>.009 or id==4 then
        local endpoint=last+course*min(a.speed*dt,target)
        if id==4 then
            if not player.riding and player.mount then
                endpoint=separate(endpoint,player.mount.node.worldPosition,2.15,16.9*dt)
            end
            endpoint=separate(endpoint,player:point(),player.riding and 2.39 or 2.22,16.9*dt)
        end
        local nextLoc=self.nav:MoveAlongSurface(last,endpoint,range,18)
        self.location=nextLoc
        self.meter=self.meter+(nextLoc-last).length
    end
    local w=self.location
    local y=a:floor(w)
    if glide then
        local desired=clamp(nextPoint.y,-11.9,-4.4)+sin(self.age*1.058)*.38
        y=toward(q.y,desired,1.71,dt)
    end
    n:SetWorldTransform(V(w.x,y,w.z),Q(self.heading,V.UP))
end

---@param player ArkPilot
function A:update(dt,player,veiled)
    local a,id=self.animal,self.id
    local q=a.node.worldPosition
    local point=player:point()
    local d=(point-q).length
    self.event=""
    self.mark=max(0.,self.mark-dt)
    if self.owned or a.rider then
        if a.rider then a.defeated=false end
        a:signal(-1)
        a.listen,a.brace,a.strike=0.,0.,1.
        a.nod=toward(a.nod,0.,4.6,dt)
        a.lean=toward(a.lean,0.,6.,dt)
        self.notice=0.
        return
    end
    if a.defeated then
        a.speed=0.
        a.listen,a.brace=0.,toward(a.brace,0.,9.,dt)
        a.nod=toward(a.nod,1.39,3.73,dt)
        a:signal(-1)
        self.notice,self.winding=0.,0.
        return
    end
    if d>102 then a.speed=0. return end
    self.age=self.age+dt
    self.freeze=max(0.,self.freeze-dt)
    self.cooldown=max(0.,self.cooldown-dt)
    self.staticTime=max(0.,self.staticTime-dt)
    self.sense=self.sense-dt
    self.retreat=max(0.,self.retreat-dt)
    if self.sense<=0 then
        self.sense=.101
        self.line=self:sight(player,veiled)
        if self.line then self.latest=point end
    end
    local was=a.alert
    local caged=self.freeze>.0
    if self.line and not caged then
        self.notice=min(1.39,self.notice+dt*(id==1 and .492 or 1.24))
    else
        self.notice=max(0.,self.notice-dt*(veiled and .99 or .362))
    end
    local attack=self.notice>=.96 or (was==2 and self.notice>.522)
    local level=attack and 2 or self.notice>.063 and 1 or 0
    if level~=was then
        a:signal(level)
        self.event="alarm"
    end
    if id==4 and point.z> -35.9 then attack=false self.winding=0. end
    local mark=self.route[self.cursor]
    local wait=self.staticTime>0
    local speed=({1.28,2.68,1.79,2.46})[id]
    local face=mark
    if (mark-q).length<1.77 then
        self.cursor=self.cursor%#self.route+1
        self.staticTime=id==1 and 2.25 or .42
    end
    local answering=self:answering(player)
    if answering then
        -- Present the stirrup on arrival. The rider inherits this heading.
        local gap=norm(point.x-q.x,point.z-q.z)
        face=gap>4.72 and point or q+V(.84,0,.54)
        mark=q
        if gap>4.72 and point.z< -167 and self:visible(q+V.UP*1.52,point+V.UP) then
            mark=point+(q-point)*(4.3/gap)
            speed=2.56
        end
        self.winding=0.
    elseif caged then
        mark=q
        face=q+a.node.worldDirection
        self.winding=0.
    elseif self.winding>0 then
        self.winding=max(0.,self.winding-dt)
        mark=q
        face=self.aimAt
        if self.winding<=0 then
            self.event="strike"
            self.cooldown=id==3 and max(2.88,5.81-.863*a.damage) or 3.463
            self.retreat=id==3 and 1.07 or 1.89
        end
    elseif self.retreat>0 then
        if id==3 then
            mark=V(-26+sin(self.age*.629)*9,2,206+cos(self.age)*3)
            face=point
        elseif id==4 then
            mark,face=self:pass(q,point,player)
        end
        speed=id==1 and 3.9 or 4.78
    elseif level==1 then
        mark=q
        face=self.latest
    elseif attack then
        face=self.latest
        mark=face
        speed=({5.82,5.06,3.91,16.87})[id]
        if id==3 then
            local diff=q-face
            local dist=max(.04,norm(diff.x,diff.z))
            local side=sin(self.age*.76)*4.86
            local r=10.89+1.77*cos(self.age*.549)
            mark=face+V((r*diff.x+side*diff.z)/dist,0,(r*diff.z-side*diff.x)/dist)
            mark=V(clamp(mark.x,-40,-12),2,clamp(mark.z,189,211.6))
        elseif id==4 then
            mark,face=self:pass(q,point,player)
        end
        local reach=id==3 and 28 or id==2 and 5.91 or 2.94
        local alongside=id~=4 or abs(point.x-q.x)>1.97 or q.z>point.z+.8
        if self.cooldown==0 and d<reach and self.line and alongside then
            self.aimAt=point
            self.winding=id==3 and max(1.256,2.164-.232*a.damage) or .781
            self.stage=self.winding
            self.event="windup"
        end
    elseif wait then
        mark=q
        face=q+a.node.worldDirection
    end
    -- Time the anticipation against the current warning, even on a damaged
    -- Keeper. A scan or a broken panel can cancel it without a follow-through.
    if self.event=="strike" then
        a.strike,a.brace=0.,0.
    elseif self.winding>0 then
        local u=min(1.,(1.-self.winding/self.stage)*1.42)
        a.brace=u*u*(3.-2.*u)
    else
        a.brace=toward(a.brace,0.,8.,dt)
    end
    local bow=answering and d<5.6
    local listen=answering and not bow and 1. or level==1 and not caged and .68 or 0.
    a.listen=toward(a.listen,listen,8.,dt)
    -- The ray's survey lamp is a child of the jaw; preserve its sight line.
    local jaw=id==2 and (self.winding>0 and .73 or self.retreat>1. and .52 or 0.) or 0.
    a.nod=toward(a.nod,bow and .93 or jaw,5.2,dt)
    self:move(dt,mark,face,speed,player)
end
return A
