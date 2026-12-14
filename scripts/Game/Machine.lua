-- Pose players share immutable skeletons. Only nodes, optics and task state belong to an instance.
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi
local min,max,abs=math.min,math.max,math.abs
local links=require "Game.Links"
local solve=links.solve
local M=require "Game.Markings"
local Beam=require "Game.SurveyLight"
local Meadow=require "Game.Meadow"
---@type table<string,any>
local species=require "Game.Species"
---@class WildMachine
---@field node Node
---@field bone table<string,Node>
---@field land WorldTerrain
---@field mesh AnimatedModel
---@field light Material
---@field beam Light|nil
---@field kind string
---@field spec any
---@field t number
---@field cycle number
---@field bloom number
---@field gait number
---@field lastRoot Vector3|nil
---@field lastForward Vector3|nil
---@field feet table<number, {rest:Vector3, velocity:Vector3, phase:number, anchor:Vector3}>
---@field speed number
---@field alert number
---@field wear number
---@field lean number
---@field nod number
---@field damage number
---@field rider boolean
---@field defeated boolean
---@field unclad table<number,boolean>
---@field spent table<number,boolean>
---@field slot integer
---@field spawn Vector3
---@field orientation Quaternion
local A={}
A.__index=A

local function partMaterial(mesh,name)
    for j=0,mesh:GetNumGeometries()-1 do
        local m=mesh:GetMaterial(j)
        if m and m.name=="Materials/"..name..".xml" then
            local copy=m:Clone()
            assert(mesh:SetMaterial(j,copy))
            return copy
        end
    end
    error("missing optical circuit "..name)
end
---@param n Node
---@param land WorldTerrain
---@return WildMachine
function A.new(n,kind,land,slot)
    local mesh=assert(n:GetComponent("AnimatedModel"))
    local skeleton=mesh.skeleton
    mesh.animationLodBias=0
    mesh.drawDistance=kind=="Keeper" and 146 or 175
    mesh.shadowDistance=134
    mesh.viewMask=0x200000
    local bones={}
    for i=0,skeleton.numBones-1 do
        local bone=skeleton:GetBone(i)
        bones[bone.name]=bone.node
    end
    local a=setmetatable({node=n,kind=kind,land=land,spec=species[kind],spawn=n.worldPosition,
        orientation=n.worldRotation,mesh=mesh,bone=bones,t=0.0,speed=0.0,cycle=0.0,bloom=0.0,rider=false,
        light=partMaterial(mesh,"Oculus"),alert=0.0,wear=0.0,defeated=false,slot=slot or 1,
        unclad={},spent={},feet={},gait=0.0,lean=0.0,nod=0.0,damage=0.0},A)
    if kind=="Caiman" then
        local cone=n:GetChild("SurveyBeam",true)
        if cone then a.beam=cone:GetComponent("Light") end
    end
    M.clad(n,kind)
    return a
end
function A:signal(level)
    if self.alert==level then return end
    self.alert=level
    local hue=level<0 and V(.024,4.3,3.11) or level==0 and V(.043,2.93,7.986) or
        (level==1 and V(6.54,3.16,.053) or V(8.65,.063,.012))
    self.light:SetShaderParameter("hue",Variant(hue))
end

---@param p Vector3
function A:floor(p)
    if self.slot<0 then return 0. end -- flat studio turntable
    if self.kind=="Keeper" then return 2.03 end
    if links.deck(p) then return links.deckY end
    if self.land and self.land:IsCollisionReady(p) then return self.land:GetHeight(p) end
    return self.node.worldPosition.y
end

