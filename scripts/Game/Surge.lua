-- Cascade resources are immutable. Moving emitters live under their own nodes, so a
-- shower drifts in world space and the simulation can finish when the explorer dives.
local V,Q,C=Vector3,Quaternion,Color
local Pressure=require "Game.Pressure"
local Links=require "Game.Links"
local max,min=math.max,math.min
local function mat(name) return assert(cache:GetResource("Material","Materials/"..name..".xml")) end

---@class SurgeLight
---@field bulb Light
---@field age number
---@field length number
---@field strength number

---@class SurgeDisc
---@field node Node
---@field ink Material
---@field time number
---@field radius number
---@field length number

---@class ArkSurge
---@field scene Scene
---@field storm ArkWeather
---@field effects table<string,CascadeParticleSystem>
---@field active table<string,CascadeParticleSystemInstance>
---@field flashes SurgeLight[]
---@field rings SurgeDisc[]
---@field plane Model
---@field cursor Node
---@field warn Material
---@field shoal Material
---@field trail Node
---@field tip Node
---@field send Vector3
---@field destination Vector3
---@field duration number
---@field distance number
---@field time number
---@field age number
---@field waves number
---@field births number
---@field heat number
local S={}
S.__index=S

---@param n Node
---@param model Model
---@param material Material
local function glyph(n,model,material)
    local m=n:CreateComponent("StaticModel",LOCAL)
    m.model=model
    m.material=material
    m.viewMask=1
    m.castShadows=false
    m.drawDistance=114
    return m
end

---@param scene Scene
---@param w ArkWeather
function S.new(scene,w)
    local plane=PlaneGeometry(2,2,1,1):ToModel()
    local cursor=scene:CreateChild("Fault",LOCAL)
    cursor.rotation=Q(90,V.RIGHT)
    local warn=mat("Warning")
    glyph(cursor,plane,warn)
    cursor.enabled=false
    local ray=scene:CreateChild("LightChord",LOCAL)
    local tip=scene:CreateChild("Photon",LOCAL)
    glyph(ray,CylinderGeometry(.019,.0027,1,9):ToModel(),mat("Beam"))
    glyph(tip,OctahedronGeometry(.098,1):Scale(.66,2.78,.66):ToModel(),mat("Gold"))
    ray.enabled,tip.enabled=false,false
    local self=setmetatable({
        scene=scene,storm=w,effects={},active={},flashes={},rings={},plane=plane,cursor=cursor,warn=warn,shoal=mat("Shoal"),
        trail=ray,tip=tip,send=V.ZERO,destination=V.ZERO,age=0.,duration=0.,time=0.,distance=0.,
        births=0,heat=0.,waves=0.
    },S)
    for _,name in ipairs({"Blowout","Crack","Hiss","Spray","Rush","Wash","Gills","Noctiluca","Splice","Charge","Sand",
        "Winnow","Relief","Sounding","Backwash","Scuff","Skid","Undertow","Relay"}) do
        self.effects[name]=assert(cache:GetResource("CascadeParticleSystem","Effects/"..name..".effect"),name)
    end
    return self
end

---@param p Vector3
function S:burst(key,p,scale)
    self.births=self.births+1
    return assert(CascadeParticle.SpawnEmitterAtLocation(self.scene,self.effects[key],p,Q.IDENTITY,V.ONE*scale,
        true,CASCADE_POOL_AUTO_RELEASE),key)
end

---@param p Vector3
---@param effect? string
function S:loop(key,p,enabled,effect)
    local fx=self.active[key]
    if not enabled then
        if fx then fx:Deactivate() self.active[key]=nil end
        return
    end
    -- A recall/respawn must not draw a ribbon across the intervening scenery.
    if fx and (fx.node.position-p).length>3. then
        fx:Deactivate()
        fx=nil
    end
    if fx then fx.node.position=p
    else
        self.active[key]=self:burst(effect or key,p,1)
    end
end

