-- Staging for the eight takes. Real rigs, simulation and materials are kept alive
-- during each cut's pre-roll. Times here are shot-relative; triggers are integer frames.
local V,Q=Vector3,Quaternion
local sin,cos,min,max=math.sin,math.cos,math.min,math.max
local Meadow=require "Game.Meadow"
local dt=1/60
local deckY=require("Game.Links").deckY
local function smooth(a,b,x)
    local q=min(1.,max(0.,(x-a)/(b-a)))
    return q*q*(3-2*q)
end
-- Quadratic blend inside a short transition. It clears both limits even
-- through the corner, so the swimmer cannot be swept through the ramp.
local function softMax(a,b,r)
    return max(a,b)+max(0.,r-math.abs(a-b))^2/(4.*r)
end
local B={}
---@type string[]
local season={"dusk","dusk","storm","storm","dive","dive","night","dusk"}
---@param d PVDirector
function B.cut(d)
    local w=d.weather
    local i=d.shot
    d.report(string.format("VH/TAKE S%d first=%d pre=%d time=%s",i,d.start,-d.frame,season[i]))
    w:choose(season[i],true)
    w:exposure(true)
    -- Both fills follow the saddle. Their reflections sweep over the wet
    -- ceramic at grazing incidence. Give them a finite area for this orbit
    -- and restore the portrait lighting at the next cut.
    if GetPlatform()=="Windows" then
        local chase=i==3
        for _,lamp in ipairs({d.edge,d.bounce}) do
            lamp.punctualLight=not chase
            lamp.radius=chase and 1.17 or 0.
            lamp.softRadius=chase and .31 or 0.
        end
    end
    w.pulseTime=99.
    w.descent=i==1
    -- The aerial never approaches the ground more closely than 35 metres. Span
    -- the whole lagoon with four full-resolution splits until the first cut.
    w.sun.shadowCascade=i==1 and CascadeParameters(77,226,493,1073,.85)
        or CascadeParameters(17,56,156,420,.87)
    w.cloud.layerBottomAltitude=i==1 and 476. or 1100.
    w.cloud.layerHeight=i==1 and 1482. or 2550.
    w.cloud.viewSampleCountScale=i==1 and 8. or 2.5
    w.cloud.tracingMaxDistance=100000.
    w.cloud.perSampleAtmosphereTransmittance=true
    w.cloud.shadowSampleCountScale=i==1 and 6. or 1.84
    w.clouds:SetShaderParameter("inversion",Variant(i==1 and 1. or 0.))
    w.zone.ssgiIntensity=1.05
    w.zone:SetGBufferPostProcessEnabled(d.clayId,false)
    d.fracture.trails:reset()
    d.spectral:clear()
    d.relay:clear()
    d.surge:clear()
    d.hero.pitch,d.hero.yaw,d.hero.charging=0.,0.,0.
    d.hero.touching=true
    d.hero.actor.enabled=true
    d.layer=0
    if i==3 then w.wet=0. end
    if i==7 then d.network:elevate(119.) end
    if i==8 then
        d.network:reset()
        for j=1,5 do d.network.lift:GetChild("Gift"..j).enabled=false end
    end
    if i==4 and not d.fracture.opened then d.fracture:open() end
    for _,a in ipairs(d.herd) do
        a.speed,a.lean,a.nod,a.t,a.cycle=0.,0.,0.,15.,.13
        a.rider=false
        a:signal(0)
    end
    if i==3 then
        d.herd[1]:signal(-1)
        d.herd[1].rider=true
        d.herd[4]:signal(2)
    end
    for _,sim in ipairs(d.hero.sims) do sim:ResetDynamics() end
    w.capture.captureSource=i==1 and SKY_CAPTURE_SKYBOX or SKY_CAPTURE_ATMOSPHERE
    require("Game.Orchard").aerial(i==1 or i==7)
    w.capture:RequestCapture()
end

---@param d PVDirector
---@param pos Vector3
local function explorer(d,pos,yaw,pose,speed,tilt)
    local h=d.hero
    if tilt and tilt~=0. then h:stroke(pos,Q(yaw,V.UP),tilt)
    else h.actor:SetWorldTransform(pos,Q(yaw,V.UP)) end
    h:animate(dt,pose,speed,d.weather.storm)
