-- The cell splits along its two collars and four seams. All machines share the
-- same tooling and materials, scaled at the socket just like Machining.cells.
local Prop=require "urhox-libs/Geometry/PropBuilder"
local V,Q=Vector3,Quaternion
local B={}
---@type table<string,PropBuilderProp>
local parts={}
---@type table<string,Material>
local materials={}

local function tooling()
    for _,key in ipairs({"Alloy","Zest","Chrome","Carbon","Strontium","Cerulean"}) do
        materials[key]=assert(cache:GetResource("Material","Materials/"..key..".xml"))
    end
    local cap=Prop.new()
    cap:Add("Alloy",CylinderGeometry(.314,.344,.141,16))
    cap:Push(V(0,.021,0)):Add("Zest",CylinderGeometry(.337,.337,.04,16)):Pop()
    cap:Push(V(0,-.072,0),Q(90,V.RIGHT)):Add("Chrome",TorusGeometry(.283,.023,6,24)):Pop()
    cap:Push(V(0,-.079,0)):Add("Carbon",CylinderGeometry(.19,.19,.041,12)):Pop()
    parts.Collar=cap:Build()

    local core=Prop.new()
    core:Add("Carbon",CylinderGeometry(.105,.105,.51,12))
    for s=-1,1,2 do
        core:Push(V(0,s*.213,0)):Add("Alloy",CylinderGeometry(.115,.115,.066,12)):Pop()
        core:Push(V(0,s*.135,0)):Add("Zest",CylinderGeometry(.111,.111,.018,12)):Pop()
        core:Push(V(0,s*.071,0)):Add("Cerulean",CylinderGeometry(.108,.108,.042,12)):Pop()
        core:Push(V(0,s*.247,0)):Add("Chrome",CylinderGeometry(.057,.057,.049,8)):Pop()
    end
    parts.Spindle=core:Build()

    -- Give each curved shard a torn edge, a dark backing and two broken bands.
    local shell=Prop.new()
    local function arc(key,inner,outer,y,h,tear)
        local points={}
        for j=-2,2 do
            local angle=j*math.pi/8
            for _,r in ipairs({inner,outer}) do
                for s=-1,1,2 do
                    points[#points+1]=V(math.sin(angle)*r,y+s*h+tear*j,math.cos(angle)*r-.203)
                end
            end
        end
        shell:Add(key,ConvexGeometry(points))
    end
    arc("Carbon",.207,.254,0,.249,.01)
    arc("Strontium",.234,.281,0,.231,.017)
    for s=-1,1,2 do arc("Alloy",.261,.297,s*.16,.016,0) end
    parts.Sleeve=shell:Build()
    shell:Push(V(0,0,.094),Q(90,V.RIGHT)):Add("Cerulean",CylinderGeometry(.093,.093,.037,12)):Pop()
    shell:Push(V(0,0,.1)):Add("Alloy",TorusGeometry(.108,.031,6,16)):Pop()
    parts.Port=shell:Build()
end

---@param damage ArkFracture
---@param socket Node
---@param bias Vector3
function B.cell(damage,socket,size,bias,power)
    if not parts.Collar then tooling() end
    -- Share each charge only within this burst: a later cell must not relight spent glass.
    local paint={}
    for key,m in pairs(materials) do paint[key]=m end
    paint.Strontium,paint.Cerulean=materials.Strontium:Clone(),materials.Cerulean:Clone()
    local rot,center=socket.worldRotation,socket.worldPosition
    local out=socket.worldDirection
    local function eject(key,offset,orientation,mass,radius,speed,spin)
        local n=damage.scene:CreateChild(key,LOCAL)
        n:SetWorldTransform(center+rot*(offset*size),rot*orientation,V.ONE*size)
        local mesh=Prop.Attach(n,parts[key],paint)[1]
        mesh.viewMask,mesh.drawDistance,mesh.shadowDistance=1,68,41
        n:CreateComponent("RigidBody",LOCAL)
        local shape=n:CreateComponent("CollisionShape",LOCAL)
        if key=="Collar" then shape:SetCylinder(.658,.158)
        elseif key=="Spindle" then shape:SetCylinder(.216,.51)
        else shape:SetConvexHull(mesh.model,0) end
        shape:SetMargin(.006*size)
        local part=damage:loose(n,radius*size,mass*size^3,(speed+bias)*power,rot*spin)
        if key=="Spindle" then part.filament=paint.Cerulean
        elseif key=="Port" then part.filament=paint.Strontium end
    end
    for s=-1,1,2 do
        local up=rot*V.UP*s
        eject("Collar",V(0,.37*s,0),Q(90-90*s,V.RIGHT),.76,.167,
            out*2.36+up*3.84+V.UP*1.51,V(3.56*s,2.71,-4.83*s))
    end
    for j=0,3 do
        local q=Q(j*90,V.UP)
        local radial=q*V.FORWARD
        eject(j==0 and "Port" or "Sleeve",radial*.203,q,.27,.119,out*2.85+rot*radial*3.87+V.UP*(2.11+j*.43),
            q*V(7.74-j,-6.5+j*4,3.2+j*1.74))
    end
    eject("Spindle",V.ZERO,Q.IDENTITY,.54,.127,out*3.7+V.UP*1.84,V(-3.6,1.72,5.3))
end

---@class WreckJoint
---@field bone Bone
---@field body Node
---@field offset Vector3

-- These skins are rigidly weighted. Keep the original vertices, markings and
-- lights; drive their bones from separate world-space bodies, parent first.
---@param damage ArkFracture
---@param a WildMachine
---@param origin Vector3
function B.collapse(damage,a,origin)
    local keeper=a.kind=="Keeper"
    local rig=a.mesh.skeleton
    local joints={}
    a.wreck=joints
    a.mesh.viewMask=1
    if a.beam then a.beam.node:SetDeepEnabled(false) end
    a.light:SetShaderParameter("glow",Variant(0.))
    local hull=a.bone.Hull.worldPosition
    ---@param fit Vector3|nil
    ---@param link Vector3|nil
    local function drop(key,mass,spread,fit,link)
        local bone=rig:GetBone(key)
        local n=bone.node
        local box=bone.boundingBox
        local offset=link and link*.5 or box.center
        local pos=n:LocalToWorld(offset)
        local part=damage.scene:CreateChild(key,LOCAL)
        part:SetWorldTransform(pos,n.worldRotation)
        part:CreateComponent("RigidBody",LOCAL)
        local shape=part:CreateComponent("CollisionShape",LOCAL)
        if link then
            local width=keeper and .704 or .213
            shape:SetCapsule(width,link.length+.16*width,V.ZERO,Q(V.UP,link:Normalized()))
            if key:match("^Knee") then
                part:CreateComponent("CollisionShape",LOCAL):SetSphere(keeper and .57 or .295,offset)
            end
        elseif key=="RuffL" or key=="RuffR" then
            -- An enclosing box includes the empty inner corners of the fan.
            -- They would start inside the hub and catapult both crowns apart.
            local s=key=="RuffL" and -1 or 1
            local points={}
            for i=0,6 do
                local _,tip,core=a.spec.petal(s,i)
                points[#points+1]=tip-offset
                if i<6 then points[#points+1]=core-offset end
            end
            points[#points+1]=V(.37*s,.36,-.26)-offset
            shape:SetConvexHull(ConvexGeometry(points):ToModel(),0)
        else
            shape:SetBox(box.size*assert(fit))
        end
        shape:SetMargin(.012)
        local arm=pos-hull
        local radial=V(arm.x,0,arm.z):Normalized()
        local away=(pos-origin):Normalized()
        local roll=radial:CrossProduct(V.UP)
        local v=(radial+away*.48+V.UP*.58)*spread
        local spin=(roll*1.46+away:CrossProduct(radial))*(spread+.39)
        local debris=damage:loose(part,math.min(.57,box.size.y*.35),mass,v,spin)
        debris.rigid.linearDamping=.31
        debris.rigid.angularDamping=.66
        if not key:match("^Paddle") then debris.lift=6.4 end
        joints[#joints+1]={bone=bone,body=part,offset=offset}
    end
    drop("Hull",keeper and 42 or 16,.32,V(.62,.77,.74))
    if a.kind=="Caiman" then
        drop("Skull",8,1.4,V(.72,.91,.84))
        drop("Waist",7,1.1,V(.78,.81,.75))
        for i=1,4 do drop("Paddle"..i,2.7,3.6,V(.74,.71,.73)) end
        for i=1,5 do drop("Caudal"..i,1.4,1.3+i*.39,V(.71,.75,.62)) end
    else
        if keeper then
            drop("Skull",8,1.47,V(.91,.89,.92))
            drop("Mantle",14,1.14,V(.66,.68,.71))
            for _,s in ipairs({"L","R"}) do drop("Ruff"..s,6,1.84) end
        else
            drop("Neck",2.6,1.51,V(.84,.76,.64))
            drop("Skull",2.1,2.46,V(.81,.77,.83))
            for _,s in ipairs({"L","R"}) do drop("Pinna"..s,.85,3.13,V(.67,.73,.52)) end
            drop("Tail",1.31,1.86,V(.55,.74,.64))
        end
        for j,leg in ipairs(a.spec.legs) do
            drop("Hip"..j,keeper and 5.1 or 1.35,1.18,nil,leg.upper)
            drop("Knee"..j,keeper and 4.7 or 1.12,1.51,nil,leg.lower)
        end
    end
    damage.report("VH/COLLAPSE "..a.node.name.." joints="..#joints)
end

return B