-- A circling flower faces the player even while moving sideways. Drive the
-- gait from travel over the ground, including steps taken to turn in place.
function A:gaitStep(dt)
    local root,forward=self.node.worldPosition,self.node.worldDirection
    local keeper=self.kind=="Keeper"
    local speed=0.
    if self.lastRoot and (root-self.lastRoot).length>3. then
        self.feet,self.gait={},0.
    elseif self.slot>=0 and self.lastRoot and self.lastForward and dt>0 then
        local delta=root-self.lastRoot
        local turn=(forward-self.lastForward).length*(keeper and 3.5 or .87)
        speed=math.sqrt(delta.x^2+delta.z^2+turn^2)/dt
    end
    self.lastRoot,self.lastForward=root,forward
    -- Physics may advance zero or two ticks between presents. Smooth the
    -- shape of the stride, but advance its phase by the actual distance.
    self.gait=self.gait+(speed-self.gait)*(1.-math.exp(-dt*9.))
    local motion=min(1.,self.gait/(keeper and 1.96 or 1.32))
    local pace=min(1.,self.gait/12.)
    local stride=motion*(keeper and 3.36 or 1.71+3.13*pace)
    if stride>.001 then self.cycle=(self.cycle+dt*speed/stride)%1 end
    return motion,pace,stride
end

---@param animal WildMachine
local function step(animal,i,leg,motion,pace,stride,dt)
    local hip,knee,hoof=animal.bone["Hip"..i],animal.bone["Knee"..i],animal.bone["Hoof"..i]
    local base=animal.node
    local keeper=animal.kind=="Keeper"
    local phase=keeper and leg.phase or leg.phase+(leg.gallop-leg.phase)*pace*pace
    local p=(phase+animal.cycle)%1
    local fore=leg.fore
    local pole=V(.09*leg.s,0,fore and 1 or -1)
    local contact=keeper and .267 or .202
    local u=leg.upper --[[@as Vector3]]
    local v=leg.lower --[[@as Vector3]]
    local stance=keeper and .47 or .51-.293*pace
    local swing=max(0.,(p-stance)/(1.-stance))
    local reach=stride*(stance*.5-p+swing*swing*(3.-2.*swing))
    local rest=base:LocalToWorld(animal.spec.root+leg.hip+u+v)
    local foot=animal.feet[i]
    if not foot then
        foot={rest=rest,velocity=V.ZERO,phase=p,anchor=rest}
        animal.feet[i]=foot
    end
    local delta=rest-foot.rest
    foot.rest=rest
    if dt>0 then
        local velocity=V(delta.x,0,delta.z)/dt
        foot.velocity=foot.velocity+(velocity-foot.velocity)*(1.-math.exp(-dt*16.))
    end
    local touchdown=rest+foot.velocity*(reach/max(.1,animal.gait,foot.velocity.length))
    -- Pin the shoe in world space until toe-off, then blend into the new
    -- trajectory. Never drag a foot across a camera cut or checkpoint warp.
    if motion<.02 or foot.phase-p>.5 or (foot.anchor-rest).length>(keeper and 1.44 or .855) then
        foot.anchor=touchdown
    end
    foot.phase=p
    local release=min(1.,swing*3.3)
    touchdown=foot.anchor+(touchdown-foot.anchor)*(release*release*(3.-2.*release))
    local lift=motion*(.258+.109*pace)*sin(swing*pi)^1.64
    local h=animal:floor(touchdown)
    local target=V(touchdown.x,h+contact+lift,touchdown.z)
    if keeper then pole=V(leg.s*.74,1,leg.tier*.1) end
    local aim=hip.parent:WorldToLocal(target)-hip.position --[[@as Vector3]]
    local a,b=solve(u,v,aim,pole)
    hip.rotation=a
    knee.rotation=b
    hoof.worldRotation=base.worldRotation*Q(motion*21*sin(2*pi*swing)*sin(pi*swing),0,0)
end

