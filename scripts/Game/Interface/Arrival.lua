-- Animated title while the renderer first draws the views used in the
-- crossing. A shader combination dump alone cannot prepare Vulkan pipelines.
local P=require "Game.Interface.Pen"
local Book=require "Game.Journal"
local min,cos,sin=math.min,math.cos,math.sin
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
    local x,y=w*.253,h*.414
    local f=min(1.,self.reveal/.71)
    local a=1.-f*f*(3.-2.*f)
    if a<=0 then return end
    nvgSave(v)
    nvgGlobalAlpha(v,a)
    local span=math.max(w,h*16/9)*(1+.041*P.ease(t*.53))
    P.print(v,"Estuary.jpg",(w-span)*.54,(h-span*9/16)*.48,span,span*9/16)
    for i=1,90 do
        local depth=(i*.71)%1
        local px=((i*.61803+t*.008*depth)%1)*w
        local py=((i*.3824+cos(i*31)-t*(.011+.038*depth))%1)*h
        P.dot(v,px,py,.6+depth^4*2.1,P.sand,100+86*sin(i*2.9+3*t))
    end
    local k=P.ease(t*2.8)
    local cy=y-120
    P.seal(v,x,cy,36)
    for i=0,31 do
        local u=i*math.pi/16
        local r=i%4==0 and 55 or 47
        P.line(v,x+42*cos(u),cy+42*sin(u),x+r*cos(u),cy+r*sin(u),P.amber,206*k,1.6)
    end
    for i=-1,1,2 do
        P.line(v,x+54*i,cy,x+(54+122*k)*i,cy,P.amber,173)
        P.kite(v,x+69*i,cy,9,3,P.amber)
        P.kite(v,x+(54+122*k)*i,cy,3,5,P.amber)
    end
    P.title(v,x+7,y+4+13*(1-k),Book.title,94,P.earth,P.mid,14+10*(1-k),255*k)
    P.title(v,x+7,y+13*(1-k),Book.title,94,P.foam,P.mid,14+10*(1-k),255*k)
    P.title(v,x+5,y+82,Book.wordmark,23,P.amber,P.mid,11,255*k)
    local boatX=(w-span)*.54+span*(.55+.03*k)
    local boatY=(h-span*9/16)*.48+span*.383+2*sin(t*3)
    nvgSave(v)
    nvgTranslate(v,boatX,boatY)
    nvgScale(v,span/1510,span/1510)
    for i=1,12 do
        local u=sin(i*48+t*2.1)
        P.line(v,-27+14*u,i*3,12+16*u,i*3,i%3==0 and P.sun or P.wax,183-i*11,2)
    end
    P.line(v,0,-94,0,-5,P.sand,230,1.4)
    for sign=-1,1,2 do
        nvgBeginPath(v)
        nvgMoveTo(v,sign*3,sign==1 and -88 or -72)
        nvgBezierTo(v,sign*24,-59,sign*39,-41,sign*43,-17)
        nvgLineTo(v,sign*3,-12)
        nvgFillColorRGBA(v,239,67,40,255)
        nvgFill(v)
        P.line(v,sign*3,-33,sign*33,-37,P.sand,245,6)
    end
    P.line(v,-39,-5,39,-5,P.ink,255,9)
    P.line(v,-47,-10,46,-10,P.sun,255,2)
    P.gleam(v,0,-94,2.1,P.amber,2.)
    nvgRestore(v)
    local progress=min(1,self.count/18)
    P.fade(v,0,h-145,w,145,P.ink,0,191,true)
    P.text(v,w*.5,h-79,"春汛之夜，海峡最后一盏灯熄灭了。",16,P.foam,P.mid,238,1.64)
    P.line(v,w*.5-168,h-47,w*.5+168,h-47,P.sand,84)
    local endX=w*.5-168+336*progress
    P.line(v,w*.5-168,h-47,endX,h-47,P.amber,245,1.4)
    P.kite(v,endX,h-47,6,4,P.sand)
    nvgRestore(v)
end

return A
