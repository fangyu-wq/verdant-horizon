-- Import the Blender-bound Tripo H3.5 scan. Bone volumes come from the influenced vertices in Blender.
-- Native ToModel supplies the bind skeleton. Every render stream is replaced by the actual weighted mesh.
local K=require "_proc.Kit"
local V=Vector3

local function import()
    local source=K.root.."../.cache/verdant/atelier/Neris.skin"
    local f=File(source,FILE_READ)
    assert(f:ReadFileID()=="VH52","Run Play.cmd --tailor first")
    local bones,boxes={},{}
    local count=f:ReadUInt()
    assert(count>26 and count<=255)
    for i=1,count do
        local name,id=f:ReadString(),f:ReadInt()
        local delta=f:ReadVector3()
        local low,high=f:ReadVector3(),f:ReadVector3()
        local d,c=high-low,(high+low)*.5
        bones[i]={name=name,parent=(id>=0 and bones[id+1].name or nil),position=delta}
        local box=BoxGeometry(d.x,d.y,d.z)
        box:Translate(c.x,c.y,c.z)
        box:SetBone(i-1)
        boxes[#boxes+1]=box
    end
    local rig=Skeleton:FromBones(bones)
    local model=assert(MergeGeometries(boxes,false):ToModel(rig))
    local minimum,maximum=f:ReadVector3(),f:ReadVector3()
    local parts,keys={},{}
    for i=1,f:ReadUInt() do
        keys[i]=f:ReadString()
        parts[i]={start=f:ReadUInt(),count=f:ReadUInt(),center=f:ReadVector3()}
    end
    local nv,ni,large=f:ReadUInt(),f:ReadUInt(),f:ReadUInt()~=0
    assert(nv==34019 and ni==49672*3 and count==119 and #parts==6,"Stale Tripo stream")
    local vb,ib=VertexBuffer(),IndexBuffer()
    vb.shadowed,ib.shadowed=true,true
    local mask=MASK_POSITION|MASK_NORMAL|MASK_COLOR|MASK_TEXCOORD1|MASK_TANGENT|MASK_BLENDWEIGHTS|MASK_BLENDINDICES
    assert(vb:SetSize(nv,mask,false) and vb.vertexSize==72,"invalid vertex layout")
    assert(ib:SetSize(ni,large,false))
    assert(vb:SetData(f:Read(nv*vb.vertexSize)))
    assert(ib:SetData(f:Read(ni*ib.indexSize)))
    assert(f.position==f.size,"skin byte count")
    f:Close()
    assert(model:SetVertexBuffers({vb},{0},{0}))
    assert(model:SetIndexBuffers({ib}))
    model:SetNumGeometries(#keys)
    for i,r in ipairs(parts) do
        local g=Geometry()
        assert(g:SetNumVertexBuffers(1))
        assert(g:SetVertexBuffer(0,vb))
        g:SetIndexBuffer(ib)
        assert(g:SetDrawRange(TRIANGLE_LIST,r.start,r.count,true))
        assert(model:SetGeometry(i-1,0,g))
        model:SetGeometryCenter(i-1,r.center)
    end
    model.boundingBox=BoundingBox(minimum-V(.16,.09,.239),maximum+V(.16,.09,.13))
    assert(model:Save(K.root.."Models/Neris.mdl"))
    local saved=assert(cache:GetResource("Model","Models/Neris.mdl"))
    assert(saved.skeleton.numBones==count and saved.numGeometries==#parts)
    K.count=K.count+1
    return {skeleton=saved.skeleton,models={{model=saved,materials=keys,castShadows=true}}}
end

local function falloff(tip)
    local curve=FloatCurve()
    curve:AddKey(FloatCurveKey(0,1.0,FLOAT_CURVE_CUBIC))
    curve:AddKey(FloatCurveKey(1,tip,FLOAT_CURVE_CUBIC))
    return curve
end

-- Tuned in metres. The 5 cape spines share transversal constraints.
---@param node Node
---@param roots string[]
local function settle(node,roots,damp,spring,radius,angle,follow,turn,tip)
    local sim=node:CreateComponent("KawaiiPhysics")
    local first=assert(roots[1],"empty garment root list")
    sim:SetRootBoneName(first)
    for i=2,#roots do
        local other=KawaiiPhysicsRootBoneSetting()
        other.rootBone=roots[i]
        sim:AddAdditionalRootBone(other)
    end
    local tuning=sim:GetPhysicsSettings()
    tuning.damping,tuning.stiffness=damp,spring
    tuning.worldDampingLocation,tuning.worldDampingRotation=follow,turn or .64
    tuning.radius,tuning.limitAngle=radius,angle
    sim:SetPhysicsSettings(tuning)
    sim:SetGravity(V(0,-3.27,0))
    sim:SetSimpleExternalForce(V(.119,.01,-.217))
    sim:SetUseFixedSubstepping(true)
    sim:SetTargetFramerate(60)
    sim:SetMaxSubsteps(6)
    sim:SetTeleportDistanceThreshold(2)
    sim:SetTeleportRotationThreshold(79)
    sim:SetUseWarmUpWhenResetDynamics(true)
    sim:SetWarmUpFrames(10)
    sim:SetStiffnessCurveData(falloff(tip or .49))
    return sim
end

---@param sim KawaiiPhysics
local function spine(sim,bone,dy,dz,length,r,side)
    local capsule=KawaiiPhysicsCapsuleLimit()
    capsule.drivingBone=bone
    capsule.offsetLocation=V(side or 0.,dy,dz)
    capsule.offsetRotation=Quaternion(V.FORWARD,V.UP)
    capsule.length,capsule.radius=length,r
    sim:AddCapsuleLimit(capsule)
end

---@param sim KawaiiPhysics
local function shield(sim,bone,dy,dz,r)
    local sphere=KawaiiPhysicsSphericalLimit()
    sphere.drivingBone=bone
    sphere.offsetLocation=V(0,dy,dz)
    sphere.radius=r
    sim:AddSphericalLimit(sphere)
end

---@param scene Scene
return function(scene)
    local actor=scene:CreateChild("Trailblazer")
    actor.position=V(-25,25.035,-264)
    local hero=K.attach(actor,import(),"Neris")
    local mesh=hero:GetComponent("AnimatedModel")
    mesh.viewMask=1
    mesh.updateInvisible=true
    mesh.animationLodBias=0
    local flyaways=require "_proc.Flyaways"
    flyaways(assert(hero:GetChild("Head",true)))
    -- The braids lie in front of the clavicles. Keep the scarf seam stable
    -- and allow independent motion at the paired gold ferrules.
    local braids=settle(hero,{"PlaitL0","PlaitR0"},.381,.535,.0105,15,.94)
    shield(braids,"Head",.048,.004,.081)
    shield(braids,"Chest",-.039,.021,.134)
    shield(braids,"Ribs",-.004,.018,.133)
    for _,x in ipairs({-.077,.077}) do
        spine(braids,"Ribs",.065,.04,.087,.078,x)
        spine(braids,"Chest",-.071,.075,.047,.072,x*.849)
    end
    local cape=settle(hero,{"M0_0","M1_0","M2_0","M3_0","M4_0"},.42,.305,.014,24,.93,.96,.18)
    -- A virtual tip keeps the last skinned link aligned with the moving hem.
    cape:SetBoneForwardAxis(KAWAII_PHYSICS_BONE_FORWARD_Y_NEGATIVE)
    cape:SetDummyBoneLength(.12)
    cape:SetDampingCurveData(falloff(.52))
    cape:SetGravity(V(0,-6.2,0))
    spine(cape,"Chest",-.098,.019,.204,.109)
    spine(cape,"Pelvis",-.007,.004,.11,.148)
    local ground=KawaiiPhysicsPlanarLimit()
    ground.drivingBone="Root"
    ground.offsetLocation=V(0,.079,0)
    ground.offsetRotation=Quaternion(V.FORWARD,V.UP)
    cape:AddPlanarLimit(ground)
    cape:SetBoneSubdivisionCount(2)
    for _,side in ipairs({"L","R"}) do
        shield(cape,"Thigh"..side,-.028,-.017,.123)
        spine(cape,"Thigh"..side,-.192,-.01,.286,.101)
        shield(cape,"Shin"..side,-.052,-.011,.085)
        -- The high cuff catches the tip before it folds around a raised heel.
        shield(cape,"Ankle"..side,.077,.043,.111)
    end
    for i=1,4 do
        for j=1,5 do
            local link=KawaiiPhysicsModifyBoneConstraint()
            link.bone1="M"..(i-1).."_"..j
            link.bone2="M"..i.."_"..j
            cape:AddBoneConstraint(link)
        end
    end
    cape:SetBoneConstraintGlobalComplianceType(KAWAII_PHYSICS_XPBD_COMPLIANCE_LEATHER)
    cape:SetBoneConstraintIterationCountBeforeCollision(3)
    cape:SetBoneConstraintIterationCountAfterCollision(3)
    cape:SetBoneConstraintSubdivisionCount(2)
    -- The embroidered panel is a single sheet across both thighs.
    local ribbons=settle(hero,{"SashL0","SashR0"},.395,.71,.011,18,.52)
    for _,side in ipairs({"L","R"}) do
        spine(ribbons,"Thigh"..side,-.163,.003,.228,.103)
        local target=KawaiiPhysicsSyncTargetRoot()
        target.bone="Sash"..side.."1"
        target.includeChildBones=true
        local sync=KawaiiPhysicsSyncBone()
        sync.bone="Thigh"..side
        sync.applyDirectionZ=KAWAII_PHYSICS_SYNC_BONE_DIRECTION_POSITIVE
        sync.globalScale=V(0.,0.,.47)
        sync:AddTargetRoot(target)
        ribbons:AddSyncBone(sync)
    end
    for j=1,5 do
        local link=KawaiiPhysicsModifyBoneConstraint()
        link.bone1,link.bone2="SashL"..j,"SashR"..j
        ribbons:AddBoneConstraint(link)
    end
    ribbons:SetBoneConstraintGlobalComplianceType(KAWAII_PHYSICS_XPBD_COMPLIANCE_LEATHER)
    ribbons:SetBoneConstraintIterationCountBeforeCollision(2)
    ribbons:SetBoneConstraintIterationCountAfterCollision(2)
    ribbons:SetBoneConstraintSubdivisionCount(2)
    -- Broad, soft bounces local to the surveyor. The Daybreak rig retains
    -- control of the key, IBL, exposure and shadows in all weather states.
    local function soft(name,p,color,power,distance)
        local n=actor:CreateChild(name)
        n.position=p
        local light=n:CreateComponent("Light")
        light.lightType=LIGHT_POINT
        light.range=distance
        light.radius=.48
        light.softRadius=.31
        light.brightness=power
        light.color=color
        light.specularIntensity=.21
        light.affectVolumetricFog=false
        light.castShadows=false
    end
    soft("Pearl",V(.542,1.916,.97),Color(1.,.88,.79),1.57,1.91)
    soft("Indigo",V(-.37,1.46,-1.07),Color(.814,.867,1.),1.76,1.943)
    for _,side in ipairs({"L","R"}) do
        local foot=actor:CreateChild("Tread"..side)
        foot.position=V(side=="L" and -.14 or .14,.062,0)
        foot.scale=V(.484,.473,.548)
        local stamp=foot:CreateComponent("StaticModel")
        stamp.model=cache:GetResource("Model","Models/Box.mdl")
        stamp.material=cache:GetResource("Material","Materials/NerisTread.xml")
        stamp.viewMask=1
        stamp.drawDistance=34
        stamp.castShadows=false
    end
    local heliograph=require "_proc.Heliograph"
    heliograph(actor)
    assert(hero:GetChild("PlaitL7",true) and hero:GetChild("M4_5",true),"missing braided hair or cape joints")
end