local function strider(a,dt)
    local t,b=a.t,a.bone
    local root=a.node.worldPosition --[[@as Vector3]]
    local s,pace,stride=a:gaitStep(dt)
    local beat=sin(a.cycle*4*pi)
    local forward=a.node.worldDirection
    local tilt=math.atan(a:floor(root-forward*.71)-a:floor(root+forward*.71),1.42)
    local pitch=min(18,max(-18,57.296*tilt))
    b.Hull.position=a.spec.root+V(sin(t*1.98)*.017,-.082-.071*s+s*beat*.058+cos(3.23*t)*.011,0)
    b.Hull.rotation=Q(pitch+sin(a.cycle*2*pi)*s*4,1.73*sin(t),-a.lean*9)
    b.Neck.rotation=Q(2.83*sin(t*1.65)+pace*23+beat*4*s+19*a.nod,6*sin(t*.9),2*cos(t*.74))
    b.Skull.rotation=Q(2.95*cos(t*1.1)-pace*19+6*a.nod,8.1*sin(.77*t),2.37*sin(t*1.32))
    -- A nod spills the sails, then both tuck aft against the slipstream.
    local fold=max(pace,a.nod*.77)
    a.bloom=a.bloom+(fold-a.bloom)*(1.-math.exp(-dt*4.8))
    local sweep=5+32*a.bloom+4*sin(2*t)
    local dip=-4-24*a.bloom+2.6*cos(t*1.83)
    local trim=11*a.lean+3*sin(t*2.39)
    b.PinnaL.rotation=Q(dip,-sweep,trim+16*a.bloom)
    b.PinnaR.rotation=Q(dip,sweep,trim-16*a.bloom)
    b.Tail.rotation=Q(34*pace+5*sin(t*.87),14*sin(t*1.5)-a.lean*24,-trim)
    for j,leg in ipairs(a.spec.legs) do step(a,j,leg,s,pace,stride,dt) end
    if root.z< -120 then Meadow.press(a.slot,root+V(0,.281,0),1.176) end
end

local function caiman(a,dt)
    local t,b=a.t,a.bone
    -- Integrate frequency: multiplying the entire lifetime by the current
    -- speed made the flukes snap to a different phase on every turn.
    a.cycle=(a.cycle+dt*(1.84+.32*abs(a.speed)))%(2*pi)
    local w=a.cycle
    b.Hull.position=V(0,.152*sin(w-.36),0)
    b.Hull.rotation=Q(2.11*sin(w+.31),3.93*cos(w),3.4*cos(t)-a.lean*11)
    b.Skull.rotation=Q(5.2+2.34*cos(w),7.1*sin(t*.964),-.63)
    b.Jaw.rotation=Q(4.78+2.98*sin(t*1.52)+a.nod*22,0,0)
    b.Waist.rotation=Q(1.4,12.6*sin(w-.52),0)
    b.Lantern.rotation=Q(12.2+9.3*cos(w),32.46*sin(t*1.236),0)
    if a.beam then Beam.update(a.beam) end
    for i=1,5 do b["Caudal"..i].rotation=Q(.72,12.6*sin(w-i*.61),.34) end
    for i=1,4 do
        local s=i%2==1 and -1 or 1
        local phase=w-(i<3 and 0 or 1.24)
        b["Fin"..i].rotation=Q(5*cos(phase),s*7*sin(phase),s*15*sin(phase)+a.lean*5)
        b["Paddle"..i].rotation=Q(6+8*cos(phase-.4),s*5*cos(phase),s*19*sin(phase-.72))
    end
end

local function keeper(a,dt)
    local t,b=a.t,a.bone
    local moving,_,stride=a:gaitStep(dt)
    local target=a.defeated and -1. or min(1,a.alert*.5+a.nod*.37)
    a.bloom=a.bloom+(target-a.bloom)*(1.-math.exp(-dt*3.6))
    local wake=a.bloom
    local beat=cos(a.cycle*4*pi)
    b.Hull.position=a.spec.root+V(.094*sin(t*2.14),.071*cos(t*2.31)+beat*moving*.104-a.nod*.52,0)
    b.Hull.rotation=Q(-2.195*cos(t*1.731)+a.nod*19,4.71*sin(t*1.28),a.lean*6.4)
    b.Mantle.rotation=Q(-6.53+sin(t)*3.4+7*math.max(0,wake),0,3*sin(t*1.76))
    b.Skull.rotation=Q(8.1+2.8*sin(t*2.66),12.9*sin(t*.71),t*20)
    local open=14-27*wake-2.8*cos(t*1.91)
    local yaw=10-14*wake
    b.RuffL.rotation=Q(4.1*sin(t*1.21),-yaw,-open)
    b.RuffR.rotation=Q(4.1*sin(t*1.21+.38),yaw,open)
    for j,leg in ipairs(a.spec.legs) do step(a,j,leg,moving,1,stride,dt) end
end

function A:pose(dt)
    self.t=self.t+dt
    if self.kind=="Strider" then strider(self,dt)
    elseif self.kind=="Caiman" then caiman(self,dt)
    elseif self.kind=="Keeper" then keeper(self,dt) end
