-- Mooring bells from the old seed bank. A pair of different depths frames the kelp path.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local pipe,ring,box=K.pipe,K.ring,K.box
local function caisson()
    local b=K.new()
    K.lathe(b,"Slate",{{.02,-12},{1.61,-12},{1.62,-7.74},{1.48,-7.42},{1.23,-7.38},{1.11,-7.2},
        {.91,-6.72},{.69,-6.48},{.62,-5.79},{.47,-5.73},{.34,-3.79},{.27,-2.31}},V.ZERO,20)
    K.lathe(b,"Emerald",{{.42,-3.96},{.57,-3.74},{.57,-3.2},{.31,-3.16},{.36,-2.43},{.61,-2.21},
        {.82,-2.17},{.95,-1.91},{.66,-1.78},{.72,-1.6},{1.17,-1.49},{1.35,-1.21},{.96,-1.16},
        {.78,-1.27},{.48,-1.29},{.32,-.93},{.09,-.92}},V.ZERO,28)
    ring(b,"Copper",V(0,-1.24,0),1.24,.138,36)
    ring(b,"Beam",V(0,-1.15,0),1.17,.047,36)
    ring(b,"Copper",V(0,-2.21,0),.727,.11,24)
    ring(b,"Beam",V(0,-3.23,0),.496,.06,24)
    for i=0,5 do
        local angle=Q(0,60*i,0)
        b:Push(V.ZERO,angle)
        pipe(b,"Copper",V(.63,-6.41,0),V(.59,-3.58,0),.094,8)
        pipe(b,"Steel",V(1.86,-9.11,0),V(.69,-5.98,0),.212,8,.092)
        box(b,"Steel",V(.86,-1.64,0),.47,.62,.42,.06,Q(0,0,-21))
        if i%2==0 then
            local curl={V(1,-1.49,0),V(1.56,-.44,-.14),V(1.42,.71,-.39),V(.684,1.66,-.57)}
            K.cable(b,"Emerald",curl,.107,12,7)
            K.cable(b,"Gold",{V(1.04,-1.51,0),V(1.68,-.44,-.14),V(1.54,.71,-.39),V(.75,1.68,-.57)},.025,16,6)
            pipe(b,"Ivory",curl[3],curl[4],.19,9,.048)
            box(b,"Gunmetal",curl[2],.31,.496,.266,.055)
        end
        b:Pop()
    end
    return K.compile(b,"Caisson")
end

local function dial()
    local b=K.new()
    for n=0,2 do
        ring(b,"Copper",V.ZERO,1.02,.077,17,V.FORWARD,120*n+6,93)
        ring(b,"Gold",V.ZERO,.949,.042,17,V.FORWARD,120*n+8,91)
        local q=Q(0,0,n*120+111)
        box(b,"Gold",q*V(.987,0,0),.187,.123,.141,.017,q)
    end
    ring(b,"Beam",V.ZERO,.652,.026,28,V.FORWARD)
    K.oval(b,"Gold",V.ZERO,.153,.514,.139,Q(0,0,17))
    K.oval(b,"Ivory",V(-.204,.163,0),.091,.37,.091,Q(0,0,43))
    return K.compile(b,"Escapement")
end

return function(scene)
    local legs=caisson()
    local orb=dial()
    local bell=scene:CreateChild("TidalSurvey")
    for i,p in ipairs({V(-46,-8.32,14),V(-7,-7.02,31.5)}) do
        local a=K.limits(K.attach(bell,legs,"Bell"..i,p),98,72)
        local b=K.limits(K.attach(a,orb,"Resonator",V.ZERO,Q(0,i==1 and -52 or 61,0)),98,72)
        local body=a:CreateComponent("RigidBody")
        body:SetCollisionLayerAndMask(CollisionLayerStatic,CollisionMaskStatic)
        a:CreateComponent("CollisionShape"):SetCylinder(1.58,8.69,V(0,-5.38,0))
        a:CreateComponent("CollisionShape"):SetSphere(1.937,V.ZERO)
        local l=b:CreateComponent("Light")
        l.lightType=LIGHT_POINT
        l.range=9.46
        l.sourceRadius=.831
        l.drawDistance=63.6
        l.brightness=18.49
        l.color=Color(1,.416,.102)
        l.volumetricFogIntensity=.71
    end
end
