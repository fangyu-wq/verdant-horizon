-- One deferred local IBL pass for all three static boxes. SkyLightCapture and SSR stay live.
local boxes=require "Game.ProbeVolumes"
---@param scene Scene
---@param zone Zone
return function(scene,zone,report)
    local material=assert(cache:GetResource("Material","Materials/Prism.xml"))
    assert(material:GetSurfaceShader(),"invalid local reflection pass")
    local count=0
    for id,box in pairs(boxes) do
        local name=id:sub(8)
        local key=name:lower()
        local cube=assert(cache:GetResource("TextureCube","Reflections/"..name..".xml"))
        assert(cube.width==256 and cube.levels==9,name.." "..cube.width.."px x"..cube.levels)
        assert(material:SetSurfaceTexture(key.."_radiance",cube))
        local node=assert(scene:GetChild(id,true))
        local p=node.worldPosition
        local x,y,z=box[1]:match("(%d+) (%d+) (%d+)")
        local size=Vector4(tonumber(x) or 0,tonumber(y) or 0,tonumber(z) or 0,box[2])
        material:SetShaderParameter(key.."_position",Variant(Vector4(p.x,p.y,p.z,box[3])))
        material:SetShaderParameter(key.."_box",Variant(size))
        count=count+1
    end
    local index=zone:AddGBufferPostProcess(material)
    assert(index~=0 and count==3)
    report("VH/PRISM probes="..count.." faces=18 GGX=256 mip=9 pass="..index)
    return material
end
