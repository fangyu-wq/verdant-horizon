-- An optional naturalist's route. The first pulse opens each flower. Collect pollen
-- without removing the plant. Every recovered species grows on the outbound lift.
local V,Q=Vector3,Quaternion
local sin,min,max=math.sin,math.min,math.max
local journal={
    {"眠春兰","太阳要落山了。它还以为现在是春天。"},
    {"向风葵","你看，山脊上每一朵花，都朝着那座穹顶。"},
    {"潮汐灯","海风把种子带到了这里。根在海底，花却追着月亮。"},
    {"紫星珊","每当航图的光扫过来，它也跟着亮一下。"},
    {"烬心莲","在炉火里也能开花。原来它们早就走出了方舟。"}
}
local function active(i,n)
    if i<3 then return n<=4 end
    if i==3 then return n==7 or n==8 end
    if i==4 then return n==10 end
    return n==13 or n==14
end
local function rise(phase)
    local u=max(0,min(1,phase))
    return u*u*(3.-2.*u)
end
---@class Wildflowers
---@field flower Node[]
---@field gift Node[]
---@field lamps Light[]
---@field pigment Material[]
---@field radius number[]
---@field open number[]
---@field strength number[]
---@field saved boolean[]
---@field pollinated boolean[]
---@field count integer
---@field index integer
---@field dist number
---@field name string
---@field track boolean
---@field pin integer
---@field close boolean
---@field aquatic boolean
---@field ready boolean
local H={}
H.__index=H
---@param scene Scene
function H.new(scene)
    local root=scene:GetChild("Herbarium")
    local lift=scene:GetChild("Lift",true)
    local self=setmetatable({flower={},gift={},lamps={},pigment={},radius={},open={},strength={},
        saved={},pollinated={},count=0,index=0,dist=0.,name="",track=false,pin=0,close=false,ready=false},H)
    for i=1,5 do
        local n=root:GetChild("Plant"..i):GetChild("Petals")
        self.flower[i],self.gift[i]=n,lift:GetChild("Gift"..i)
        local lamp=n:GetComponent("Light")
        self.lamps[i],self.strength[i],self.radius[i]=lamp,lamp.brightness,n.scale.x
        local sm=n:GetComponent("StaticModel")
        local dye=cache:GetResource("Material","Materials/Sepal.xml"):Clone()
        self.pigment[i]=dye
        for k=0,sm.numGeometries-1 do
            if sm:GetMaterial(k).name=="Materials/Sepal.xml" then sm:SetMaterial(k,dye) end
        end
    end
    self:clear()
    return self
end
-- The logbook reads the same field names and observations that the player heard.
---@param i integer
---@return string[]
function H:observation(i)
    local entry=assert(journal[i],"Unknown botanical plate")
    return entry
end

function H:available(i,step)
    return not self.saved[i] and active(i,step)
end

function H:clear()
    self.pin=0
    self.count,self.index,self.track,self.ready,self.close,self.aquatic=0,0,false,false,false,false
    for i=1,5 do
        self.saved[i],self.pollinated[i],self.open[i]=false,false,0.
        self.gift[i].enabled=false
        self.flower[i].scale=V(.57,1.19,.57)*self.radius[i] --[[@as Vector3]]
        self.lamps[i].brightness=self.strength[i]*.57
        self.pigment[i]:SetShaderParameter("afterglow",Variant(.0))
    end
end

