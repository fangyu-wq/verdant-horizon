-- Shared kinetic scenery. Light propagation is evaluated from the requested time,
-- so stepping the film, replaying the finale and restarting the level give the same network.
local V,Q=Vector3,Quaternion
local max,min,sin=math.max,math.min,math.sin
local function sat(t) return max(0.,min(1.,t)) end
local function ramp(a,b,t)
    local u=sat((t-a)/(b-a))
    return u*u*(3.-2.*u)
end
local function get(n,part) return assert(n:GetChild(part,true),part) end

---@class SignalNetwork
---@field stage Node
---@field light Node[]
---@field shafts Node[]
---@field scale Vector3[]
---@field gears Node[]
---@field impellers Node[]
---@field primary Node
---@field petals Node
---@field corona Light
---@field orchard Material
---@field column Material
---@field beam Material
---@field sky Material
---@field lift Node
---@field pad RigidBody
---@field ember Light
---@field delta number
---@field count integer
---@field height number
---@field start Vector3
---@field eye Vector3
---@field aim Vector3
---@field clock number
---@field phase number
---@field network number
---@field signed boolean
---@field position Vector3
local M={}
M.__index=M

---@param scene Scene
---@param weather ArkWeather
function M.new(scene,weather)
    local stage=scene:GetChild("Chorus")
    local lift=get(scene,"Lift")
    local primary=get(stage,"Spindle")
    local petals=get(stage,"Dispersal")
    local self=setmetatable({stage=stage,light={},shafts={},scale={},gears={},impellers={},lift=lift,
        start=lift.worldPosition,pad=lift:GetComponent("RigidBody"),clock=0.,phase=0.,network=-1.,
        petals=petals,orchard=petals:GetComponent("StaticModel").material,
        corona=get(stage,"Corona"):GetComponent("Light"),primary=primary,height=0.,count=0,delta=0.,eye=V.ZERO,aim=V.ZERO,signed=false,
        column=primary:GetComponent("StaticModel").material,sky=weather.sky,
        beam=get(stage,"Ray1"):GetComponent("StaticModel").material,
        ember=get(scene,"Igniter"):GetComponent("Light"),position=lift.worldPosition},M)
    for i=1,100 do
        self.light[i]=get(stage,"Signal"..i)
        self.shafts[i]=get(stage,"Ray"..i)
        self.scale[i]=self.shafts[i].scale
    end
    local mill=get(scene,"TidalRings")
    for j=1,3 do
        self.gears[j]=get(scene,"Rotor"..j)
        self.impellers[j]=get(mill,"Impeller"..j)
    end
    local sparks=assert(cache:GetResource("CascadeParticleSystem","Effects/Pour.effect"))
    for side=-1,1,2 do
        local cup=get(scene,"Runner"..side)
        CascadeParticle.SpawnEmitterAtLocation(scene,sparks,cup.worldPosition-V.UP*.38,Q.IDENTITY,V.ONE)
    end
    return self
end

function M:turn(t,activation)
    self.clock=t
    for i,n in ipairs(self.impellers) do
        n.rotation=Q(t*(18+3*i)+11*i,V.FORWARD)
    end
    -- Index one jaw per stroke, then dwell while the cast turns inside the dies.
    local cycle=t*.46
    local index=90*(math.floor(cycle)+ramp(.1,.81,cycle%1))+activation*135
    self.gears[1].rotation=Q(index,V.UP)
    self.gears[2].rotation=Q(45-index,V.UP)
    self.gears[3].rotation=Q(t*34+activation*280,V.UP)
    self.ember.brightness=17+sin(t*2.57)*2+activation*29
    self.ember.color=Color(1.-.871*activation,.207+.63*activation,.051+.86*activation)
end

function M:elevate(y)
    self.height=y
    for s=-1,1,2 do self.lift:GetChild("Skywell"..s):GetComponent("Light").brightness=ramp(3.,38.,y)*4.38 end
    self.position=self.start+V(0,y,0)
    self.pad:SetTransform(self.position,Q.IDENTITY)
    self.lift.worldPosition=self.position
end

function M:illuminate(t,axis)
    self.network=t
    if axis then
        self.sky:SetShaderParameter("moon_axis",Variant(axis))
        self.signed=true
    elseif not self.signed then
        self.sky:SetShaderParameter("moon_axis",Variant(V(-.138,.193,-1.)))
        self.signed=true
    end
    local count=math.floor(100*ramp(0.,4.37,t))
    if count~=self.count then
        for i=min(count,self.count)+1,max(count,self.count) do
            self.light[i].enabled=i<=count
            self.shafts[i].enabled=i<=count
        end
        self.count=count
    end
    self.petals.enabled=t>=.07
    self.corona.node.enabled=t>=0
    if t>=0 then self.corona.brightness=ramp(-.05,.87,t)*(98.26+9.12*sin(t*4.36)+58.16*(1.-ramp(.82,2.76,t))) end
    if t>=0 then
        self.orchard:SetShaderParameter("elapsed",Variant(t))
        self.primary.enabled=true
        self.primary.scale=V(12.4+sin(t*1.41)*1.36,98.+1791*ramp(0.,2.12,t),13.58)
        self.column:SetShaderParameter("amplitude",Variant(1.62*ramp(-.05,.88,t)))
        self.column:SetShaderParameter("elapsed",Variant(t))
        self.beam:SetShaderParameter("elapsed",Variant(t))
        for i=1,count do
            local u=ramp(i-1,i+9,t>4.37 and count+9 or count)
            local s=self.scale[i]
            self.shafts[i].scale=V(s.x,s.y*(.074+u*.926),s.z)
        end
    else self.primary.enabled=false end
end

function M:reset()
    self:illuminate(-1,V(.085,.257,1.))
    self.signed=false
    self:elevate(0)
    self:turn(0.,0.)
end

function M:check()
    local lit=0
    for i,n in ipairs(self.light) do
        if n.enabled and n:GetComponent("Light").enabled and self.shafts[i].enabled then lit=lit+1 end
    end
    return string.format("VH/CHOIR t=%.2f height=%.2f signals=%d spindle=%s",self.network,
        self.position.y,lit,tostring(self.primary.enabled)).." dispersal="..tostring(self.petals.enabled).." corona="..tostring(self.corona.node.enabled)
end
return M
