-- The bells listen to the swimmer in world space. Their shells are solid; all
-- three listening posts on the east side sit along the silver shoal, not inside it.
local V,Q=Vector3,Quaternion
local min,max,abs,sin=math.min,math.max,math.abs,math.sin
local letters={
    {"01    /    潮下观测站","春分，第一封信","涅里斯，西边的雾浓了。","你父亲的船每次进港，","都会隔着雾鸣三声短笛。"},
    {"02    /    深水观测站","大潮，最后一班岗","海水已经漫过灯室。","我把灯芯封在旧航图前，","退潮后，从暗河送进山里。"},
    {"03    /    泵站值班簿","守灯人交接","镇渊的三盏灯亮起时，","你就接过了我的班。","听见短笛，记得回灯。"}
}
-- The sixth ribbon in Habitat.silversides, stretched along its long axis.
local bank=V(-14,-5.15,32)
local across=V(math.cos(.58),0,math.sin(.58))
local fans={V(-34.81,-17.94,19.19),V(-26.59,-16.18,23.12),V(-17.44,-15.76,22.03)}
local function ease(v)
    local u=min(1.,max(0.,v))
    return u*u*(3.-2.*u)
end

---@class SignalDial
---@field buoy Node[]
---@field lamps Light[]
---@field ribs Light[]
---@field west Vector3
---@field received boolean[]
---@field first integer
---@field selected integer
---@field lit integer
---@field pause number
---@field lift number
---@field passage string
---@field notes boolean[]
---@field supported boolean
---@field fast boolean
local D={}
D.__index=D
D.channels={"西站借泡","东站借光"}

---@param scene Scene
function D.new(scene)
    local self=setmetatable({buoy={},lamps={},ribs={}},D)
    for i=1,2 do
        local n=scene:GetChild("TidalSurvey"):GetChild("Bell"..i):GetChild("Resonator")
        self.buoy[i]=n
        self.lamps[i]=n:GetComponent("Light")
    end
    self.west=self.buoy[1].parent.worldPosition+V(3.9,-.32,-.72)
    -- Use the three copper pickup locations on the baked caisson.
    for i=1,3 do
        local socket=self.buoy[2].parent:CreateChild("Echo"..i,LOCAL)
        socket.position=Q(120*(i-1),V.UP)*V(1.93,.82,.21)
        local lamp=socket:CreateComponent("Light",LOCAL)
        lamp.lightType=LIGHT_POINT
        lamp.range,lamp.brightness=2.8,4.7
        lamp.color=Color(.075,.81,1.)
        self.ribs[i]=lamp
    end
    self:clear()
    return self
end

function D:page(i)
    return assert(letters[i],"Unknown archive index")
end

-- A recovery interrupts motion, never a letter, impression or lit rib.
function D:release()
    self.pause,self.lift,self.supported,self.fast=0.,0.,false,false
end

function D:clear()
    self:release()
    self.selected,self.first,self.lit=1,0,0
    self.passage,self.notes="",{}
    self.received={false,false,false}
    for _,lamp in ipairs(self.ribs) do lamp.enabled=false end
    for i=1,2 do
        self.lamps[i].color=Color(1,.416,.102)
        self.buoy[i]:GetComponent("StaticModel").enabled=true
    end
end

---@param q Vector3
function D:target(i,q)
    if i==1 then return self.west end
    local nearest,gap=bank,math.huge
    for k,lamp in ipairs(self.ribs) do
        if not lamp.enabled then
            local point=bank+across*((k-2)*2.18)
            local d=(point-q).lengthSquared
            if d<gap then nearest,gap=point,d end
        end
    end
    return nearest
end

---@param q Vector3
function D:nearest(q)
    local east=self:target(2,q)
    local diff=(q-self.west).length-(q-east).length
    if self.first~=0 then self.selected=3-self.first
    elseif diff< -1.5 then self.selected=1
    elseif diff>1.5 then self.selected=2 end
    return self.selected==1 and self.west or east
end

function D:turn(t)
    for i,n in ipairs(self.buoy) do
        local v=t*1.71+i
        local reach=i==1 and ease(self.lift/.82) or 0.
        n.position=V(reach*.95,.143*sin(v)+reach*.83,reach*.17)
        n.rotation=Q(4.*sin(v*.571),(i==1 and -52 or 61)+11.16*sin(.83*v),8.3*sin(v)-reach*24)
        self.lamps[i].brightness=self.received[i] and 11.32 or 17.3+sin(v*3)*2.47+reach*7
    end
end

