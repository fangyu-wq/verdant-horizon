-- Open annulus. Spume.shader pulls the free edge apart as the splash rises.
local K=require "_proc.Kit"
return function()
    local sheet=PlaneGeometry(1,1,224,24)
    sheet:Deform(function(x,y)
        local a=x*2*math.pi
        return math.cos(a),y+.5,math.sin(a)
    end)
    local mesh=sheet:ToModel()
    mesh.boundingBox=BoundingBox(Vector3(-3,-1,-3),Vector3(3,3,3))
    assert(mesh:Save(K.root.."Models/Spume.mdl"))
end