---@param g ArkSession
---@param c ArkCommand
function H:attend(g,c,dt)
    local j,p,w=g.journey,g.player,g.weather
    local q=p:point()+V.UP*.94
    local pick,best=0,1e6
    if self.pin~=0 and (not self:available(self.pin,j.step) or p.riding) then self.pin,self.track=0,false end
    if c.botany and not j.up then
        self.pin=0
        self.track=not self.track
        if g.sound then g.sound:emit("ripple",nil,.227,1.46) end
    end
    for i,n in ipairs(self.flower) do
        local center=n.worldPosition
        local d=(q-center).length
        if self:available(i,j.step) and not p.riding then
            if (self.pin==0 or self.pin==i) and d<best then pick,best=i,d end
            local swim=(i==3 or i==4) and p.submerged and d<8.
            if not self.pollinated[i] and (swim or (d<19.72 and p.resonating>0 and
                    w.energy>0 and w.radius>(w.origin-center).length and (w.origin-center).length<20.)) then
                self.pollinated[i]=true
                if g.sound then g.sound:emit("spring",center,.231,1.19) end
                g.report("VH/BLOSSOM id="..i.." range="..d)
            end
        end
        if d<71. then
            local u=self.pollinated[i] and 1. or .0
            self.open[i]=self.open[i]+(u-self.open[i])*min(1.,dt*3.1)
            local s=self.open[i]
            local pulse=sin(g.age*2.51+i)*.047+.92
            n.scale=V(.57+.43*s,1.19-.19*s,.57+.43*s)*self.radius[i] --[[@as Vector3]]
            n.rotation=Q(-7+sin(g.age+i)*2.,15*i+60*s,7.+sin(g.age*1.78)*3.1)
            self.lamps[i].brightness=self.strength[i]*(self.saved[i] and .13 or (.57+s)*pulse)
            self.pigment[i]:SetShaderParameter("afterglow",Variant(self.saved[i] and .018 or (.049+s*.46)*pulse))
        end
        if j.up and self.saved[i] and not self.gift[i].enabled then
            local phase=j.step==16 and 4. or (j.timer-9.26-.614*i)*.817
            if phase>0 then
                self.gift[i].enabled=true
                if g.sound then g.sound:emit("spring",nil,.204,.73+i*.124) end
                g:effect("remember",self.gift[i].worldPosition,V.UP,i)
            end
        end
        if j.step==15 and self.gift[i].enabled then
            self.gift[i].scale=V.ONE*(.009+.398*rise((j.timer-9.26-.614*i)*.817))
        end
    end
    self.index,self.dist=pick,best
    self.name=pick~=0 and journal[pick][1] or ""
    self.aquatic=pick==3 or pick==4
    self.close=best<3.42 and not j.edge
    self.ready=self.close and self.pollinated[pick] or false
    -- Pause to look over the right shoulder only when following an awakened flower.
    -- Do not tug the player's view while crossing the meadow, steering or in combat.
    local hold=self.track and self.ready and p.speed<1.51 and not c.aim and
        c.x==0 and c.z==0 and not c.boost and not c.up and g.hp>0
    if hold then
        local d=self.flower[pick].worldPosition-q
        local ahead=Q(g.orbit.yaw,V.UP)*V.FORWARD
        hold=d:DotProduct(ahead)>.708*math.sqrt(d.x*d.x+d.z*d.z)
    end
    g.orbit.herb=hold
    if self.ready and (self.aquatic or c.use) and g.hp>0 and not p.locked then
        if not self.aquatic then c.use=false end
        self.saved[pick]=true
        if self.pin~=0 or pick>2 or (self.saved[1] and self.saved[2]) then self.pin,self.track=0,false end
        self.count=self.count+1
        g.hp=min(100.,g.hp+16.)
        local pos=self.flower[pick].worldPosition
        g:effect("remember",pos,V.UP,pick)
        j:notify(self.name,3.73,pick)
        j.subtitle=journal[pick][2]
        j.line=5.53
        g.report(string.format("VH/POLLEN id=%d count=%d t=%.2f distance=%.3f",pick,self.count,j.elapsed,best))
        self.index,self.close,self.ready=0,false,false
    elseif self.track and pick==0 then
        self.track=false
        if c.botany then
            j:notify(p.riding and "先下鞍，再追踪花谱" or self.count==5 and "五种花粉都已带回" or "附近没有未采集的花粉")
        end
    end
end
return H
