-- Five plants descended from the seed vault. Their shapes recur in miniature on the lift.
local K=require "_proc.Kit"
local V,Q,C=Vector3,Quaternion,Color
local sin,cos,pi=math.sin,math.cos,math.pi
local sites={V(-17,26.47,-289),V(-41,29.778,-296),V(-84,-20.99,42),V(16,-14.7,68),V(-45,2.03,208)}
local form={
    -- height, girth, petals, tiers, open angle, ruffle, rim pigment, lamp, accent
    {1.27,.78,5,2,1.08,3,C(1,.24,.47),C(1,.83,.34),C(.94,.76,.78)},
    {1.58,.76,9,3,.63,5,C(1,.55,.16),C(1,.27,.095),C(.91,.18,.054)},
    {10.52,1.89,8,3,.88,11,C(.17,.87,.71),C(.08,.61,1),C(.55,.38,.98)},
    {5.41,1.61,17,2,1.15,7,C(.73,.22,.92),C(1,.48,.92),C(1,.73,.54)},
    {1.31,1.16,6,4,.63,2,C(1,.092,.04),C(1,.61,.19),C(.91,.21,.048)}
}
-- The spine, cupped lamina and serrated margins remain curved in profile at grazing angles.
local function lamina(b,root,yaw,l,w,angle,curl,bend,edge,stain,tip)
    local g=PlaneGeometry(1.,1.,8,21)
    g:Deform(function(x,y)
        local u=y+.5
        local width=math.max(.004,math.max(0,sin(u*pi))^.63)*(.61+.593*u+.069*sin(edge*3.46*u))
        local dz=l*(sin(angle+bend*u)-sin(angle))/bend+l*.06*math.max(0.,(u-.81)*5)^2
        local dr=l*(cos(angle)-cos(angle+bend*u))/bend+.03*u*u
        local fold=(math.abs(x)^1.16*.12+.071*x*sin(edge*3.1*u))*l*width
        return x*w*width+curl*l*u*u,dz+fold,dr
    end)
    g:ComputeVertexNormals()
    g:ApplyGradientColor({axis=V.FORWARD,from=0,to=l*.68,colorFrom=stain,colorTo=tip})
    b:Push(root,Q(0,yaw,0)):Add("Sepal",g):Pop()
end

local function bloom(id,f)
    local b=K.new()
    local rand=K.stream(9131*id)
    for layer=1,f[4] do
        local size=1.-.176*(layer-1)
        local count=f[3]
        for i=1,count do
            local a=(i+layer*.394)*360/count+rand(-3,3)
            local lean=f[5]-.231*(layer-1)+rand(-.063,.063)
            local offset=Q(0,a,0)*V(0,.064*layer,.072*size)
            lamina(b,offset,a,rand(.861,1.02)*size,(id==4 and .136 or .43)*size,
                lean,rand(-.211,.107),.924,f[6],layer%2==1 and f[9] or f[7],f[7])
        end
    end
    for i=1,18 do
        local a=i*137.513
        local d=Q(a,V.UP)*V.FORWARD
        local tip=d*rand(.106,.273)+V.UP*rand(.291,.602)
        K.cable(b,"Copper",{V.ZERO,d*.092+V.UP*.139,tip},.011,6,5)
        K.oval(b,i%2==0 and "Gold" or "Beam",tip,.019,.048,.019,Q(V.UP,tip:Normalized()),nil,7)
    end
    K.oval(b,"Gold",V(0,.162,0),.132,.168,.132,nil,nil,12)
    return K.compile(b,"Calyx"..id,{seed=351,groundHeight=.42,groundDarken=.16})
end

local function stalk(id,f)
    local b=K.new()
    local scale,height=f[2],f[1]
    local root=V(0,-height-.31,0)
    local bend=V(.17*scale,-height*.51,.073*scale)
    K.cable(b,"Emerald",{root,bend,V(-.068*scale,-height*.216,0),V.ZERO},.052*scale,19,8)
    local rand=K.stream(8643*id)
    for i=1,14 do
        local u=i/15.
        local length=math.min(height*.73,1.78*scale)*(1.-u*.631)
        local base=root:Lerp(V.ZERO,u)+V(.124,0,.064)*(scale*sin(u*pi))
        local pitch=u>.4 and .49 or .981
        lamina(b,base,137.513*i,length,.443*length,pitch,rand(-.21,.16),1.381,4,
            C(.018,.071,.064),id==5 and C(.41,.044,.008) or C(.24,.59,.204))
        if height>2. or i%2==0 then
            local a=Q(137.513*i,V.UP)*V.FORWARD
            K.cable(b,"Emerald",{base,base+a*.191*scale+V.UP*.21,root+a*scale*.514},.013*scale,12,5)
            if height>2 then K.oval(b,"Beam",base+a*.19*scale+V.UP*.24,.028,.049,.028,nil,nil,7) end
        end
    end
    if id==5 then
        local base=V(0,-height-.049,0)
        K.lathe(b,"Copper",{{.51,-.064},{.54,.08},{.496,.117},{.37,.117},{.347,.094},{.327,.05},{.017,.05}},base,24)
        K.ring(b,"Ember",base+V.UP*.078,.534,.01,18)
        for i=1,15 do
            local q=Q(0,i*24,0)
            if i%3==0 then
                K.oval(b,"Gneiss",base+q*V(.13,.067,0),.171,.137,.162,q,nil,8)
            end
            K.box(b,"Gunmetal",base+q*V(.49,.117,0),.087,.057,.093,.016,q)
        end
    end
    return K.compile(b,"Herb"..id)
end

---@param scene Scene
return function(scene)
    local samples=scene:CreateChild("Herbarium")
    local lift=scene:GetChild("Lift",true)
    for i,f in ipairs(form) do
        local bud=bloom(i,f)
        local arm=K.limits(K.attach(samples,stalk(i,f),"Plant"..i,sites[i]+V.UP*f[1]),89,49)
        local n=K.limits(K.attach(arm,bud,"Petals",V.ZERO,Q(-7,15*i,7),V.ONE*f[2]),97,56)
        local l=n:CreateComponent("Light")
        l.color=f[8]
        l.brightness=(i==3 or i==4) and 5.86 or (i==5 and 2.04 or .763)
        l.range=f[2]*3.12
        l.sourceRadius=f[2]*.26
        l.volumetricFogIntensity=.72
        l.drawDistance=37.1
        local pos=Q(0,58+i*24,0)*V(0,.128,1.93)
        local gift=K.limits(K.attach(lift,bud,"Gift"..i,pos,Q(6,i*42,-11),V.ONE*.39),28,28)
        gift.enabled=false
    end
end
