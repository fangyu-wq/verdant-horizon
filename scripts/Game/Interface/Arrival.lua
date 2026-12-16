-- Animated title while the renderer first draws the views used in the
-- crossing. A shader combination dump alone cannot prepare Vulkan pipelines.
local P=require "Game.Interface.Pen"
local Book=require "Game.Journal"
local min=math.min
local V=Vector3
---@class Arrival
---@field position Vector3
---@field rotation Quaternion
---@field count integer
---@field reveal number
---@field tick number
---@field spark Light|nil
---@field ready boolean
local A={}
A.__index=A

---@param g ArkSession
function A.new(g)
    local camera=g.orbit.camera.node
    return setmetatable({position=camera.worldPosition,rotation=camera.worldRotation,count=0,
        reveal=0.,tick=0.,ready=false},A)
end

---@param g ArkSession
function A:step(g,dt)
    self.count=self.count+1
    self.tick=self.tick+min(.056,dt)
    local i=self.count
    local w,c=g.weather,g.orbit.camera.node
    if i==2 then
        -- A short-lived local point covers the two cluster variants used by
        -- Focus and the flooded causeway before a spotlight is in view.
        self.spark=g.fx:flash(g.player:point()+V(0,2,1),false,6.2,2.1,.08)
    elseif i==3 and self.spark then
        self.spark.castShadows=true
    elseif i==4 then
        g.fx:lights(.12)
        self.spark=nil
        c.worldPosition=V(-26,14.3,-71.)
        c:LookAt(V(-26,16,1))
        w:ping(V(-26,12,-59))
        g.fx:weather(V(-26,12,-66),c,1.,false,false)
    elseif i==6 then
        c.worldPosition=V(-31,2.14,1)
        c:LookAt(V(-14,2.3,37))
    elseif i==8 then
        c.worldPosition=V(-30,-7,23)
        c:LookAt(V(-23,-8,58))
        g.fx:weather(V(-30,-7,23),c,0.,false,true)
    elseif i==11 then
        c.worldPosition=V(-26,3.8,171.56)
        c:LookAt(V(-26,6,194))
    elseif i==14 then
        c:SetWorldTransform(self.position,self.rotation)
        w.pulseTime=99.
        g.fx:weather(g.player:point(),c,0.,false,false)
    end
    if i>=2 and i<14 then w.zone:SetGBufferPostProcessEnabled(w.wetId,w.rainFX) end
    if i>=18 then
        self.ready=true
        if g.sound then g.sound:emit("spring",nil,.245,.92) end
        g.report("VH/SUNRISE warmed="..i.." ready="..tostring(g.player.coast:IsCollisionReady(g.player:point())))
    end
end

function A:draw(v,w,h)
    local t=self.tick
    local x,y=w*.246,h*.46
    local f=min(1.,self.reveal/.71)
    local a=1.-f*f*(3.-2.*f)
    if a<=0 then return end
    nvgSave(v)
    nvgGlobalAlpha(v,a)
    local span=math.max(w,min(h*16/9,w*1.21))*(1+.036*P.ease(t*.64))
    local height=span*9/16
    local top=(h-height)*.38
    P.band(v,0,0,w,h,P.oil)
    P.painting(v,"Lamplight.jpg",(w-span)*.89,top,span)
    if top>0 then
        P.fade(v,0,top,w,64,P.oil,255,0,true)
        P.fade(v,0,top+height-84,w,84,P.oil,0,255,true)
    end
    P.fade(v,0,0,w*.52,h,P.oil,116,0)
    P.motes(v,w,h,t)
    local k=P.ease(t*3.)
    local size=min(574,w*.391)
    P.rose(v,x,y-131,106)
    P.print(v,"WakeTitle.png",x-size*.5,y-size*.1125+10*(1-k),size,size*.225,.5+.5*k)
    P.title(v,x+6,y+96,Book.wordmark,23,P.sand,P.mid,12,255*k)
    for sign=-1,1,2 do
        P.line(v,x+sign*129,y+97,x+sign*(129+96*k),y+97,P.gold,162)
        P.kite(v,x+sign*129,y+97,7,2,P.amber)
    end
    local progress=min(1,self.count/18)
    P.fade(v,0,h-175,w,175,P.oil,0,209,true)
    P.label(v,x,h-105,"春汛之夜，海峡最后一盏灯熄灭了。",18,P.paper,P.mid,241,1.7)
    P.line(v,x-171,h-74,x+171,h-74,P.sand,84)
    local endX=x-171+342*progress
    P.line(v,x-171,h-74,endX,h-74,P.amber,245,1.4)
    P.kite(v,endX,h-74,7,3,P.sand)
    P.gleam(v,endX,h-74,2.43,P.amber,1.53)
    nvgRestore(v)
end

return A