end

-- The test and combat share the same octree path. A decal is not a physical part.
---@param scene Scene
---@param ray Ray
function A.pick(scene,ray,range)
    local oct=scene:GetComponent("Octree")
    local hit=oct:RaycastSingle(ray,RAY_TRIANGLE,range,DRAWABLE_GEOMETRY,0x200000)
    local function solid(node)
        return node and (node:HasComponent("AnimatedModel") or node.name=="Lock" or node.name:match("^Scute"))
    end
    local n=hit and hit.node
    if not n then return end
    -- Some effects have all view bits set. Their native sprite type isn't exposed to Lua.
    -- Keep pooled emitters live, filter by Node and retain the nearest engine sub-object.
    if not solid(n) then
        hit=nil
        for _,h in ipairs(oct:Raycast(ray,RAY_TRIANGLE,range,DRAWABLE_GEOMETRY,0x200000)) do
            if solid(h.node) and (not hit or h.distance<hit.distance) then hit=h end
        end
        if not hit then return end
        n=hit.node
    end
    local skin=n:GetComponent("AnimatedModel")
    if skin and hit.subObject>=0 and hit.subObject<skin.skeleton.numBones then
        return hit,skin.skeleton:GetBone(hit.subObject).name
    end
    return hit,n.name
end

-- Hip boxes cover empty space inside the bent frame. When looking into a socket,
-- repeat the engine's skeletal raycast using just the accessible service panels.
-- Restore masks before returning, including on a miss.
---@param ray Ray
---@param hit RayQueryResult
function A:service(ray,hit)
    if self.defeated or self.rider then return end
    local sk=self.mesh.skeleton
    local first=sk:GetBone(hit.subObject).name
    if first:find("^Plate") then return end
    local valid={}
    local narrow=false
    for i,part in ipairs(self.spec.plates) do
        if not self.spent[i] then
            local name=(self.unclad[i] and "Tank" or "Plate")..i
            local node=self.bone[name]
            local d=node.worldPosition-ray.origin --[[@as Vector3]]
            if node.worldDirection:DotProduct(ray.direction)< -.198 and d:DotProduct(ray.direction)>0.
                and ray:Distance(node.worldPosition)<.778*part[4] then
                valid[name]=true
                narrow=true
            end
        end
    end
    if not narrow then return end
    local old={}
    for i=0,sk.numBones-1 do
        local b=sk:GetBone(i)
        if not valid[b.name] and b.collisionMask~=0 then
            old[i]=b.collisionMask
            b.collisionMask=0
        end
    end
    local result,name=A.pick(self.node.scene,ray,hit.distance+2.83)
    for i,v in pairs(old) do sk:GetBone(i).collisionMask=v end
    if result and result.node==self.node and valid[name] then return result,name end
end

function A:check()
    local info={}
    for i,v in ipairs(self.spec.plates) do
        local bone=self.bone["Plate"..i]
        local d=bone.worldDirection
        local hit,name=A.pick(self.node.scene,Ray(bone.worldPosition+d*1.18*v[4],-d),2.61)
        info[#info+1]="plate"..i.."="..(hit and (name.."@"..hit.subObject) or "none")
    end
    for i=1,self.spec.legsN do
        local foot=self.bone["Hoof"..i]
        if foot then
            local q=foot.worldPosition
            info[#info+1]=string.format("foot%d=%.3f",i,q.y-self:floor(q)-(self.kind=="Keeper" and .267 or .202))
        end
    end
    return string.format("VH/RIG %s bones=%d decals=%s %s",self.kind,self.mesh.skeleton.numBones,
        tostring(M.atlas:IsReady()),table.concat(info," "))
end

---@param herd WildMachine[]
function A.wake(scene,land,herd)
    M.prepare()
    local root=scene:GetChild("Menagerie")
    for _,key in ipairs(species.names) do
        local body=root:GetChild(key)
        if body then herd[#herd+1]=A.new(body,key,land,#herd+1) end
    end
    local pursuer=root:GetChild("Pursuer")
    if pursuer then herd[#herd+1]=A.new(pursuer,"Strider",land,2) end
end
return A
