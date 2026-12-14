-- Brief seed animation while the renderer first draws the views used in the
-- crossing. A shader combination dump alone cannot prepare Vulkan pipelines.
local P=require "Game.Interface.Pen"
local Book=require "Game.Journal"
local min,cos,sin,pi=math.min,math.cos,math.sin,math.pi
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
        g.report("VH/SUNRISE warmed="..i.." ready="..tostring(g.player.coast:IsCollisionReady(g.player:point())))
    end
end

-- Contours correspond to successive petals of a floating seed. A single
-- shared clock drives the pulse, the reticle and the drift of the sea motes.
local function lines(v,t,w,h)
    local count=54
    local span=w*.61
    for layer=0,12 do
        local r=layer/12
        local y=h*(.88+r*.18)
        for k=0,1 do
            nvgSave(v)
            if k==1 then nvgTranslate(v,w,0) nvgScale(v,-1,1) end
            nvgBeginPath(v)
            for i=0,count do
                local a=i/count
                local f=cos(a*7+r*.98+t*.18+k*.83)
                local x=span*a
                local level=y-h*(1.-a)*(.248+.063*f+.029*cos(13.8*a+r*2.8+t*.19))
                if i==0 then nvgMoveTo(v,x,level) else nvgLineTo(v,x,level) end
            end
            nvgStrokeColorRGBA(v,75,206,191,35-18*r)
            nvgStrokeWidth(v,.86)
            nvgStroke(v)
            nvgRestore(v)
        end
    end
    for i=1,187 do
        local u=(i*.61803399)%1
        local a=i*83.782
        local y=(i*.369-t*(.003+.017*u)+sin(a))%1
        local s=.47+(a%1.)^4*1.29
        if math.abs(u-.5)>.22 or math.abs(y-.47)>.32 then
            P.dot(v,u*w+sin(a+t*.57)*6,y*h,s,i%4==1 and P.amber or P.aqua,53+39*sin(2.*a+2.8*t))
        end
    end
end

function A:draw(v,w,h)
    local t=self.tick
    local x,y=w*.5,h*.43
    local f=min(1.,self.reveal/.71)
    local a=1.-f*f*(3.-2.*f)
    if a<=0 then return end
    nvgSave(v)
    nvgGlobalAlpha(v,a)
    P.band(v,0,0,w,h,{3,15,22},255)
    nvgBeginPath(v)
    nvgRect(v,0,0,w,h)
    nvgFillPaint(v,nvgRadialGradient(v,x,y,0,h*.78,nvgRGBA(0,102,109,116),nvgRGBA(3,22,32,0)))
    nvgFill(v)
    lines(v,t,w,h)
    nvgSave(v)
    nvgTranslate(v,x,y)
    for j=0,11 do
        local r=83+j*4.13
        local phi=(j%2==0 and 1 or -1)*t*.18+j*pi*.321
        P.arc(v,0,0,r,phi,phi+3.78,P.aqua,36-j*1.2,.66)
    end
    for i=1,72 do
        local d=i*pi/36-.37*t
        local r=i%6==0 and 90 or 94
        P.line(v,cos(d)*r,sin(d)*r,cos(d)*96,sin(d)*96,P.amber,i%6==0 and 193 or 98,.83)
    end
    for i=1,5 do
        local phi=i*2*pi/5+t*.56
        P.dot(v,119*cos(phi),119*sin(phi),1.96,P.amber,172)
    end
    P.arc(v,0,0,70,-1.56,-1.56+2*pi*min(1.,self.count/18),P.amber,224,1.63)
    P.capsule(v,0,-3,82+6*sin(t*4.31),P.amber)
    P.gleam(v,0,-1,3.7,P.aqua,1.35+.37*cos(t*5.8))
    nvgRestore(v)
    P.text(v,x+4,y+181,Book.title,38,P.foam,P.mid,255,9,true)
    P.text(v,x+4,y+228,Book.wordmark,17,P.amber,P.mid,253,7.5,true)
    if self.reveal<.31 then
        P.text(v,x+2,h-57,"39,018 份种子    /    两封信",13,P.ice,P.mid,194*(1.-self.reveal/.31),2.5)
    end
    nvgRestore(v)
end

return A
