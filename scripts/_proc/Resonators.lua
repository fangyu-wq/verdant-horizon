-- Mooring bells from the old seed bank. A pair of different depths frames the kelp path.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local pipe,ring,box=K.pipe,K.ring,K.box
local cinnabar=Color(1,.074,.026)
local sin,cos,pi=math.sin,math.cos,math.pi

-- A cupped acoustic reflector. The stays follow its rolled edges, clear
-- of the removable recorder even at the top of its suspension travel.
local function hydrophone(b)
    local joint=V(1.295,-.835,0)
    local tip=V(1.207,1.312,.273)
    K.cable(b,"Gold",{V(.919,-1.442,0),joint,V(1.632,.234,.11),tip},.026,24)
    K.pipe(b,"Ivory",V(.948,-1.611,0),joint,.242,12,.148)
    pipe(b,"Gunmetal",joint-V.FORWARD*.403,joint+V.FORWARD*.403,.246,18)
    local function point(t,x,z)
        local h=sin(pi*t)
        return V(1.295+.403*h-.088*t-.16*z-.232*x*x,
            -.835+2.147*t+.246*x,.273*t+.511*x*(.74+.52*t))
    end
    local shell=SphereGeometry(1,24,32)
    shell:Deform(function(x,y,z)
        local p=point(.5+.5*y,x,z)
        return p.x,p.y,p.z
    end)
    shell:ComputeVertexNormals()
    K.add(b,"Saltplate",shell,V.ZERO)
    for j=-1,1 do
        local rim={}
        for k=0,18 do
            local a=k*pi/18
            rim[#rim+1]=point(.5-.5*cos(a),j*sin(a),j==0 and -sin(a) or 0)
        end
        K.cable(b,"TideBronze",rim,j==0 and .067 or .029,32,8)
    end
    for s=-1,1,2 do
        local pin=joint+V(0,0,s*.392)
        pipe(b,"Saltplate",pin,pin+V(0,0,.103*s),.212,16,.149)
        pipe(b,"Seedlight",pin+V(0,0,.101*s),pin+V(0,0,.119*s),.098,8)
        K.cable(b,"Gunmetal",{joint+V(0,0,.236*s),V(1.64,-1.42,.414*s),
            V(1.25,-2.1,.459*s),V(.292,-2.615,.1*s)},.054,16,8)
        K.cable(b,"Gold",{point(.1,.282*s,.57),point(.46,.589*s,.891),point(.87,.371*s,.69)},.021,18)
    end
    for k=1,5 do
        local t=k*.099+.126
        local span=math.sqrt(4*t*(1-t))
        local rib={}
        for j=-5,5 do
            local a=j*pi/10
            rib[#rib+1]=point(t,span*sin(a),-span*cos(a))
        end
        K.cable(b,"TideBronze",rib,.026,20)
    end
    local pickup=point(.769,0,-.79)
    pipe(b,"Gunmetal",pickup,pickup+V.RIGHT*.093,.141,16,.121)
    ring(b,"Seedlight",pickup+V.RIGHT*.092,.084,.013,20,V.RIGHT)
    pipe(b,"TideBronze",tip,tip+V(-.112,.265,.033),.076,10,.038)
    K.oval(b,"Seedlight",tip+V(-.112,.265,.033),.039,.063,.039)
end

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
        if i%2==0 then hydrophone(b) end
        box(b,"Saltplate",V(.919,-1.699,0),.384,.619,.72,.106,Q(0,0,-21),cinnabar)
        for j=-1,1 do
            box(b,"TideBronze",V(1.107,-1.734,j*.141),.113,.389,.064,.021,Q(0,0,-21))
        end
        b:Pop()
    end
    ring(b,"TideBronze",V(0,-1.369,0),1.297,.06,40)
    ring(b,"Seedlight",V(0,-2.086,0),.902,.039,32)
    return K.compile(b,"Caisson")
end

local function dial()
    local b=K.new()
    -- The twelve pickups correspond to the twelve positions of the tuner.
    pipe(b,"Copper",V(0,-.74,0),V(0,.897,0),.116,16)
    K.oval(b,"Gold",V.ZERO,.218,.676,.218,nil,nil,28)
    for s=-1,1,2 do
        local seat=V(0,.569*s,0)
        ring(b,"Beam",seat,.341,.027,36)
        pipe(b,"Ivory",seat,seat+V(0,.231*s,0),.368,24,.137)
        ring(b,"TideBronze",seat+V(0,.047*s,0),.346,.061,36)
        ring(b,"Saltplate",seat+V(0,.094*s,0),.3,.049,32)
        for j=0,2 do
            local y=s*(.25+j*.087)
            ring(b,"TideBronze",V(0,y,0),.226-j*.017,.024,28)
        end
        for j=0,11 do
            local q=Q(j*30,V.UP)
            box(b,"TideBronze",seat+q*V(0,.048*s,.408),.091,.18,.148,.022,q)
            box(b,"Seedlight",seat+q*V(0,.048*s,.487),.058,.099,.022,.009,q)
        end
    end
    for j=0,2 do
        local wire={}
        for k=0,22 do
            local t=k/22
            local r=.352+.178*sin(t*pi)
            local a=j*2*pi/3+t*3.65
            wire[k+1]=V(r*cos(a),1.131*t-.566,r*sin(a))
        end
        K.cable(b,"TideBronze",wire,.041,32,8)
        K.oval(b,"Beam",wire[12],.068,.068,.068)
    end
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
