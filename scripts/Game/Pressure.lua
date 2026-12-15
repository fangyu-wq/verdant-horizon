-- One wind reading at the cape, two signal sails, three discharge valves.
local V,Q=Vector3,Quaternion
local cos,min,max=math.cos,math.min,math.max
local Meadow=require "Game.Meadow"
local sites={V(-26,2.09,185),V(-36,2.09,196),V(-16,2.09,202)}
local names={"主进水阀","西舷阀","东舷阀"}
local amber,cyan=Color(1,.366,.061),Color(.094,.84,1.)
local function ease(x)
    local t=min(1,max(0,x))
    return t*t*(3.-2.*t)
end

---@class DockValve
---@field center Vector3
---@field base Node
---@field wheel Node
---@field indicator Node
---@field lamp Light
---@field opened boolean
---@field lift number
---@field badge Node|nil

---@class Pressure
---@field valves DockValve[]
---@field wakes Node[]
---@field wind number
---@field count integer
---@field pending integer
---@field lead integer
---@field last Vector3|nil
local B={}
B.__index=B
B.names=names
B.radius=4.6

---@param scene Scene
function B.new(scene)
    local self=setmetatable({wakes={},valves={},wind=0.,count=0,pending=0,lead=2},B)
    local wake=assert(cache:GetResource("XMLFile","Prefabs/Breakwind.prefab"))
    for i=1,2 do
        local n=scene:InstantiateXML(wake:GetRoot(),V.ZERO,Q.IDENTITY,LOCAL)
        local mesh=n:GetComponent("StaticModel")
        mesh.material=mesh.material:Clone()
        mesh.material:SetShaderParameter("handed",Variant(i==1 and -1. or 1.))
        n.enabled=false
        self.wakes[i]=n
    end
    return self
end

---@param g ArkSession
function B:prime(g)
    if #self.valves>0 then return end
    self.lead=g.dial.first==2 and 3 or 2
    local spec=assert(cache:GetResource("XMLFile","Prefabs/Capstan.prefab"))
    for i,center in ipairs(sites) do
        local base=g.scene:InstantiateXML(spec:GetRoot(),center,Q.IDENTITY,LOCAL)
        local wheel=base:GetChild("Handwheel")
        local indicator=wheel:GetChild("PilotLight")
        indicator.enabled=false
        -- The handwheel pivot is flush with the wet floor. Light the dial from
        -- its lens instead, including during the amber cue before it opens.
        local socket=wheel:CreateChild("LensLight",LOCAL)
        socket.position=indicator.position+V.UP*.41
        local lamp=socket:CreateComponent("Light",LOCAL)
        lamp.lightType=LIGHT_POINT
        lamp.color=amber
        lamp.range=4.75
        if GetPlatform()=="Windows" then
            lamp.punctualLight=false
            lamp.radius,lamp.softRadius=.33,.18
        end
        lamp.volumetricFogIntensity=.16
        self.valves[i]={center=center,base=base,wheel=wheel,indicator=indicator,lamp=lamp,opened=false,lift=0.}
    end
end

---@param keeper WildMachine
function B:signal(keeper,i)
    local socket=keeper.bone["Plate"..i]
    local indicator=self.valves[i].indicator:Clone(LOCAL)
    socket:AddChild(indicator)
    local scale=keeper.spec.plates[i][4]
    indicator.position=V(0,.076,.16)*scale
    indicator.rotation=Q.IDENTITY
    indicator.scale=V.ONE*(scale*.92)
    indicator.enabled=true
    return indicator
end

function B:clear()
    for _,v in ipairs(self.valves) do
        v.base:Remove()
        if v.badge then v.badge:Remove() end
    end
    for _,wake in ipairs(self.wakes) do wake.enabled=false end
    self.valves,self.last,self.pending,self.count,self.wind={},nil,0,0,0.
end

---@param g ArkSession
---@param q Vector3
function B:sample(g,q)
    local prev=self.last
    self.last=q
    if not prev or g.player.submerged or not g.player.walk.onGround or not Meadow.cover(q) then return end
    local step=math.sqrt((q.x-prev.x)^2+(q.z-prev.z)^2)
    if step>1.5 then return end
    local before=math.floor(self.wind*5)
    self.wind=min(1.,self.wind+step/4.8)
    if math.floor(self.wind*5)>before then
        g.fx:burst("Winnow",q+V.UP*.74,.93)
        if g.sound then g.sound:emit("reed",q,.39,.85+.11*before) end
    end