---@param g ArkSession
function D:deliver(g,i)
    self.received[i]=true
    if self.first==0 then self.first=i end
    self.buoy[i]:GetComponent("StaticModel").enabled=false
    self.lamps[i].color=Color(.103,.873,1.)
    g:effect("remember",self.buoy[i].worldPosition,V.UP,i)
    if g.sound then
        if i==1 then g.sound:whistle() else g.sound:emit("sounding",nil,.42,1.19) end
    end
    g.report(string.format("VH/CURRENT delivered=%d first=%d passage=%s",i,self.first,self.passage))
    return i
end

---@param g ArkSession
---@param q Vector3
function D:listen(g,q,still,stroke,dt)
    if not self.received[1] then
        if self.lift>0 then
            self.lift=self.lift+dt
            if self.lift>=.82 then return self:deliver(g,1) end
        else
            self.pause=still and self:byBell(q) and self.pause+dt or 0.
            if self.pause>=.66 then
                self.lift=.001
                g.fx:burst("Sounding",self.west-V.UP,.92)
                if g.sound then g.sound:emit("stroke",self.west,.49,.86) end
            end
        end
    end
    if stroke and not self.received[2] then
        local gap=q-bank
        local along=gap:DotProduct(across)
        local side=gap-across*along
        if abs(along)<4.4 and side.length<3.45 then
            local index=along< -1.08 and 1 or along>1.08 and 3 or 2
            local lamp=self.ribs[index]
            if not lamp.enabled then
                lamp.enabled=true
                self.lit=self.lit+1
                g.fx:flash(bank+across*((index-2)*2.18),false,3.4,6,.53)
                g.fx:flash(lamp.node.worldPosition,false,4.6,12,.74)
                if g.sound then g.sound:emit("spring",nil,.35,.78+.17*index) end
                g.report("VH/RIB index="..index.." lit="..self.lit)
                if self.lit==3 then return self:deliver(g,2) end
            end
        end
    end
end

---@param q Vector3
function D:byBell(q)
    return (q-self.west).length<4.38 or (q-self.buoy[1].parent.worldPosition).length<4.95
end

---@param q Vector3
---@param outlet Vector3
function D:byOutlet(q,outlet)
    return q.z>outlet.z+3.5 and q.z<166 and abs(q.x-outlet.x)<5.
end

---@param g ArkSession
---@param q Vector3
function D:crossing(g,q)
    local upper=q.y> -9.1
    if self.passage=="" and abs(q.x+27)<4.8 then
        self.passage=upper and "鳐翼纹" or "潮泡纹"
        g.report("VH/PASSAGE "..self.passage)
    end
    if upper then return 1.52 end
    for i,at in ipairs(fans) do
        if abs(q.x-at.x)<2.47 and abs(q.z-at.z)<8.2 then
            if not self.notes[i] then
                self.notes[i]=true
                g.fx:burst("Sounding",at,1.17)
                g.fx:flash(at,false,7.,17.,1.47)
                if g.sound then g.sound:emit("sounding",nil,.43,({.81,1.0125,1.215})[i]) end
                g.report("VH/REEF note="..i)
            end
        else self.notes[i]=false end
    end
    return 1.
end

-- No steering override. A current amplifies a stroke, never idle drift, and
-- the exit updraft releases on descent or backtracking.
---@param g ArkSession
---@param c ArkCommand
function D:swim(g,c,dt)
    local p,n=g.player,g.journey.step
    p.tow,p.updraft=1.,false
    self.fast=false
    if not p.submerged or g.hp<=0 then return end
    local q=p.root.position
    local stroke=c.x~=0 or c.z~=0
    local still=not stroke and not c.up and not c.boost
    if n==7 then
        if self.first~=0 and q.x> -38 and q.x< -14.8 and q.z>12 and q.z<34 and q.y< -3. then
            p.tow=self:crossing(g,q)
            self.fast=p.tow>1.
        end
        return self:listen(g,q,still,stroke,dt)
    elseif n==11 then
        local wheels=g.network.impellers
        local inlet,split,outlet=wheels[1].worldPosition,wheels[2].worldPosition,wheels[3].worldPosition
        if q.z>inlet.z-2 and q.z<outlet.z+2 and (q.x-split.x)^2+(q.y-split.y)^2<3.15^2 then
            self.fast=q.z<split.z-6 or q.y>split.y+.15
            p.tow=self.fast and 1.64 or 1.
        end
        if self:byOutlet(q,outlet) and not c.boost then
            self.pause=still and self.pause+dt or 0.
            if self.pause>.62 and not self.supported and p.depth>1.6 then
                self.supported=true
                g.fx:burst("Sounding",q-V.UP,1.4)
                if g.sound then g.sound:emit("sounding",q,.54,1.28) end
                g.report("VH/UPDRAFT at="..q:ToString())
            end
            p.updraft=self.supported
        else self.pause,self.supported=0.,false end
    end
end
return D
