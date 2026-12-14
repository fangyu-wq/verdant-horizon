-- The irrigation mains still work. Three broken outlets in the greenhouse frame
-- discharge over the footings. The same impact positions feed the foam field on Sea.
local K=require "_proc.Kit"
local V,Q,C=Vector3,Quaternion,Color
local sin,cos,pi=math.sin,math.cos,math.pi

-- A ceramic-lined distributor with an inspection rail, tie rods and return pipe.
local function distributor(b,p,out,w)
    local q=Q(V.FORWARD,out)
    local function at(x,y,z) return p+q*V(x,y,z) end
    K.box(b,"Steel",at(0,-.94,-3.53),w+1.76,1.24,8.08,.168,q)
    K.box(b,"Copper",at(0,-.41,-3.72),w+1.13,.61,8.33,.128,q)
    K.box(b,"Steel",at(0,.87,-2.82),w+1.06,1.58,4.62,.192,q)
    K.box(b,"Gunmetal",at(0,.27,-.44),w,.74,.18,.084,q)
    K.box(b,"Ivory",at(0,1.48,-2.54),w+1.54,.6,5.01,.154,q)
    K.box(b,"Beam",at(0,1.22,-.13),w*.83,.083,.12,.024,q)
    for s=-1,1,2 do
        local x=s*(w*.5+.366)
        K.box(b,"Ivory",at(x,.08,-3.28),.67,2.13,7.61,.14,q)
        K.pipe(b,"Steel",at(x,-1.,-.32),at(x*.31,-4.18,-7.04),.376,12,.617)
        K.beam(b,"Copper",at(x,-1.16,-6.64),at(x*.35,-5.87,-9.8),.52,.58,.066)
        for j=0,2 do
            K.pipe(b,"Copper",at(x,.8,-1.21-1.76*j),at(x,2.56,-1.21-1.76*j),.093,8)
        end
        K.pipe(b,"Steel",at(x,2.56,-.91),at(x,2.56,-5.27),.081,8)
        K.pipe(b,"Steel",at(x*.53,.55,-2.97),at(x*.56,2.37,-7.88),.672,12)
        K.ring(b,"Copper",at(x*.548,1.85,-6.48),.746,.12,18,out)
        K.cable(b,"Rubber",{at(x,-.57,-.81),at(x+.14*s,-2.29,-.84),
            at(x+.52*s,-3.16,-1.31),at(x+.21*s,-2.96,-2.81),at(x,-.41,-3.82)},.097)
    end
    for j=-2,2 do K.box(b,"Copper",at(j*w*.189,.196,-.23),.135,.66,.41,.037,q) end
end

---@param p Vector3
---@param out Vector3
local function channel(root,p,out,distance,width,id)
    local geo={}
    local rand=K.stream(18457+id*771)
    local fall=p.y
    local time=math.sqrt(2.*fall/9.81)
    local speed=distance/time
    local side=V.UP:CrossProduct(out)
    -- Parameter along the sheet is time of flight, not normalized height.
    -- The mouth is thin. Small differences in velocity spread it into separate ropes.
    local function sheet(x,w,advance,veer,seed,volume)
        local strip=PlaneGeometry(1,1,9,34)
        strip:Deform(function(u,v)
            local t=(.5-v)*math.sqrt(1.+2.6/fall)*time
            local flow=seed*4.+3.41*u
            local depth=.092*cos(1.34*t+flow*5.)+.056*sin(9.*u+seed*73.)
            local y=.32*volume-4.905*t*t+depth
            local z=t*(speed+advance+.096*sin(3.*flow))-.053
            local s=x+u*w*(1.+.127*t)+t*(veer+.024*sin(3.*t+flow))
            local point=side*s+out*z
            return point.x,y,point.z
        end)
        strip:SetVertexColor(C(fall/80.,seed,volume,1.))
        strip:ComputeVertexNormals(true)
        geo[#geo+1]=strip
    end
    sheet(0,width,.0,.0,.161,.684)
    for j=0,6 do
        sheet((j-3)*width/7.5,rand(.135,.275)*width,rand(-.41,.42),rand(-.174,.217),
            rand(.12,.95),rand(.32,.8))
    end
    for j=1,5 do
        sheet(rand(-.46,.46)*width,width*rand(.048,.109),rand(-.84,.77),
            rand(-.223,.24),rand(.04,.977),rand(.32,.54))
    end
    -- Centres for short-lived puffs in the spindrift. Encode launch azimuth
    -- in red, lifetime phase in green. The shader moves the cloud and turns
    -- only the footprint towards the camera. Positions stay in world space.
    local pool=out*distance-V.UP*fall
    local radius=width*.578+2.63
    for j=1,47 do
        local az=2.39996*j
        local r=radius*rand(.043,.675)
        local arc=PlaneGeometry(1,1,1,1)
        local mid=pool+V(sin(az)*r,rand(-.76,.52),cos(az)*r)
        arc:Deform(function(x,y)
            local pos=mid+V(.024*x,.024*y,0.)
            return pos.x,pos.y,pos.z
        end)
        arc:SetVertexColor(C((az/(2*pi))%1.,rand(),.992,1.))
        arc:ComputeVertexNormals(true)
        geo[#geo+1]=arc
    end
    -- Beads in the backwash, distributed over an annulus around the jet.
    for j=1,128 do
        local az=2.39996*j+.14*id
        local dir=V(sin(az),0,cos(az))
        local r=rand(.135,.67)*radius
        local s=rand(.059,.189)
        local bead=PlaneGeometry(1,1,1,1)
        local spin=Q(rand(-80,80),V.UP)
        bead:Deform(function(x,y)
            local pos=pool+dir*r+spin*V(s*x,1.24*s*y,0.)
            return pos.x,pos.y,pos.z
        end)
        bead:SetVertexColor(C((az/(2*pi))%1.,rand(),.886,1.))
        bead:ComputeVertexNormals(true)
        geo[#geo+1]=bead
    end
    local model=assert(MergeGeometries(geo,false)):ToModel()
    local key="Cataract"..id
    local path="Models/"..key..".mdl"
    assert(model:Save(K.root..path),path)
    local n=root:CreateChild(key)
    n.position=p
    local impact=n.worldPosition+pool
    n:SetVar("Basin",Variant(V(impact.x,impact.z,radius)))
    local draw=n:CreateComponent("StaticModel")
    draw.model=assert(cache:GetResource("Model",path))
    draw.material=assert(cache:GetResource("Material","Materials/Rill.xml"))
    draw.viewMask=1
    draw.drawDistance=2311.
    draw.castShadows=false
end

---@param root Node
---@param rib fun(i:number,j:number,dr?:number):Vector3
return function(root,rib)
    local b=K.new()
    local function tap(id,i,j,distance,width)
        local p=rib(i,j,7.7)
        local out=(p-rib(i,j)):Normalized()
        distributor(b,p,out,width)
        channel(root,p,out,distance,width,id)
    end
    tap(1,13,5,21.7,6.46)
    tap(2,19,4,18.0,4.16)
    tap(3,16,1.5,10.5,2.79)
    K.place(root,b,"Irrigation")
end