---@param point Vector3
function S:flash(point,hot,size,strength,duration)
    local n=self.scene:CreateChild("Ionic",LOCAL)
    n.position=point
    local l=n:CreateComponent("Light",LOCAL)
    l.lightType=LIGHT_POINT
    l.brightness=strength
    l.color=hot and C(1,.331,.046) or C(.098,.79,1.)
    l.range=size
    l.castShadows=false
    l.volumetricFogIntensity=.531
    self.flashes[#self.flashes+1]={bulb=l,age=0.,length=duration,strength=strength}
    return l
end

---@param p Vector3
function S:disc(p,color,size,duration)
    local n=self.scene:CreateChild("Aftershock",LOCAL)
    n:SetWorldTransform(p,Q(90,V.RIGHT))
    local ink=self.warn:Clone()
    ink:SetShaderParameter("impulse",Variant(1.0))
    ink:SetShaderParameter("spectrum",Variant(color))
    glyph(n,self.plane,ink)
    self.rings[#self.rings+1]={node=n,ink=ink,time=0.,radius=size,length=duration}
end

---@param pos Vector3
---@param target Vector3
function S:play(kind,pos,target,value)
    if kind=="plate" then
        self:burst("Crack",pos,.39+.39*value)
        self:flash(pos,false,7,14,.492)
    elseif kind=="tank" and pos.y<0 then
        self:burst("Crack",pos,.86)
        self:flash(pos,false,8,15,.41)
        self:disc(pos,V(.21,1.84,2.76),5.3,.49)
    elseif kind=="unfurl" then
        for side=-1,1,2 do
            local shoe=pos+V(side*2.57,-2.32,.13)
            self:burst("Splice",pos+V(side*2.36,.61,0),.92)
            self:burst("Relief",shoe,.72)
            self:flash(shoe+V.UP,true,6.4,12.61,.58)
        end
    elseif kind=="lock" or kind=="tank" then
        local seal=kind=="lock"
        self:burst("Blowout",pos,seal and 1.139 or .17+.21*value)
        local light=self:flash(pos,true,seal and 15.4 or 11,17.84,.721)
        -- The wet viaduct reflects the whole broken seal. Give its short flash
        -- a finite emitting surface. Other platforms keep their point light.
        if seal and GetPlatform()=="Windows" then
            light.punctualLight=false
            light.radius,light.softRadius=.47,.22
        end
        self:disc(pos,V(2.6,.686,.12),seal and 11.2 or 5.3*value,.543)
        if seal then self:disc(V(pos.x,12.123,pos.z),V(1.6,.617,.19),12.4,.74) end
    elseif kind=="weak" or kind=="stone" or kind=="hull" then
        self:burst("Hiss",pos,1)
    elseif kind=="release" then
        self.send,self.destination=pos,target
        self.duration,self.time=value,0.
        self.trail.enabled,self.tip.enabled=true,true
        self:flash(pos,false,2.1,3.6,.154)
    elseif kind=="splash" then
        self:burst("Spray",pos,1)
        self:burst("Sounding",pos-V.UP*1.7,1.22)
        self:disc(pos,V(.26,.67,.921),3.46,.684)
    elseif kind=="remember" and pos.y<0 then
        self:burst("Sounding",pos,1.)
        self:flash(pos,false,7.3,13.2,1.72)
    elseif kind=="filter" then self:burst("Sounding",pos,.53)
    elseif kind=="graze" then self:burst("Winnow",pos,.38)
    elseif kind=="tap" or kind=="retap" then self:burst("Skid",pos,.57)
    elseif kind=="vent" or kind=="purge" then self:burst("Relief",pos,.81)
    elseif kind=="mount" then
        self:burst("Winnow",pos,.82)
    elseif kind=="splice" or kind=="remember" then
        self:burst("Splice",pos,1)
        self:flash(pos,true,8.41,11,.72)
    elseif kind=="impact" then
        self:burst("Hiss",pos,1.69)
        self:disc(pos,V(2.94,.063,.012),value,.462)
        self:flash(pos,true,7.6,21,.28)
    elseif kind=="scan" then
        self:flash(pos,true,4,6,.496)
    end
end

---@param position Vector3
function S:warnAt(position,radius,progress)
    self.cursor.position=position
    self.cursor.scale=V.ONE*radius
    self.cursor.enabled=progress>=0
    self.warn:SetShaderParameter("ratio",Variant(max(0.,progress)))
    self.warn:SetShaderParameter("energy",Variant(.84+.12*math.sin(self.age*9.46)))
end

function S:lights(dt)
    self.age=self.age+dt
    if self.time<self.duration then
        self.time=min(self.duration,self.time+dt)
        local t=self.time/self.duration
        local tip,endPoint=self.send:Lerp(self.destination,t),self.send:Lerp(self.destination,max(0.,t-.271))
        local dir=tip-endPoint
        if dir.length>.001 then
            local rot=Q(V.UP,dir:Normalized())
            self.trail:SetWorldTransform((tip+endPoint)*.5,rot,V(1,dir.length,1))
            self.tip:SetWorldTransform(tip,rot)
        end
    elseif self.tip.enabled then self.tip.enabled,self.trail.enabled=false,false end
    for i=#self.flashes,1,-1 do
        local f=self.flashes[i]
        f.age=f.age+dt
        if f.age>=f.length then f.bulb.node:Remove() table.remove(self.flashes,i)
        else f.bulb.brightness=f.strength*(1.-f.age/f.length)^2 end
    end
    for i=#self.rings,1,-1 do
        local r=self.rings[i]
        r.time=r.time+dt
        if r.time>=r.length then r.node:Remove() table.remove(self.rings,i)
        else
            local u=r.time/r.length
            r.node.scale=V.ONE*(r.radius*(1.-(1.-u)^2))
            r.ink:SetShaderParameter("ratio",Variant(u))
            r.ink:SetShaderParameter("energy",Variant((1.-u)^2))
        end
    end
end

---@param at Vector3
---@param eye Node
---@param pose? ExpeditionPose
function S:weather(at,eye,rain,climbing,diving,pose)
    local storm=rain>.143 and eye.worldPosition.y>-.16 and at.z<103 and at.y> -1.7
    local f=eye.worldDirection
    local delta=V(f.x,0,f.z)*5.2
    self:loop("Rush",eye.worldPosition+V(-2,7.86,0)+delta,storm)
    self:loop("Wash",at+V(0,.054,0),storm and at.y>.127)
    self:loop("Sand",at+V.UP*.058,climbing and at.z< -129 and rain<.35)
    local bones=diving and pose and pose.state=="Dive" and pose.bones
    self:loop("Gills",bones and bones.Head.worldPosition or at+V(0,1.34,0),diving)
    -- Each wrist disturbs its own volume. The audio system owns the pull event.
    if bones and pose.speed>1.2 then
        local l,r=bones.HandL.worldPosition,bones.HandR.worldPosition
        self:loop("HandL",l,l.y<-.53,"Noctiluca")
        self:loop("HandR",r,r.y<-.53,"Noctiluca")
    else
        self:loop("HandL",at,false)
        self:loop("HandR",at,false)
    end
    self.shoal:SetShaderParameter("swimmer",Variant(at+V(0,.94,0)))
end

-- Sample after the pose solver so contact and exhaust do not lag behind the rig.
---@param a WildMachine
---@param at Vector3
function S:motion(a,at,dt)
    local near=not a.defeated and (a.node.worldPosition-at).length<51
    local striking=a.strike>=.14 and a.strike-dt<.14
    if a.kind=="Caiman" then
        for i=1,2 do
            local endPlate=a.bone["Paddle"..i]:LocalToWorld(V(i==1 and -2.83 or 2.83,.422,.657))
            self:loop("Fin"..i,endPlate,near and endPlate.y<-.5 and (a.speed>1. or a.strike<.82),"Undertow")
        end
        if near and striking then self:burst("Sounding",a.bone.Lantern.worldPosition,.67) end
        return
    end
    if not near then return end
    if a.kind=="Pursuer" and striking then
        local jaw=(a.bone.PinnaL:LocalToWorld(V(.088,.376,1.114))+a.bone.PinnaR:LocalToWorld(V(-.088,.376,1.114)))*.5
        self:burst("Hiss",jaw,.81)
        self:flash(jaw,true,2.24,4.2,.113)
    end
    local heavy=a.kind=="Keeper"
    if a.gait<(heavy and 1.23 or 4.86) then return end
    for i,foot in pairs(a.feet) do
        if foot.landed then
            local shoe=a.bone["Hoof"..i].worldPosition-V.UP*(heavy and .19 or .14)
            if heavy or Links.deck(shoe) then
                self:burst("Skid",shoe,heavy and 1.28 or .64)
            else
                self:burst("Scuff",shoe,.61+.38*min(1.,a.gait/14.))
            end
        end
    end
end

---@param p ArkPilot
---@param watch WildSentry
function S:update(dt,p,watch)
    self:lights(dt)
    local at=p:point()
    self:weather(at,p.orbit.camera.node,self.storm.storm,not p.riding and (p.speed>6. or p.slide>0),p.submerged and p.depth>1.01,p.pose)
    local center=watch.aimAt
    local on=watch.winding>0
    local stroke=on and (1.-watch.winding/watch.stage) or -1.
    self:warnAt(center+V.UP*.034,Pressure.radius/.95,stroke)
    self:loop("Backwash",center+V.UP*1.49,stroke>.42)
    local a=watch.animal
    local nearby=not a.defeated and (a.node.worldPosition-at).length<51
    for s=-1,1,2 do
        local arm=a.bone[s<0 and "RuffL" or "RuffR"]
        local idling=math.sin(math.rad(a.crank)+s*1.57)>.76
        if a.activity=="vent" then
            idling=a.weight>.7 and math.abs(a.progress-(s<0 and .33 or .64))<.082
        end
        self:loop("Stack"..s,arm:LocalToWorld(a.spec.funnel(s,0)),nearby and (on or idling),"Charge")
        self:loop("Bleed"..s,arm:LocalToWorld(a.spec.funnel(s,1)),nearby and a.strike<.48,"Charge")
    end
end

function S:check()
    local live=0
    for _,fx in pairs(self.active) do live=live+fx:GetNumActiveParticles() end
    return "VH/SURGE spawned="..self.births.." live="..live.." flashes="..#self.flashes
end

function S:clear()
    for key in pairs(self.active) do self:loop(key,V.ZERO,false) end
    self:lights(10.)
    self.cursor.enabled,self.trail.enabled,self.tip.enabled=false,false,false
end
return S
