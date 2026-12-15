-- The renderer cannot infer population extents from GPU-only instance buffers.
-- Enclose the complete stream, including all orientations, lean, LODs and wind,
-- in authoring. Only exclude lights whose entire reach misses every instance.
local V=Vector3
local min,max,sqrt,abs=math.min,math.max,math.sqrt,math.abs
local Beam=require "Game.SurveyLight"
local function channel(a,b) return math.floor(a*255+.5)*256+math.floor(b*255+.5) end
-- Fry: up to 1.5 m orbit and 1.48 m escape, even at the smallest scale (.147).
local wind={Kelp=.39,Fans=.94,Fry=21.,Drift=43.,Banyan=.43,Sago=.33,Ginger=.31,Eveningstar=.31,Skipper=15.6,Tidegrass=1.25}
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

-- The bounding box includes long buttress roots and a separate wind-blown
-- crown. Extruding the crown down to the roots produces a false intersection
-- with the light boxes in the cavern and draws the forest on all atlas faces.
-- Compute two enclosing cylinders once during authoring, over every LOD.
---@param model Model
---@param s ArkPopulation
local function treeHulls(model,s)
    local shells={}
    local scale=max(1.30*s.scale.x,1.31*s.scale.y)
    local tilt=.5*abs(s.scale.z)
    for slot=0,model.numGeometries-1 do
        local base,top,reach=math.huge,-math.huge,0.
        -- Cambium is rigid. Leaf.flex=.014, rain multiplier <=1.87,
        -- horizontal gust <=1.21, vertical component <=.54.
        local gust=slot==0 and 0. or .014*1.87
        for level=0,model:GetNumGeometryLodLevels(slot)-1 do
            local geo=model:GetGeometry(slot,level)
            local vb=geo:GetVertexBuffer(0)
            local buf=vb:GetData()
            local stride=vb:GetVertexSize()
            local first,count=geo:GetVertexStart(),geo:GetVertexCount()
            assert(count>0 and buf:GetSize()>=(first+count)*stride,"missing tree hull vertices")
            for j=first,first+count-1 do
                buf:Seek(j*stride)
                local p=buf:ReadVector3()
                local r=scale*(sqrt(p.x*p.x+p.z*p.z)+1.22*gust)
                local y=abs(p.y)+.55*gust
                -- sin(a) <= a, 1-cos(a) <= a*a/2. Include all yaw angles.
                local drift=tilt*(r+.5*tilt*y)+.55*gust
                base=min(base,p.y-drift)
                top=max(top,p.y+drift)
                reach=max(reach,r+tilt*y)
            end
        end
        shells[#shells+1]={lo=base,hi=top,r=reach}
    end
    return shells
end

-- A rectangular source illuminates its forward half-space. Also require a
-- possible ray from some point on the entire emitter, not just its centre.
local function reachable(shells,lamp,dx,dy,dz,h)
    local dir=lamp.dir
    local d=sqrt(dx*dx+dz*dz)
    for _,q in ipairs(shells) do
        local r,lo,hi=h*q.r,dy+q.lo*h,dy+q.hi*h
        local front=dir.x*dx+dir.z*dz+lamp.flat*r+max(lo*dir.y,hi*dir.y)
        local horiz=max(0.,d-r-lamp.halfDiagonal)
        local vert=max(0.,lo-lamp.halfY,-hi-lamp.halfY)
        if front>=-.5 and horiz*horiz+vert*vert<=lamp.limit2 then return true end
    end
    return false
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
    local shells=s.name=="Banyan" and treeHulls(mesh.model,s) or nil
    local fixed={"ScreenGlow","Violet-1","Violet1"}
    local volumes={}
    for i,k in ipairs(fixed) do
        local lamp=scene:GetChild(k,true):GetComponent("Light")
        local bit=1<<i
        lamp.lightMask=bit
        local w,h=lamp.sourceWidth,lamp.sourceHeight
        local extent=lamp.range+.5*sqrt(w*w+h*h)+1.
        local node=lamp.node
        local dir=node.worldDirection
        volumes[i]={p=node.worldPosition,r2=extent*extent,bit=bit,dir=dir,
            flat=sqrt(dir.x*dir.x+dir.z*dir.z),halfDiagonal=.5*sqrt(w*w+h*h),
            halfY=.5*(abs(node.worldUp.y)*h+abs(node.worldRight.y)*w),
            rect=lamp.lightType==LIGHT_RECT,limit2=(lamp.range+.5)^2}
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
                        if gap*gap+dy*dy<=v.r2 and
                            (not shells or not v.rect or reachable(shells,v,dx,y-v.p.y,dz,h)) then
                            mask=mask|v.bit
                        end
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
