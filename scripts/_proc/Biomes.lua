-- The renderer cannot infer population extents from GPU-only instance buffers.
-- Enclose the complete stream, including all orientations, lean, LODs and wind,
-- in authoring. Only exclude lights whose entire reach misses every instance.
local V=Vector3
local min,max,sqrt,abs=math.min,math.max,math.sqrt,math.abs
local Beam=require "Game.SurveyLight"
local function channel(a,b) return math.floor(a*255+.5)*256+math.floor(b*255+.5) end
local wind={Kelp=.39,Fans=.07,Fry=10.2,Drift=12.2,Banyan=.43,Sago=.33,Ginger=.31,Eveningstar=.31,Skipper=15.6,Tidegrass=1.25}
-- ScatterCS applies scale, then tilt about X, then arbitrary yaw. Use a
-- vertical cylinder to contain all rotations and all three mesh LODs.
-- Displacements are bounded in object space by each material's vertex code.
local bend={Banyan=.10,Sago=.10,Eveningstar=1.44,Saltbloom=1.44}
---@param box BoundingBox
---@param s ArkPopulation
local function hull(box,s)
    local sx,sz=1.30*s.scale.x,1.31*s.scale.y
    local flex=(bend[s.name] or wind[s.name] or 0.)*max(1.,sx,sz)
    local lo,hi=box.min,box.max
    local dx=max(abs(lo.x),abs(hi.x))*sx
    local dz=max(abs(lo.z),abs(hi.z))*sz
    local tilt=abs(s.scale.z)*.5
    local r=sqrt(dx*dx+dz*dz)+tilt*max(abs(lo.y),abs(hi.y))+flex
    return r,min(0.,lo.y)-dz*tilt-flex,max(0.,hi.y)+dz*tilt+flex
end

---@param scene Scene
---@param n Node
---@param mesh GpuInstancedMesh
---@param s ArkPopulation
return function(scene,n,mesh,s)
    local img=assert(cache:GetResource("Image","Textures/Habitat/"..s.name..".png"))
    local bounds=BoundingBox()
    local box=mesh.model.boundingBox
    local span=box.center.length+box.halfSize.length+(wind[s.name] or 0.)
    local radius=math.max(span,s.radius)*math.max(1.,s.scale.x*1.30,s.scale.y*1.31)
    local reach,base,top=hull(box,s)
    local fixed={"ScreenGlow","Violet-1","Violet1"}
    local volumes={}
    for i,k in ipairs(fixed) do
        local lamp=scene:GetChild(k,true):GetComponent("Light")
        local bit=1<<i
        lamp.lightMask=bit
        local w,h=lamp.sourceWidth,lamp.sourceHeight
        local extent=lamp.range+.5*sqrt(w*w+h*h)+1.
        volumes[i]={p=lamp.node.worldPosition,r2=extent*extent,bit=bit}
    end
    local mask=s.casts and 1 or 31  -- Never filter the sun. Keep all channels on non-casters.
    for row=0,img.height-1 do
        for col=0,img.width-1,2 do
            local a,b=img:GetPixel(col,row),img:GetPixel(col+1,row)
            local x,z=channel(a.r,b.r)/32-1024,channel(a.b,b.b)/32-1024
            local y,h=channel(a.g,b.g)/128-128,channel(a.a,b.a)/1024
            local pos=V(x,y,z)
            local r=radius*h+1.5
            local e=V(r,r,r)
            bounds:Merge(pos-e)
            bounds:Merge(pos+e)
            if mask~=31 then
                local extent=reach*h+1.
                local lo,hi=y+base*h-1.,y+top*h+1.
                for _,v in ipairs(volumes) do
                    if mask&v.bit==0 then
                        local dx,dz=x-v.p.x,z-v.p.z
                        local gap=max(0.,sqrt(dx*dx+dz*dz)-extent)
                        local dy=max(0.,lo-v.p.y,v.p.y-hi)
                        if gap*gap+dy*dy<=v.r2 then mask=mask|v.bit end
                    end
                end
                if mask&Beam.bit==0 then
                    local gap=max(0.,Beam.distance(pos)-extent)
                    local dy=max(0.,lo-Beam.center.y-Beam.half.y,Beam.center.y-Beam.half.y-hi)
                    if gap*gap+dy*dy<=Beam.reach*Beam.reach then mask=mask|Beam.bit end
                end
            end
        end
    end
    n:SetVar("PopulationMin",Variant(bounds.min))
    n:SetVar("PopulationMax",Variant(bounds.max))
    mesh.shadowMask=mask
end