end
---@param d PVDirector
---@param at Vector3
local function pulse(d,at)
    d.weather:ping(at)
    d.surge:play("scan",at,at,1)
    d.report(string.format("VH/CUE %d scan at=%s",d.index,at:ToString()))
end
---@param d PVDirector
---@param origin Vector3
---@param target Vector3
local function cast(d,origin,target,frames)
    local r=d.relay
    local hit=r:pick(Ray(origin,(target-origin):Normalized()))
    d.report(string.format("VH/CUE %d release %s %s id=%d impact=%d",d.index,hit.code,hit.name,hit.bone,d.index+frames))
    assert(r:send(hit,origin,1.))
    r.flight,r.travel=frames*dt,(frames+.25)*dt
    d.surge.duration=r.flight
end
---@param d PVDirector
local function reed(d,t)
    local a=d.herd[1]
    local x,z=-29.657-.311*min(t,4.48),-239.17+min(t,4.44)*1.618
    local pos=V(x,a:floor(V(x,22,z)),z)
    local active=t>=4.065 and t<5.39
    explorer(d,pos,-10.27,active and "Resonate" or "Crouch",t<4.12 and 1.635 or 0.)
    Meadow.press(0,pos+V.UP*.379,.879)
    if d.frame==276 then pulse(d,pos+V.UP*1.39) end
    if t>4.6 then d.weather.pulseTime=(t-4.6)*.252 end
    local pace=min(t,5.89)
    local point=V(-36.85+.32*pace,19.78,-217.1-.153*pace)
    point=V(point.x,a:floor(point),point.z)
    a.node:SetWorldTransform(point,Q(119.+17.*smooth(6.,8.,t),V.UP))
    a.speed=t<5.89 and .395 or 0.
    a.nod=.74*(1.-smooth(5.96,6.26,t))
    if t>5.95 then a:signal(1) end
    a:pose(dt)
end

---@param d PVDirector
local function chase(d,t)
    local a,b,h,w=d.herd[1],d.herd[4],d.hero,d.weather
    w.zone.tonemapExposure=.432
    w.fixedTime=8.6+t
    w.storm=.136+.864*smooth(.0,1.591,t)
    w.targetStorm=w.storm
    local z=-169.+13.17*t
    local x=-26.43-.68*sin(t*1.36)
    local p=V(x,a:floor(V(x,12,z)),z)
    a.node:SetWorldTransform(p,Q(-4.03*cos(t*1.36),V.UP))
    a.lean=sin(t*1.36)*.44
    a.speed=13.17
    a:pose(dt)
    local chaseX=-23.9+.53*sin(t*2.11)
    local chaseZ=z-5.12+3.55*smooth(2.88,6.717,t)-3.31*smooth(7.,9.73,t)
    b.node:SetWorldTransform(V(chaseX,b:floor(V(chaseX,12,chaseZ)),chaseZ),Q(4.83*cos(t*2.11),V.UP))
    b.speed=13.17+1.27*cos(t*1.3)
    b:pose(dt)
    local saddle=a.bone.Saddle
    local q=saddle.worldRotation
    h.actor:SetWorldTransform(saddle.worldPosition-q*V(0,.873,0),q)
    h.touching=false
    h:animate(dt,"Saddle",a.speed,w.storm)
    if d.frame==518 then
        cast(d,a.bone.Skull.worldPosition+V(.0,.23,1.38),d.fracture.lock:LocalToWorld(V(0,2.65,-.77)),13)
    end
end

