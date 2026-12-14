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
        orientation=n.worldRotation,mesh=mesh,bone=bones,t=0.0,speed=0.0,cycle=0.0,rider=false,
        light=partMaterial(mesh,"Oculus"),alert=0.0,wear=0.0,defeated=false,slot=slot or 1,
        unclad={},spent={},lean=0.0,nod=0.0,damage=0.0},A)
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

---@param animal WildMachine
local function step(animal,i,leg,motion,pace)
    local hip,knee,hoof=animal.bone["Hip"..i],animal.bone["Knee"..i],animal.bone["Hoof"..i]
    local base=animal.node
    local p=(leg.phase+animal.cycle)%1
    local fore=leg.fore
    local pole=V(.09*leg.s,0,fore and 1 or -1)
    local contact=animal.kind=="Keeper" and .267 or .202
    local u=leg.upper --[[@as Vector3]]
    local v=leg.lower --[[@as Vector3]]
    local span=motion*(animal.kind=="Keeper" and .71 or (.354+.218*pace))
    local foot=animal.spec.root+leg.hip+u+v --[[@as Vector3]]
    local touchdown=base:LocalToWorld(foot+V(0,0,span*cos(p*pi*2)))
    local lift=motion*(.271+.09*pace)*max(0,-sin(p*pi*2))^1.47
    local h=animal:floor(touchdown)
    local target=V(touchdown.x,h+contact+lift,touchdown.z)
    if animal.kind=="Keeper" then pole=V(leg.s*.74,1,leg.tier*.1) end
    local aim=hip.parent:WorldToLocal(target)-hip.position --[[@as Vector3]]
    local a,b=solve(u,v,aim,pole)
    hip.rotation=a
    knee.rotation=b
    hoof.worldRotation=base.worldRotation*Q(motion*22*sin(p*pi*2),0,0)
end

local function strider(a,dt)
    local t,b=a.t,a.bone
    local root=a.node.worldPosition --[[@as Vector3]]
    local s=min(1,abs(a.speed)/3.5)
    local pace=min(abs(a.speed)/11,1)
    a.cycle=(a.cycle+dt*a.speed/(1.88+1.72*pace))%1
    local beat=sin(a.cycle*4*pi)
    local forward=a.node.worldDirection
    local tilt=math.atan(a:floor(root-forward*.71)-a:floor(root+forward*.71),1.42)
    local pitch=min(18,max(-18,57.296*tilt))
    b.Hull.position=a.spec.root+V(sin(t*1.98)*.017,-.082-.071*s+s*beat*.058+cos(3.23*t)*.011,0)
    b.Hull.rotation=Q(pitch+sin(a.cycle*2*pi)*s*4,1.73*sin(t),-a.lean*9)
    b.Neck.rotation=Q(2.83*sin(t*1.65)+pace*23+beat*6*s,7*sin(t*.9),2*cos(t*.74))
    b.Skull.rotation=Q(2.95*cos(t*1.1)-pace*19+5.7*a.nod,10.1*sin(.77*t),2.37*sin(t*1.32))
    local flick=sin(t*6.9)*max(0,cos(t*1.63))^7
    b.PinnaL.rotation=Q(6*flick,-24*flick,0)
    b.PinnaR.rotation=Q(-23*flick,4*flick,0)
    b.Tail.rotation=Q(-pace*48-6*sin(t*.87),23*sin(t*1.5),0)
    for j,leg in ipairs(a.spec.legs) do step(a,j,leg,s,pace) end
    if root.z< -120 then Meadow.press(a.slot,root+V(0,.281,0),1.176) end
end

local function caiman(a)
    local t,b=a.t,a.bone
    local w=t*(1.84+.32*abs(a.speed))
    b.Hull.position=V(0,.197*sin(w*.63),0)
    b.Hull.rotation=Q(2.11*sin(w*.63+.31),3.93*cos(w),4.39*cos(w*.529))
    b.Skull.rotation=Q(5.2+2.34*cos(w),7.1*sin(t*.964),-.63)
    b.Jaw.rotation=Q(4.78+2.98*sin(t*1.52)+a.nod*22,0,0)
    b.Waist.rotation=Q(1.4,12.6*sin(w-.52),0)
    b.Lantern.rotation=Q(12.2+9.3*cos(w*.913),32.46*sin(t*1.236),0)
    if a.beam then Beam.update(a.beam) end
    for i=1,5 do b["Caudal"..i].rotation=Q(.72,12.6*sin(w-i*.61),.34) end
    for i=1,4 do
        local s=i%2==1 and -1 or 1
        b["Fin"..i].rotation=Q(8.1*cos(w*s+i),s*18*sin(w+i),s*13*sin(w+i+.62))
        b["Paddle"..i].rotation=Q(-7+19.65*sin(w+i*.871),s*12*cos(w+i*.861),s*12*sin(t))
    end
end

local function keeper(a,dt)
    local t,b=a.t,a.bone
    local moving=min(1,abs(a.speed)*.51)
    local wake=min(1,a.alert*.5)
    a.cycle=(a.cycle+dt*a.speed/3.76)%1
    local beat=cos(a.cycle*4*pi)
    b.Hull.position=a.spec.root+V(.094*sin(t*2.14),.071*cos(t*2.31)+beat*moving*.104-a.nod*.52,0)
    b.Hull.rotation=Q(-2.195*cos(t*1.731)+a.nod*19,4.71*sin(t*1.28),a.lean*6.4)
    b.Mantle.rotation=Q(-6.53+sin(t)*3.4+7*math.max(0,wake),0,3*sin(t*1.76))
    b.Skull.rotation=Q(8.1+2.8*sin(t*2.66),12.9*sin(t*.71),t*20)
    b.RuffL.rotation=Q(4.1*sin(t*1.21),-4,-13+wake*23+3*cos(t*1.91))
    b.RuffR.rotation=Q(4.1*sin(t*1.21),4,13-wake*23-3*cos(t*1.91))
    for j,leg in ipairs(a.spec.legs) do step(a,j,leg,moving,1) end
end

function A:pose(dt)
    self.t=self.t+dt
    if self.kind=="Strider" then strider(self,dt)
    elseif self.kind=="Caiman" then caiman(self)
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
