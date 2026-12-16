-- Field notes and bearings, projected from the current camera.
local P=require "Game.Interface.Pen"
local pi,sin=math.pi,math.sin
local floor,min,max,abs=math.floor,math.min,math.max,math.abs
local V=Vector3
local R={}
local function clamp(x,a,b) return min(b,max(a,x)) end

-- Reserve the compass, mission and notebook rows. Blend out the margin
-- horizontally so a moving beast doesn't jump at the edge of the title.
---@param g ArkSession
local function cleared(g,x,y,w,pad)
    local left=clamp((534-x)/80.,0.,1.)
    local center=clamp((247-abs(x-w*.5))/56.,0.,1.)
    return max(y,pad+max(213*left,(g.journey.visible>0 and 157 or 72)*center))
end

---@param camera Camera
---@param point Vector3
local function project(camera,point,w,h)
    local d=point-camera.node.worldPosition
    if d:DotProduct(camera.node.worldDirection)<.05 then
        return d:DotProduct(camera.node.worldRight)>0 and w+500 or -500,h*.5,false
    end
    local p=camera:WorldToScreenPoint(point)
    local x,y=p.x*w,p.y*h
    return x,y,x>45 and x<w-45 and y>94 and y<h-129
end

---@param g ArkSession
local function herb(v,g,w,h)
    local f=g.flowers
    if f.index==0 or g.journey.detour or g.player.aiming or g.journey.edge then return end
    local i=f.index
    local t=g.age
    local ink=P.aqua
    if f.close or g.focus.pulse>0 and f.dist<39. then
        local p=f.flower[i].worldPosition
        local x,y,inView=project(g.orbit.camera,p+V.UP*(f.close and 1.026 or .634),w,h)
        local label=f.name.."   "..string.format("%d m",max(1,floor(f.dist+.5)))
        if f.close then label=f.aquatic and "靠近自动写生" or f.ready and "E   采集花粉" or "F   唤醒花朵" end
        if not inView then return end
        x=clamp(x,78,w-78)
        y=cleared(g,x,y-22+2.8*sin(3.*t),w,49)
        P.dot(v,x,y,13,P.ocean,185)
        P.floret(v,x,y,11,ink)
        P.gleam(v,x,y,1.78,ink,1.3)
        local width=P.width(v,label,14,.35,true)+20
        P.band(v,x-width*.5,y-45,width,24,P.cove,171,5.)
        P.label(v,x,y-33,label,14,P.ice,P.mid,251,.35,true)
    end
end