end

-- The first surveyed channel is upstream. Drain its side before the other.
function B:nextValve()
    if self.count==0 then return 1 end
    return self.count==1 and self.lead or 5-self.lead
end

---@param g ArkSession
function B:primeStroke(g)
    local w=g.watchers[3]
    local i=self:nextValve()
    local gap=(self.valves[i].center-g.player:point()).length
    if self.pending~=0 or gap>3.1 or g.player.submerged then return end
    self.pending=i
    g.journey.visible=0.
    w.aimAt=self.valves[i].center
    w.stage=1.32
    w.winding,w.freeze=w.stage,0.
    g:effect("windup",w.animal.node.worldPosition,V.UP,3)
    g.report("VH/PRESSURE valve="..i.." gap="..gap)
end

---@param q Vector3
function B:outside(q)
    local d=q-self.valves[self.pending].center
    return d.x*d.x+d.z*d.z>=B.radius^2
end

---@param g ArkSession
function B:discharge(g)
    local i=self.pending
    local v=self.valves[i]
    self.pending=0
    local at=v.center+V.UP*.37
    g.fx:burst("Relief",at,1.)
    g.fx:flash(at+V.UP*.8,false,8,11,.49)
    g.fx:disc(v.center+V.UP*.046,V(.17,.84,1.24),B.radius/.88,.76)
    if g.sound then
        g.sound:emit("plunge",at,1.13,.72)
        g.sound:emit("clang",at,.75,.83,.096)
    end
    self.count=self.count+1
    v.opened,v.indicator.enabled=true,true
    v.badge=self:signal(g.herd[3],i)
    v.lamp.color=cyan
    if g.sound then g.sound:emit("sounding",at,.48,.78+self.count*.17,.31) end
    g.journey:notify(names[i].."已泄压    ·    "..self.count.." / 3",2.35)
    g.report("VH/VENT valve="..i.." count="..self.count)
end

---@param g ArkSession
function B:update(g,dt)
    local j,w=g.journey,g.watchers[3]
    local pumping=self.pending~=0
    local charge=pumping and (1.-w.winding/w.stage) or 0.
    local phase=pumping and charge or j.step==3 and j.timer/1.54 or j.gust
    for i,v in ipairs(self.valves) do
        local active=self.pending==i
        local target=v.opened and 1. or active and .78*ease(charge*1.31) or 0.
        v.lift=v.lift+(target-v.lift)*(1.-math.exp(-dt*9.))
        v.wheel.position=V.UP*(v.lift*.47)
        v.wheel.rotation=Q(760*v.lift,V.UP)
        v.lamp.enabled=v.opened or i==self:nextValve()
        v.lamp.brightness=v.opened and 1.35 or active and 2.8+charge*1.76 or 1.62+.88*cos(g.age*4.37)
    end
    for i,n in ipairs(self.wakes) do
        n.enabled=phase>0 and phase<1
        if n.enabled then
            local side=i==1 and -1 or 1
            local source,dest
            if pumping then
                source=w.animal.bone.Hull:LocalToWorld(V(1.39*side,.014,2.01))
                local wheel=self.valves[self.pending].wheel
                dest=wheel.worldPosition+V.UP*1.22+w.animal.node.worldRight*(.62*side)
            else
                local sail=g.herd[1].bone[i==1 and "PinnaL" or "PinnaR"]
                local tip=sail:LocalToWorld(V(side*1.039,1.723,-.376))
                if j.step==3 then source,dest=g.hero.bones.HandR.worldPosition,tip
                else source,dest=tip,g.damage.lock:LocalToWorld(V(0,2.65,-1.24)) end
            end
            n.position=source
            local ink=n:GetComponent("StaticModel").material
            ink:SetShaderParameter("span",Variant(dest-source))
            ink:SetShaderParameter("phase",Variant(phase))
            ink:SetShaderParameter("hydraulic",Variant(pumping and 1. or 0.))
            ink:SetShaderParameter("hoist",Variant(j.gust>0 and 1. or 0.))
        end
    end
end
return B
