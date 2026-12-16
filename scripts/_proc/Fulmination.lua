-- Each fork shares one strip all the way to its tip. Afterlight expands the
-- cross-section toward the viewer without opening gaps between segments.
local K=require "_proc.Kit"
local V=Vector3
return function(scene)
    local rand=K.stream(709)
    local strips
    ---@param p Vector3
    ---@param q Vector3
    local function channel(p,q,order)
        local segments=order==0 and 128 or order==1 and 32 or 8
        local path={[0]=p,[segments]=q}
        local step=segments//2
        while step>0 do
            for k=step,segments,step*2 do
                local a,b=path[k-step],path[k+step]
                local jitter=V(rand(-.19,.19),rand(-.064,.064),rand(-.14,.14))
                path[k]=(a+b)*.5+jitter*(a-b).length
            end
            step=step//2
        end
        local ribbon=PlaneGeometry(1,1,1,segments)
        ribbon:Deform(function(x,y)
            local at=path[math.floor((.5-y)*segments+.5)]
            return at.x+x*.02,at.y,at.z
        end)
        ribbon:SetVertexColor(Color(.49^order,rand(.12,.97),order*.5,1.))
        strips[#strips+1]=ribbon
        if order==2 then return end
        local sign=rand()<.5 and 1 or -1
        for n=1,order==0 and 9 or 3 do
            local u=order==0 and (.11+n*.078+rand(-.031,.031)) or rand(.27,.85)
            local from=path[math.floor(u*segments)]
            local reach=math.min(from.y*.87,(p-q).length*rand(.09,.34))
            local tip=from+V(sign*rand(.47,1.36),-rand(.48,.96),rand(-.49,.84))*reach
            channel(from,tip,order+1)
            sign=-sign
        end
    end
    for i,p in ipairs({V(321,48,153),V(-123,24,181),V(74,26,224)}) do
        strips={}
        channel(V(rand(-23,23),445,rand(-18,18)),V.ZERO,0)
        local model=assert(MergeGeometries(strips,false)):ToModel()
        local box=model.boundingBox
        model.boundingBox=BoundingBox(box.min-V.ONE*14,box.max+V.ONE*14)
        local name="ArcField"..i
        local resource="Models/"..name..".mdl"
        assert(model:Save(K.root..resource))
        K.count=K.count+1
        local lightning=scene:CreateChild(name)
        lightning.position=p
        local sm=lightning:CreateComponent("StaticModel")
        sm.model=assert(cache:GetResource("Model",resource))
        sm.material=assert(cache:GetResource("Material","Materials/Afterlight.xml"))
        sm.castShadows=false
        lightning.enabled=false
    end
end