---@param g ArkSession
local function beacon(v,g,w,h)
    local j=g.journey
    if j.up or (g.player.aiming and not j.edge) or g.pressure.pending~=0 or j.gust>0 then return end
    -- Keep markers clear of the moving rig during each handoff.
    if not j.edge and not j.detour and ((j.step==3 and not j.interactive and j.timer<1.54)
        or (j.step==6 and g.player.riding) or (j.step==8 and j.timer<.95)
        or (j.step==10 and j.timer<6 and g.dial:atFork(g.player:point()))
        or (j.step==14 and g.player.hold>0)) then return end
    local f=g.flowers
    local q=j.detour and f.flower[f.index].worldPosition+V.UP*.75 or j.point
    local d=j.detour and f.dist or (q-g.player:point()).length
    local touch=j.detour and f.ready or not j.detour and j.interactive
    if j.step==1 and not j.detour and not j.edge and d<7 then return end
    local station=j.step==7 and not (j.detour or j.edge)
    local choice=station and g.dial.first==0
    if choice then
        local other=3-g.dial.selected
        local bx,by,seen=project(g.orbit.camera,g.dial:target(other,g.player.root.position),w,h)
        if seen then
            bx,by=clamp(bx,65,w-65),cleared(g,bx,by-46,w,65)
            P.stamp(v,other+1,bx,by,32,.088)
            P.band(v,bx-46,by-52,92,25,P.ocean,220,5)
            P.label(v,bx,by-40,g.dial.channels[other],15,P.ice,P.mid,249,.3,true)
        end
    end
    local x,y,visible=project(g.orbit.camera,q,w,h)
    local c=j.edge and P.coral or (touch or j.detour) and P.mint or P.sun
    y=y-46
    local t=g.age
    if not visible then
        local ax,ay=w*.442,h*.333
        local dx,dy=x-w*.5,y-h*.5
        local t0=1/max(1.,abs(dx)/ax,abs(dy)/ay)
        x,y=w*.5+dx*t0,h*.5+dy*t0
        y=cleared(g,x,y,w,65)
        nvgSave(v)
        nvgTranslate(v,x,y)
        nvgRotate(v,math.atan(dy,dx))
        for i=-1,1,2 do
            P.line(v,26,9*i,35,0,P.ink,202,5)
            P.line(v,26,9*i,35,0,c,255,2.7)
        end
        nvgRestore(v)
    end
    if d<5 and j.step==4 and g.player.riding then return end
    if visible and not (j.edge or j.detour) and j.idle<6 then
        if j.step==7 and d<5 or j.step==12 and g.pressure.count>0 and d<8 then return end
        if j.step==9 and d<12 or j.step==10 and (g.dial.breath>0 or g.dial.surge>0) then return end
    end
    x=clamp(x,choice and 87 or 49,w-(choice and 87 or 49))
    if visible then
        y=cleared(g,x,y+2.5*sin(2.74*t),w,65)
        P.line(v,x,y+16,x,y+39,P.ink,175,3)
        P.line(v,x,y+16,x,y+39,c,242,1.4)
        P.kite(v,x,y+39,3.6,6,c)
    end
    P.dot(v,x,y,22,P.ink,222)
    P.arc(v,x,y,20,0,pi*2,c,248,1.7)
    local wave=(t*.71)%1
    P.arc(v,x,y,22+wave*12,0,pi*2,c,177*(1-wave)^2,1.4)
    if touch or j.button=="F" then
        P.dot(v,x,y,16,c)
        P.text(v,x,y,touch and "E" or "F",21,P.ink,P.mid,255,0,true)
    else
        if station then P.stamp(v,g.dial.selected+1,x,y,34,-.08)
        elseif j.detour then P.floret(v,x,y,15,c) else P.crest(v,x,y,27,c) end
        local dist=string.format("%d m",max(1,floor(d+.5)))
        if choice then dist=g.dial.channels[g.dial.selected].."   "..dist end
        local width=P.width(v,dist,16,.4,true)+23
        P.band(v,x-width*.5,y-56,width,27,P.ocean,228,5)
        P.line(v,x-width*.31,y-29,x+width*.31,y-29,c,225,1.5)
        P.label(v,x,y-43,dist,16,P.foam,P.mid,255,.4,true)
    end
end

---@param g ArkSession
local function sketch(v,g,w,h)
    local x,y=w*.5,h*.72
    local text,progress="让机巧留在画面中央",0.
    for i,k in ipairs(g.focus.study) do
        if k>progress and not g.focus.studied[i] then
            text,progress="写生    /    "..g.herd[i].spec.title,k
        end
    end
    P.band(v,x-126,y-21,252,42,P.ocean,173,21)
    P.bearing(v,x-100,y,13,P.amber,progress*2*pi)
    P.label(v,x+9,y,text,16,P.foam,P.mid,255,.71,true)
    P.line(v,x-105,y+20,x-105+210*progress,y+20,P.amber,255,2)
end

---@param g ArkSession
function R.draw(v,g,w,h)
    if not g.player.active or g.journey.up or g.hp<=0 then return end
    if g.arrival then
        nvgSave(v)
        nvgGlobalAlpha(v,P.ease((g.arrival.reveal-.51)/.2))
    end
    herb(v,g,w,h)
    beacon(v,g,w,h)
    if g.player.aiming then sketch(v,g,w,h) end
    if g.arrival then nvgRestore(v) end
end
return R
