-- In-world objective, awareness and focus marks projected from the current camera.
local P=require "Game.Interface.Pen"
local Book=require "Game.Journal"
local pi,sin,cos=math.pi,math.sin,math.cos
local floor,min,max,abs=math.floor,math.min,math.max,math.abs
local V=Vector3
local R={}
local function clamp(x,a,b) return min(b,max(a,x)) end

-- Reserve the compass, mission and notebook rows. Blend out the margin
-- horizontally so a moving beast doesn't jump at the edge of the title.
---@param g ArkSession
local function cleared(g,x,y,w,pad)
    local left=clamp((492-x)/80.,0.,1.)
    local center=clamp((247-abs(x-w*.5))/56.,0.,1.)
    return max(y,pad+max(196*left,(g.journey.visible>0 and 148 or 72)*center))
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
        if f.close then label=f.ready and "E   采集花粉" or "F   唤醒花朵" end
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
    if j.up or (g.player.aiming and not j.edge) or j.step==12 then return end
    local f=g.flowers
    local q=j.detour and f.flower[f.index].worldPosition+V.UP*.75 or j.point
    local d=j.detour and f.dist or (q-g.player:point()).length
    local touch=j.detour and f.ready or not j.detour and j.interactive
    if j.step==1 and not j.detour and not j.edge and (j.button=="C" or j.button=="") then return end
    local x,y,visible=project(g.orbit.camera,q,w,h)
    local c=j.edge and P.coral or (touch or j.detour) and P.aqua or P.amber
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
    if visible then
        y=cleared(g,x,y+2.5*sin(2.74*t),w,65)
        P.line(v,x,y+16,x,y+39,P.ink,175,3)
        P.line(v,x,y+16,x,y+39,c,242,1.4)
        P.kite(v,x,y+39,3.6,6,c)
    end
    P.dot(v,x,y,19,P.ocean,222)
    P.arc(v,x,y,17,0,pi*2,c,235,1.45)
    local saddle=not j.edge and not j.detour and j.step>=2 and j.step<=4 and not g.player.riding
    if saddle and visible and g.focus.pulse>0 and g.focus.study[1]>0 and not g.focus.studied[1] then
        P.arc(v,x,y,22,0,pi*2,P.ocean,221,4)
        P.arc(v,x,y,22,-pi*.5,pi*(2*g.focus.study[1]-.5),P.aqua,255,2.6)
    else
        local wave=(t*.71)%1
        P.arc(v,x,y,19+wave*11,0,pi*2,c,153*(1-wave)^2,1.4)
    end
    if touch then
        P.label(v,x,y,"E",19,c,P.mid,255,0,true)
    else
        if j.detour then P.floret(v,x,y,13,c) else P.crest(v,x,y,23,c) end
        local dist=string.format("%d m",max(1,floor(d+.5)))
        local width=P.width(v,dist,16,.4,true)+19
        P.band(v,x-width*.5,y-51,width,25,P.ocean,202,3)
        P.label(v,x,y-39,dist,16,P.foam,P.mid,255,.4,true)
    end
    return saddle
end

