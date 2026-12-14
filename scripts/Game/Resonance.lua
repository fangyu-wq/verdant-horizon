-- The keeper cares about the temperature at two different heights in the last forest.
-- Tune the two records in either order. Pulses provide a hint, never finish the player's turn.
local V,Q=Vector3,Quaternion
local min,max,abs=math.min,math.max,math.abs
local states={{3,8},{7,4,10},{8,3,5}}
local solutions={{0,0},{2,10,1},{9,7,0}}
local letters={
    {"01    /    潮下观测站","春分，第一封信","阿蕊，你带回来的那朵花开了。","我把它的种子放进了第七层。","隔着玻璃，朝东。"},
    {"02    /    深水观测站","夏至，最后一封信","岛上的海水已经没过树冠了。","等水泵停转，带上那颗种子，","往山里走。"},
    {"07    /    种源保存协议","风的出口","保藏期    73,049 日","库中仍有 39,018 份种子。","将指令从「封存」改为「播种」。"}
}
---@class SignalDial
---@field buoy Node[]
---@field lamps Light[]
---@field received boolean[]
---@field station integer
---@field selected integer
---@field cursor integer
---@field moves integer
---@field answer integer
---@field pulses integer
---@field active boolean
---@field clock number
---@field repeatTimer number
---@field hint number
---@field error number
---@field key number
---@field elapsed number
---@field ring number
---@field value number[]
---@field target number[]
---@field angle number[]
---@field letter string[]
local D={}
D.__index=D

---@param scene Scene
function D.new(scene)
    local self=setmetatable({buoy={},lamps={},received={false,false,false},station=0,
        active=false,value={},target={},angle={},letter={},cursor=1,selected=1,answer=0,
        clock=0.,hint=0.,error=0.,repeatTimer=0.,key=0.,elapsed=0.,ring=0.,moves=0,pulses=0},D)
    for i=1,2 do
        local n=scene:GetChild("TidalSurvey"):GetChild("Bell"..i):GetChild("Resonator")
        self.buoy[i]=n
        self.lamps[i]=n:GetComponent("Light")
    end
    return self
end
---@param i integer
---@return string[]
function D:page(i)
    local entry=assert(letters[i],"Unknown archive index")
    return entry
end

function D:clear()
    self.active,self.answer,self.selected=false,0,1
    self.received={false,false,false}
    self.elapsed,self.moves,self.pulses=0.,0,0
    for i=1,2 do
        self.lamps[i].color=Color(1,.416,.102)
        self.buoy[i]:GetComponent("StaticModel").enabled=true
    end
end
---@param q Vector3
function D:nearest(q)
    local a,b=self.buoy[1].worldPosition,self.buoy[2].worldPosition
    if self.received[1] then self.selected=2
    elseif self.received[2] then self.selected=1
    elseif (q-a).length+1.5<(q-b).length then self.selected=1
    elseif (q-b).length+1.5<(q-a).length then self.selected=2 end
    return self.buoy[self.selected].worldPosition
end

function D:turn(t)
    for i=1,2 do
        local done=self.received[i]
        local n=self.buoy[i]
        local v=t*1.71+i
        n.position=V(0,.143*math.sin(v),0)
        n.rotation=Q(4.*math.sin(v*.571),(i==1 and -52 or 61)+11.16*math.sin(.83*v),8.3*math.sin(v))
        self.lamps[i].brightness=done and 11.32 or 17.3+math.sin(v*3)*2.47
    end
end
---@param g ArkSession
function D:enter(g,id)
    if self.active or self.received[id] then return end
    self.active,self.station,self.letter=true,id,letters[id]
    self.target=solutions[id]
    self.value,self.angle={},{}
    for i,k in ipairs(states[id]) do self.value[i],self.angle[i]=k,k end
    self.clock,self.cursor,self.hint,self.error,self.key,self.repeatTimer=0.,1,0.,0.,0.,.0
    g.player.physics.updateEnabled=false
    if g.sound then g.sound:emit("ripple",nil,.402,.79) end
    g.report("VH/DIAL enter="..id.." bands="..#self.target)
end
---@param g ArkSession
function D:leave(g,ok)
    local id=self.station
    self.active=false
    g.player.physics.updateEnabled=not (g.suspended or g.orbit.free)
    if ok then
        self.received[id]=true
        self.answer=id
        if id<3 then
            self.buoy[id]:GetComponent("StaticModel").enabled=false
            self.lamps[id].color=Color(.103,.873,1.)
            local w=g.watchers[2]
            w.winding,w.freeze,w.notice=0.,3.66,0.
            g.hp=min(100.,g.hp+16)
        end
        g:effect("remember",g.player:point()+V.UP,V.UP,id)
        g.report(string.format("VH/DIAL decoded=%d t=%.2f total=%.2f moves=%d hints=%d",id,self.clock,self.elapsed,self.moves,self.pulses))
    else
        g.report("VH/DIAL cancel="..id)
    end
end
function D:matched()
    local count=0
    for i,k in ipairs(self.target) do if self.value[i]%12==k then count=count+1 end end
    return count
end
function D:distance(i)
    return (self.target[i]-self.value[i]+6)%12-6
end
---@param g ArkSession
---@param c ArkCommand
function D:read(g,c,dt)
    self.clock,self.elapsed=self.clock+dt,self.elapsed+dt
    self.hint,self.error=max(0.,self.hint-dt),max(0.,self.error-dt)
    self.repeatTimer=max(0.,self.repeatTimer-dt)
    if c.menu or c.reset then self:leave(g,false) return end
    if c.scan then
        self.pulses=self.pulses+1
        self.hint=5.64
        if g.sound then g.sound:emit("ripple",nil,.323,1.24) end
    end
    local key=c.z~=0 and c.z*2 or c.x
    if key~=0 and (key~=self.key or self.repeatTimer<=0) and self.clock>.16 then
        self.moves=self.moves+1
        self.repeatTimer=key==self.key and .211 or .416
        if abs(key)>1 then
            self.cursor=(self.cursor-1-(key>0 and 1 or -1))%#self.value+1
        else
            self.value[self.cursor]=self.value[self.cursor]+key
        end
        self.error=0.
        if g.sound then
            if self:distance(self.cursor)==0 then g.sound:emit("spring",nil,.239,.89+.119*self.cursor)
            else g.sound:emit("wood",nil,.294,1.32+.114*self.cursor) end
        end
    end
    self.key=key
    for i,k in ipairs(self.value) do
        self.angle[i]=self.angle[i]+(k-self.angle[i])*(1.-math.exp(-dt*23))
    end
    if c.use and self.clock>.154 then
        if self:matched()==#self.target then self:leave(g,true)
        else
            self.error,self.hint=1.81,4.27
            for i=1,#self.value do if self:distance(i)~=0 then self.cursor=i break end end
            if g.sound then g.sound:emit("signal",nil,.16,.81) end
        end
    end
end
return D
