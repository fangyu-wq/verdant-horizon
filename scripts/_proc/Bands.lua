-- Assemble each species into a real multi-LOD .mdl. Keep the slot order stable across silhouettes.
local K=require "_proc.Kit"
---@param id string
---@param build fun(level:integer):any
---@param cuts number[]
return function(id,build,cuts)
    local n=#cuts
    local model=Model()
    ---@type VertexBuffer[]
    local vb={}
    ---@type IndexBuffer[]
    local ib={}
    local zeros={}
    local geometryCount=0
    local materials
    ---@type table<any,boolean>
    local seen={}
    ---@type Model[]
    local keep={}
    local bounds=BoundingBox()
    for level=1,n do
        local b=build(level)
        local asset=b:Build({grime={strength=.49,groundHeight=.13,seed=164}})
        assert(#asset.models==1,id)
        local band=asset.models[1]
        local mesh=band.model --[[@as Model]]
        keep[level]=mesh
        bounds:Merge(mesh.boundingBox)
        if level==1 then
            geometryCount=mesh.numGeometries
            model:SetNumGeometries(geometryCount)
            materials=band.materials
        end
        assert(mesh.numGeometries==geometryCount,id.." level "..level)
        for i=0,geometryCount-1 do
            assert(materials[i+1]==band.materials[i+1],id)
            if level==1 then assert(model:SetNumGeometryLodLevels(i,n)) end
            local g=mesh:GetGeometry(i,0)
            if id=="Fans" then K.trimPoles(g) end
            g.lodDistance=cuts[level]
            local v=g:GetVertexBuffer(0)
            local ibuf=g:GetIndexBuffer()
            if not seen[v] then vb[#vb+1]=v zeros[#zeros+1]=0 seen[v]=true end
            if not seen[ibuf] then ib[#ib+1]=ibuf seen[ibuf]=true end
            assert(model:SetGeometry(i,level-1,g))
        end
    end
    model.boundingBox=bounds
    assert(model:SetVertexBuffers(vb,zeros,zeros))
    assert(model:SetIndexBuffers(ib))
    local file="Models/"..id..".mdl"
    assert(model:Save(K.root..file))
    local result=assert(cache:GetResource("Model",file))
    assert(result:GetNumGeometryLodLevels(0)==n and result:GetGeometry(0,n-1).lodDistance>0,id)
    K.count=K.count+1
    return result,materials
end