---@param g ArkSession
local function signals(v,g,w,h,saddle)
    local camera=g.orbit.camera
    local p=g.player:point()
    local t=g.age
    for _,watch in ipairs(g.watchers) do
        local a=watch.animal
        local q=a.node.worldPosition
        if not (saddle and watch.id==1) and not a.rider and not a.defeated and (p-q).length<51 then
            local d=a.alert
            local marked=watch.mark>0 and g.weather.scanFX
            local c=d==2 and P.coral or d==1 and P.amber or P.aqua
            local top=q+V(0,a.kind=="Keeper" and 5.69 or a.kind=="Strider" and 3.07 or a.spec.height,0)
            local x,y,visible=project(camera,top,w,h)
            local reading=visible and marked and watch.id<=3 and g.focus.pulse>0 and not g.focus.studied[watch.id]
            if visible then
                x=clamp(x,81,w-81)
                y=cleared(g,x,y,w,reading and 69 or 38)
            end
            if reading then
                local n=g.focus.study[watch.id]
                local oy=y-54
                P.arc(v,x,oy,9.,-1.57,4.71,P.ocean,234,3.84)
                P.arc(v,x,oy,9.,-1.57,6.28*n-1.57,P.aqua,245,2.35)
                P.kite(v,x,oy,3.46,4.63,P.aqua)
                if n>0 then P.label(v,x+17,oy,"记录中",12,P.ice,P.left,234,.41,true) end
            end
            if marked and a.kind=="Keeper" then
                for i=1,3 do
                    if not a.spent[i] then
                        local exposed=a.unclad[i]
                        local node=a.bone[(exposed and "Tank" or "Plate")..i]
                        local u,b,inView=project(camera,node.worldPosition,w,h)
                        if inView then
                            local r=clamp(378./max(2.,(node.worldPosition-camera.node.worldPosition).length),11,47)
                            local lamp=exposed and P.aqua or P.amber
                            for n=0,3 do
                                local alpha=n*pi*.5+.146
                                P.arc(v,u,b,r,alpha,alpha+.45,lamp,216,1.56)
                            end
                            P.label(v,u+r+8,b-r*.62,"0"..i,12,lamp,P.left,247,1,true)
                        end
                    end
                end
            end
            if visible and (marked or d~=0) and not (watch.id==1 and g.journey.step<=3) then
                if watch.winding>0 then
                    c=P.coral
                    P.arc(v,x,y,11,-pi*.5,pi*(1.5-min(1,watch.winding)*1.87),c,224,2.1)
                    P.label(v,x,y-1,"!",16,c,P.mid,255,0,true)
                    local u,b,on=project(camera,watch.aimAt+V.UP*.18,w,h)
                    if on and watch.id==3 then
                        P.kite(v,u,b,15.,11.,P.coral,203,1.6)
                        P.gleam(v,u,b,3.+2.*sin(23*t),c,1.72)
                    end
                else P.kite(v,x,y,4.5,6.,c,255) end
                local word=d==2 and "追击" or d==1 and "警觉" or "巡游"
                if watch.owned then word="同行" end
                P.label(v,x,y-25,a.spec.title.."   ·   "..word,14,c,P.mid,248,.3,true)
            end
        end
    end
end

---@param g ArkSession
local function sight(v,g,x,y)
    local p,r=g.player,g.relay
    if p.aiming or r.recoil>.001 then
        local k=r.aimed and r.aimed.code or ""
        local lock=k=="plate" or k=="lock" or k=="tank"
        local c=lock and (k=="tank" and P.aqua or P.amber) or P.foam
        local radius=17.+12.*(1.-p.charge)+r.recoil*35
        for n=0,3 do
            local a=n*pi*.5
            local u,b=cos(a),sin(a)
            P.line(v,x+u*7,y+b*7,x+u*radius,y+b*radius,P.ink,170,3.24)
            P.line(v,x+u*7,y+b*7,x+u*radius,y+b*radius,c,245,1.51)
        end
        P.arc(v,x,y,radius+6,-1.57,4.71,P.ink,150,3.41)
        P.arc(v,x,y,radius+6,-1.57,-1.57+6.28*p.charge,c,232,1.8)
        P.dot(v,x,y,3.1,P.ink,191)
        P.gleam(v,x,y,1.94,c,lock and 1.81 or 1.)
        if lock then
            local text=k=="plate" and "复合装甲" or k=="lock" and "封印能量锁" or "能量罐"
            local lw=P.width(v,text,14,1.1,true)+20
            P.band(v,x-lw*.5,y+47,lw,26,P.ocean,178,4.)
            P.label(v,x,y+60,text,14,c,P.mid,251,1.1,true)
        end
    end
    if r.prompt>0 and Book.hits[r.success] then
        local c=r.success=="hull" and P.coral or P.foam
        local text=Book.hits[r.success]
        local opacity=min(1.,r.prompt*2.96)
        local k=y-67+14.*r.prompt
        local width=P.width(v,text,18,2.,true)+26
        P.band(v,x-width*.5,k-16,width,32,P.ocean,183*opacity,6.)
        P.line(v,x-width*.5+3,k+15,x-width*.5+19,k+15,c,225*opacity,1.32)
        P.label(v,x,k,text,18,c,P.mid,255*opacity,2.,true)
    end
end

---@param g ArkSession
function R.draw(v,g,w,h)
    if not g.player.active or g.journey.up or g.hp<=0 then return end
    if g.arrival then
        nvgSave(v)
        nvgGlobalAlpha(v,P.ease((g.arrival.reveal-.51)/.2))
    end
    herb(v,g,w,h)
    local saddle=beacon(v,g,w,h)
    signals(v,g,w,h,saddle)
    sight(v,g,w*.5,h*.5)
    if g.arrival then nvgRestore(v) end
end
return R