---@param d PVDirector
local function dive(d,t)
    local h,w,a=d.hero,d.weather,d.herd[2]
    w.fixedTime=t+19.36
    w.zone.tonemapExposure=.346-.418*smooth(2.79,3.92,t)
    w.storm=1.-.354*smooth(3.17,5.12,t)
    w.targetStorm=w.storm
    w.targetDive=smooth(2.94,4.35,t)
    -- Lateral outflow after the breach. Bullet advects the fragments even after
    -- they hit the surf. Keep a lane clear on the deck AND in the receiving pool.
    if d.frame<0 then
        for _,piece in ipairs(d.fracture.scutes) do
            local body=piece.rigid
            local p=body.position
            local x=p.x+26.
            if p.z>-28. and p.z<19. and math.abs(x)<6.93 then
                local side=x>0. and 1. or -1.
                local push=math.max(0.,8.2-side*body.linearVelocity.x)
                body.active=true
                body:ApplyForce(V(side*push,0.,p.y>10. and 1.43 or 0.)*body.mass*3.6)
            end
        end
    end
    local jump=max(0.,t-.87)
    local brine=max(0.,t-2.927)
    local up=deckY+jump*(4.26-4.905*jump)
    if brine>0 then up=-8.357*(1.-math.exp(-1.958*brine)) end
    local z=-8.79+(t-.87)*(t<.87 and 7.35 or 5.32)+brine*.89
    local pos=V(-25.43+3.28*smooth(3.77,5.68,t)-4.83*smooth(6.,10.83,t),up,z)
    h.touching=t<.87
    explorer(d,pos,15.*smooth(3.8,5.,t)-20.*smooth(5.,8.,t),
        t<.83 and "Ground" or t<2.92 and "Leap" or "Dive",t<.91 and 7.36 or 5.47,
        48.*smooth(2.92,3.17,t)*smooth(4.61,3.24,t))
    if d.frame==176 then
        local impact=V(pos.x,0.,z)
        d.surge:play("splash",impact,V.UP,1)
        d.report(string.format("VH/CUE %d splash z=%.2f",d.index,z))
    end
    local phase=(t-5.54)*3.279
    a.node:SetWorldTransform(V(-26.151+phase,-7.62+.37*sin(2.9*t),21.26-phase*.726),Q(126.,V.UP))
    a.speed=3.83
    a.nod=smooth(4.83,5.787,t)*smooth(6.961,6.017,t)
    if d.frame==318 then a:signal(1) end
    a:pose(dt)
end
---@param d PVDirector
local function foundry(d,t)
    local w,a=d.weather,d.herd[3]
    w.fixedTime=3.367+t
    local h=d.hero
    local z=110.78+t*12.89-6.423*softMax(t-3.756,0.,.321)
    local yp=-10.18+.48*sin(t*1.639)
    -- Surface of the 43-degree conveyor incl. top face thickness, matching SeaCave.
    local floor=-6.758+.932515*(z-159.342)+.8/.73135
    yp=min(2.035,softMax(yp,floor+.501*smooth(166.4,163.2,z),1.63))
    -- Keep climbing while the last stroke travels up the conveyor. The pelvis
    -- levels out with the 180 ms FSM crossfade, then the feet take the load.
    local wade=yp>=-1.38
    local pitch=-(38.44+8.32*smooth(3.95,4.31,t))*smooth(3.068,3.55,t)*smooth(4.64,4.45,t)
    h.touching=t>=4.64
    explorer(d,V(-25.7+.71*cos(t*1.45)-3.79*smooth(5.,7.94,t),yp,z),-19.*smooth(5.,6.37,t),
        wade and "Ground" or "Dive",6.386,pitch)
    -- Metered exposure marks rather than a live histogram responding to each pass of a lamp.
    local shift=smooth(4.63,6.87,t)
    w.zone.tonemapExposure=-.247+shift*.41
    w.zone.autoExposureMinBrightness=1.19-shift*.37
    w.zone.autoExposureMaxBrightness=w.zone.autoExposureMinBrightness
    a.node:SetWorldTransform(V(-26.,2.03,203.),Q(182,V.UP))
    a.nod=.846*(1.-smooth(6.741,8.4,t))
    if d.frame==443 then a:signal(1) end
    if d.frame==503 then a:signal(2) end
    a:pose(dt)
end
---@param d PVDirector
local function furnace(d,t)
    local w,h,a=d.weather,d.hero,d.herd[3]
    w.fixedTime=3.765+t
    w.zone.tonemapExposure=.25
    local s=min(t/1.541,1.)
    local slide=1.-(1.-s)^2
    -- Settle the trailing hand before the close pass. Keep a small pull
    -- through the portrait and preserve both event frames.
    h.charging=(.92*smooth(1.296,2.115,t)+.08*smooth(2.04,2.964,t))*(1.-smooth(3.49,3.67,t))+smooth(4.87,5.69,t)*(1.-smooth(5.85,6.03,t))
    h.pitch,h.yaw=-6.32,4.81
    local stance=t<.27 and "Ground" or t<1.248 and "Slide" or t<3.5 and "Draw"
        or t<4.173 and "Release" or t<5.85 and "Draw" or t<6.19 and "Release" or "Ground"
    explorer(d,V(-26.,2.03,181.+slide*6.),0.,stance,7.921*(1.-s))
    a.node:SetWorldTransform(V(-26.,2.03,203.),Q(182,V.UP))
    a:signal(2)
    a.nod=.54*smooth(4.749,5.104,t)*smooth(5.678,5.215,t)+.87*smooth(6.28,6.91,t)*smooth(9.32,7.647,t)
    a.lean=.61*math.sin((t-6.21)*6.)*smooth(6.29,6.78,t)*smooth(8.67,7.19,t)
    a:pose(dt*(1.-.839*smooth(1.971,2.591,t)*smooth(6.4,5.87,t)))
    if d.frame==210 then cast(d,h.lens.worldPosition,a.bone.Plate1.worldPosition,75) end
    if d.frame==351 then cast(d,h.lens.worldPosition,a.bone.Tank1.worldPosition,26) end
