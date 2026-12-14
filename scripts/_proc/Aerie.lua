-- White-tailed gliders. Continuous airfoil with tapered black flight feathers.
local K=require "_proc.Kit"
local V,Q,C=Vector3,Quaternion,Color
local ivory,slate,mask=C(.95,.91,.82),C(.226,.32,.421),C(.018,.031,.057)
local mat="Tropicbird"

local function airfoil(b,side)
    local wing=PlaneGeometry(1.,1.,26,7)
    wing:Deform(function(x,y)
        local u=.5+side*x
        local v=.5+y
        local chord=(1.-u^3)*(.226+.062*math.sin(u*3.45))+.013
        local camber=chord*(.14*math.sin(v*math.pi)+.096*v-.086)-.067*u^4
        local edge=.123+.203*math.sin(u*2.935)-.333*u*u
        return side*(.048+1.08*u),camber+.018,edge-v*chord
    end)
    wing:ComputeVertexNormals()
    wing:ApplyGradientColor({axis=V.RIGHT*side,from=.314,to=1.077,colorFrom=ivory,colorTo=slate})
    b:Add(mat,wing)
    for j=0,8 do
        local u=j/8
        local a=.523+u*.519
        local back=.082-.14*u-.129*u*u
        K.oval(b,mat,V(side*a,.006-.076*u*u,back-.116),.064-.033*u,.009,
            .151-.037*u,Q(0,-side*(16.+38.*u),0),j<4 and slate or mask,10)
    end
    -- Two streaming central rectrices and splayed tail coverts.
    K.oval(b,mat,V(.067*side,.033,-.431),.038,.008,.263,Q(5.,-side*10.,0),ivory,10)
    K.oval(b,mat,V(.035*side,.033,-.341),.045,.014,.187,Q(-2.,-side*17.,0),slate,10)
    K.oval(b,mat,V(.051*side,.093,.291),.011,.009,.021,nil,mask,8)
end

return function(scene)
    local b=K.new()
    K.oval(b,mat,V(0,-.005,.021),.088,.082,.291,nil,ivory,16)
    K.oval(b,mat,V(0,.042,.183),.068,.061,.145,Q(-19,V.RIGHT),ivory,14)
    K.oval(b,mat,V(0,.082,.272),.064,.067,.087,nil,ivory,14)
    K.oval(b,mat,V(0,.123,.252),.065,.036,.079,nil,mask,14)
    K.add(b,mat,CylinderGeometry(.005,.031,.184,9),V(0,.073,.414),Q(94,V.RIGHT),C(.971,.231,.027))
    for _,side in ipairs({-1,1}) do airfoil(b,side) end
    local asset=b:Build()
    assert(#asset.models==1)
    local entry=asset.models[1]
    entry.model.boundingBox=BoundingBox(V(-1.24,-1.03,-.78),V(1.24,1.08,.52))
    assert(entry.model:Save(K.root.."Models/Tropicbird.mdl"))
    entry.model=assert(cache:GetResource("Model","Models/Tropicbird.mdl"))
    K.count=K.count+1
    local root=scene:CreateChild("Aerie")
    for i=1,13 do
        local size=1.14+.49*math.cos(1.86*i)^2
        local node=K.attach(root,asset,"Wing"..i,V(-44+6*i,52+math.sin(i*13)*5,-159+i*2),nil,V.ONE*size)
        local model=node:GetComponent("StaticModel")
        model.castShadows=true
        model.viewMask=1
        model.drawDistance=800
        model.shadowDistance=230
    end
end
