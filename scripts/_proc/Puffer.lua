-- 蜜栗豚. A single skin with UV strips for the moving parts, including the retractile spines.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi

local function skin()
    local b=K.new()
    local function add(id,g,p,q)
        g:TransformUV(Vector2(.8,1),Vector2(id*2+.1,0))
        b:Push(p or V.ZERO,q):Add("Puffer",g):Pop()
    end
    local body=SphereGeometry(1,64,40)
    body:Deform(function(x,y,z)
        local taper=1.-.39*math.min(0,z)^2
        return x*.234*taper,y*.213*taper+.025*math.min(0,z)^2,z*.285
    end)
    body:ComputeVertexNormals()
    add(0,body)
    for s=-1,1,2 do
        -- Raised wet lens and a separate brow, pivoting around the same socket.
        local eye=V(.134*s,.036,.223)
        add(1,SphereGeometry(1,32,24):Scale(.068,.077,.045),eye,Q(0,34*s,0))
        local brow=SphereGeometry(1,20,10)
        brow:Deform(function(x,y,z) return x*.059,y*.0095-x*x*.012,z*.012 end)
        brow:ComputeVertexNormals()
        add(2,brow,eye+V(-s*.009,.087,-.016),Q(0,s*35,0))
        -- Round scalloped paddles. Fan rays follow the same section as the membrane.
        local wing=SphereGeometry(1,26,24)
        wing:Deform(function(x,y,z)
            local u=(y+1)*.5
            return s*(.208+.167*u+.017*z),.009-.049*u+x*u*.093,.063-.124*u+.036*x
        end)
        wing:ComputeVertexNormals()
        add(3,wing)
    end
    local tail=SphereGeometry(1,32,24)
    tail:Deform(function(x,y,z)
        local u=(1.-z)*.5
        return x*(.017+.05*(1-u)^4),.018+y*(.048+.121*u*u),-.177-.321*u+.045*u*y*y
    end)
    tail:ComputeVertexNormals()
    add(4,tail)
    local sail=SphereGeometry(1,20,14)
    sail:Deform(function(x,y,z)
        local u=.5+.5*y
        return x*.015,.151+.118*u,.015-.143*u+z*(.034+.064*u)
    end)
    sail:ComputeVertexNormals()
    add(5,sail)
    add(6,TorusGeometry(.032,.011,12,36):Scale(1.16,.73,1),V(0,-.027,.289))
    add(7,SphereGeometry(1,20,12):Scale(.036,.022,.011),V(0,-.027,.283))
    -- Root these in normalised body space. The shader brings them through the skin
    -- only after the fish has taken a breath, leaving the entire mask bare.
    for row=0,5 do
        local z=.51-.218*row
        local radius=math.sqrt(1-z*z)
        for j=0,10 do
            local angle=(j+.5*(row%2))*pi*2/11
            local normal=V(sin(angle)*radius,cos(angle)*radius,z)
            if not (math.abs(normal.x)<.29 and normal.y>.5 and z<.28) then
                local thorn=SphereGeometry(1,10,8)
                thorn:Deform(function(x,y,v)
                    local r=.024*(1.-.72*y)
                    return r*x,.062*y,r*v
                end)
                thorn:ComputeVertexNormals()
                add(8,thorn,normal*.387,Q(V.UP,normal))
            end
        end
    end
    local asset=b:Build()
    assert(#asset.models==1)
    local entry=asset.models[1]
    entry.model.boundingBox=BoundingBox(V(-.61,-.51,-.67),V(.61,.51,.53))
    assert(entry.model:Save(K.root.."Models/Puffer.mdl"))
    entry.model=assert(cache:GetResource("Model","Models/Puffer.mdl"))
    K.count=K.count+1
    return asset
end

-- Stagger the nurseries along the two survey routes, outside the glasshouse and
-- along both return passages. Leave a clear corridor above and below each shoal.
local shoals={
    {-28.9,-5.29,5.67,5}, {-36.8,-8.43,10.3,6}, {-21.4,-7.16,10.84,5},
    {-35.7,-7.24,18.1,5}, {-29.83,-5.76,23.4,7}, {-15.21,-6.46,25.63,6},
    {-26.55,-13.87,16.82,5}, {-20.03,-8.44,35.48,4}, {-40.47,-8.12,30.36,6},
    {-17.28,-8.28,69.65,6}, {-34.85,-7.19,72.51,5}, {-16.38,-8.52,90.17,7},
    {-34.21,-8.23,91.63,6}, {-23.39,-8.51,110.31,5}, {-25.31,-8.31,132.18,5},
}

return function(scene)
    local asset=skin()
    local root=scene:CreateChild("Chestnuts")
    local rand=K.stream(7801)
    for i,p in ipairs(shoals) do
        for j=1,p[4] do
            local side=j%2==0 and 1 or -1
            local row=j//2
            local spread=j==1 and 0. or rand(.98,1.47)*side
            local at=V(p[1]+spread*(1.+.62*sin(2.84*row+i)),p[2]+(j==1 and 0. or rand(-.79,.88)),
                p[3]+row*1.32+spread*.27)
            local size=j==1 and 1.22 or rand(.69,1.06)
            local n=K.attach(root,asset,"Nut"..i.."_"..j,at,Q(0,173+rand(-52,52),0),V.ONE*size)
            local m=n:GetComponent("StaticModel")
            m.viewMask,m.castShadows,m.drawDistance,m.shadowDistance=1,true,63,34
        end
    end
end