end

---@param d PVDirector
local function night(d,t)
    local w,n=d.weather,d.network
    local clear=smooth(.31,4.134,t)
    w.storm=(1.-clear)*.717
    w.targetStorm=w.storm
    w.wet=.873-.167*clear
    w.fixedTime=3.71+t
    w.zone.tonemapExposure=-.099
    n:illuminate(t-.115,V(-.093,.181,-1.))
    n:turn(13.+t,1.)
    -- End the naturalist's route on the five species carried by the very same lift.
    -- Successive flowers answer the score at half-beat intervals (96 bpm).
    for j=1,5 do
        local plant=n.lift:GetChild("Gift"..j)
        local first=341+math.floor((j-1)*18.75+.5)
        if d.frame==first then
            plant.enabled=true
            d.surge:burst("Splice",plant.worldPosition,.268)
            d.report(string.format("VH/BLOOM plant=%d f=%d",j,d.index))
        end
        if d.frame>=first then plant.scale=V.ONE*(.009+.398*smooth(first,first+43,d.frame)) end
    end
    explorer(d,n.position+V.UP*.145,159.7,t<2.54 and "Splice" or "Ground",0.)
end

---@param d PVDirector
local function passes(d,t)
    local w,a,n=d.weather,d.herd[1],d.frame
    local layer=n<75 and 1 or n<150 and 2 or n<225 and 3 or n<300 and 4 or 5
    if d.layer~=layer then
        d.layer=layer
        w.zone:SetGBufferPostProcessEnabled(d.clayId,layer==1)
        w:choose(layer==3 and "storm" or "dusk",true)
        w.zone.ssgiIntensity=layer==4 and 2.14 or 1.05
        if layer>=4 then w.wet=.954 end
        if d.frame>=0 then d.report(string.format("VH/PASS %d frame=%d",layer,d.index)) end
    end
    w.fixedTime=3.73
    w.zone.tonemapExposure=layer==3 and .42 or -.063
    local p=V(-25.356,deckY,-105.537)
    a.node:SetWorldTransform(p,Q(121.73,V.UP))
    local regard=smooth(317.,387.,n)
    a.nod=regard*.87
    a:pose(dt)
    if regard>0 then
        local neck=a.bone.Neck
        neck.rotation=neck.rotation*Q(6.7*regard,33.7*regard,1.2*regard)
        local skull=a.bone.Skull
        skull.rotation=skull.rotation*Q(-6.4*regard,19.7*regard,5.7*regard)
    end
    explorer(d,V(-28.271,deckY,-105.871),111.37,"Ground",0.)
end

---@param d PVDirector
function B.stage(d,i,t)
    local w=d.weather
    w.fixedTime=t+4.706
    if i==1 then
        local breakaway=smooth(2.58,4.83,t)
        w.zone.tonemapExposure=-.82+.64*smooth(.68,2.91,t)
        w.clouds:SetShaderParameter("inversion",Variant(1.-breakaway))
        -- Spend the samples on the nearby opaque bank during the crossing.
        -- Even the minimum span is greater than the 12 km far plane.
        w.cloud.tracingMaxDistance=16500.+83500.*breakaway
        w.cloud.layerBottomAltitude=476.+624.*breakaway
        w.cloud.layerHeight=1482.+1068.*breakaway
        explorer(d,V(-25.,25.026,-264),0.,"Ground",0.)
    elseif i==2 then reed(d,t)
    elseif i==3 then chase(d,t)
    elseif i==4 then dive(d,t)
    elseif i==5 then foundry(d,t)
    elseif i==6 then furnace(d,t)
    elseif i==7 then night(d,t)
    elseif i==8 then passes(d,t)
    end
    if i ~= 7 then d.network:turn((d.index+180)*dt,0.) end
end

-- Local bounce follows the moving survey light and catches a rim through the spray.
-- It is restrained on land, then cuts out while the camera overtakes the swimmer.
---@param d PVDirector
local function key(d)
    local i,h,t=d.shot,d.hero,d.frame/60.
    local limb=h.actor.worldPosition
    local edge,bounce=d.edge,d.bounce
    local power=({0.,.096,.83,.797,.974,.445,.274,.678})[i] or 0.
    local deep=h.state=="Dive"
    if i==4 then power=power*smooth(8.,6.32,t) end
    if i==5 then power=power*smooth(7.01,5.59,t)*(1.+2.36*smooth(.1,1.03,t)*smooth(5.46,4.26,t)) end
    if i==6 then power=power*smooth(4.41,3.87,t) end
    edge.node.enabled=power>0.
    bounce.node.enabled=power>0.
    if power<=0. then return end
    edge.node.position=limb+V(-1.77,2.883,1.583)
    edge.color=deep and Color(.047,.842,.996) or Color(.4,.742,1.)
    edge.brightness=power*(i==3 and 24. or 15.11)
    bounce.node.position=limb+V(2.189,1.997,-1.241)
    bounce.color=deep and Color(.73,.989,1.) or Color(1.,.743,.49)
    bounce.brightness=power*(i==3 and 12.47 or 8.31)
    if i==5 then
        -- The amber marker on the swimmer's back separates the cloak from the blue ramp.
        local live=smooth(.13,.78,t)*smooth(5.25,4.23,t)
        bounce.node.position=limb+V(1.697,2.281,-1.69)
        bounce.color=Color(.832+.15*live,.881-.217*live,.996-.674*live)
        edge.node.position=limb+V(-1.56,2.27,1.307)
    elseif i==6 then
        local close=smooth(.76,1.5,t)*smooth(3.51,3.04,t)
        -- Tapered cyan edge from the flooded tunnel and the warm core in front.
        edge.node.position=limb+V(-1.43,2.399,-1.643)
        edge.brightness=power*(16.56+20.49*close)
        edge.color=Color(.189,.589,1.)
        bounce.node.position=limb+V(1.28,2.501,1.78)
        bounce.brightness=power*(10.187+8.71*close)
        bounce.color=Color(1.,.724,.501)
    elseif i==8 and d.layer==5 then
        edge.brightness=power*23.09
        bounce.node.position=limb+V(1.34,2.04,.856)
        bounce.brightness=power*15.76
    end
end

---@param d PVDirector
function B.after(d)
    local w,h=d.weather,d.hero
    if d.shot==1 then
        local altitude=d.camera.node.worldPosition.y
        local low=smooth(297.,95.,altitude)
        local far=smooth(119.,561.,altitude)
        w.zone.depthFogDensity=.422-.091*low
        w.zone.volumetricFogDensity=.000694-.000124*low
        -- Cooler distance scattering separates the warm steel ribs from the cliffs.
        w.zone.fogColor=Color(.339-.085*far,.557+.047*far,.633+.126*far)
        w.zone.volumetricFogScatteringColor=Color(.712-.137*far,.746,.835+.121*far)
    end
    if d.shot==8 and d.layer==4 then
        w.zone.volumetricFogDensity=.00461
        w.sun.volumetricFogIntensity=3.38
    elseif d.shot==8 and d.layer==5 then
        w.zone.volumetricFogDensity=.002155
        w.sun.volumetricFogIntensity=1.82
    end
    key(d)
    d.spectral:update(dt)
    local r=d.relay
    if r.pending then
        r.travel=r.travel-dt
        if r.travel<=0 then
            r:resolve(r.pending)
            d.report(string.format("VH/CUE %d impact %s stamps=%d",d.index,r.event,#d.fracture.stamps))
        end
    end
    r.cooldown=max(0.,r.cooldown-dt)
    r.age=r.age+dt
    d.fracture:update(dt,h.state=="Dive" and h.actor.worldPosition or nil)
    local e=d.surge
    e:lights(dt)
    e:weather(h.actor.worldPosition,d.camera.node,w.storm,h.speed>6.,h.state=="Dive")
    if d.frame%3==0 then Meadow.wind(w.storm) end
end
return B
