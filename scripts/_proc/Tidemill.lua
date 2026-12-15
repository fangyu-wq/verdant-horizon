-- A road span hangs by the surviving truss. The tunnel is a split basalt tube that the
-- archivists fitted with a tidal turbine and an inclined cable conveyor.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi
local box,beam,pipe,ring=K.box,K.beam,K.pipe,K.ring
local T={}

function T.collapse(root)
    local b=K.new()
    local rand=K.stream(413)
    local center=V(-1.23,-10.38,141.63)
    local skew=Q(33.7,-4,8.6)
    local function to(x,y,z) return center+skew*V(x,y,z) end
    for side=-1,1,2 do
        local start=V(side*5.26,-2.1,118.27)
        local joint=V(side*5.7,-4.1,124.62)
        local anchor=to(side*4.4,-1,-7.7)
        beam(b,"Steel",start,joint,.83,1.53,.093)
        beam(b,"Copper",joint,anchor,.91,.98,.08)
        beam(b,"Steel",start-V(0,2,.2),anchor-V(0,.45,0),.49,.89,.071)
        pipe(b,"Gunmetal",joint-V.RIGHT*1.06,joint+V.RIGHT*1.06,.694,14)
        K.cable(b,"Rubber",{V(side*5.61,-.4,119),V(side*5.86,-5.8,124),V(side*5.47,-7.77,128),anchor},.17,21)
        K.cable(b,"Steel",{V(side*7.01,5,100),V(side*6.89,-1.48,118),to(side*5.42,1.4,-4.63)},.143,19)
    end
    b:Push(center,skew)
    for s=-1,1,2 do
        local x=4.33*s
        box(b,"Steel",V(x,-1.051,-.22),.93,.64,17.9,.073)
        box(b,"Emerald",V(x,-1.36,-.26),1.16,.19,17.86,.04)
        pipe(b,"Copper",V(x-s*.76,-1,-8.8),V(x-s*.76,-1,8.3),.213,10)
        for j=0,3 do
            local z=j*4.17-7
            box(b,"Steel",V(5.42*s,.892,z),.68,.37,4.03,.07)
            local tilt=Q(-11*j,0,17*s)
            box(b,"Ivory",V(s*5.28,1.49,z),.29,1.51,.5,.069,tilt)
            box(b,"Amber",V(3.39*s,.713,z),.123,.09,2.85,.021)
        end
        for i=1,3 do
            local a=V(s*4.42,-1.15,rand(-4.8,6.9))
            local len=rand(1.63,4.91)
            local c=a+V(s*.38,-len,.39*len)
            K.cable(b,i==1 and "Copper" or "Rubber",{a,a+V(.079*s,-.9,.26),c,c+V(.53*s,-.17,1.46)},.077,18)
            pipe(b,"Steel",c,c+V(.5*s,-.23,1.01),.094,7)
        end
    end
    for i=-2,2 do
        local x=i*2.19
        local f=rand(5.41,9.05)
        local z0=rand(-9.26,-7.8)
        local a=rand(-.08,.04)
        box(b,"DeckStone",V(x,a,(f+z0)*.5),2.139,1.38,f-z0,.141,Q(rand(-.9,1.45),0,rand(-2.2,2.36)))
        local p=V(x,-.88,-8.42)
        box(b,"Gunmetal",V(x,-.76,(f+z0)*.5),.36,.34,f-z0+.31,.039)
        for n=1,4 do
            local h=V(rand(-.81,.81),rand(-.21,.62),0)
            pipe(b,"Copper",p+h,p+h+V(rand(-.39,.43),rand(-.44,.53),-rand(.8,2.32)),.047,6)
            local m=V(x,0,f)+h
            pipe(b,"Steel",m,m+V(rand(-.28,.28),rand(-.73,.61),rand(.56,1.94)),.059,6)
        end
    end
    for j=0,6 do
        local z=-7.58+2.31*j
        box(b,"Steel",V(0,-1.198,z),9.02,.44,.58,.076)
        box(b,"Emerald",V(0,-1.431,z),7.11,.064,.33,.012)
        for s=-1,1,2 do
            beam(b,"Copper",V(s*.53,-1.21,z),V(3.83*s,-1.26,z+1.9),.18,.22,.032)
            if (j+s*3)%3>0 then
                box(b,j%2==1 and "Gold" or "Beam",V(s*2.48,-1.471,z),.93,.059,.11,.011)
            end
        end
    end
    b:Pop()
    local node=K.limits(K.place(root,b,"Fall"),235,174)
    local n=node:CreateChild("Subdeck")
    n.position=to(-2.49,-4.2,3.84)
    local l=n:CreateComponent("Light")
    l.color,l.brightness,l.range=Color(.13,.81,.91),27.4,12.8
    l.sourceRadius=1.48
    l.drawDistance=54.
end

local function tube(root,stone)
    local b=K.new()
    local rand=K.stream(3738)
    for side=-1,1,2 do
        for i=-1,16 do
            local z=i*3.93
            for j=0,2 do
                local p=V(side*rand(7.92,9.36),-13.4+j*4.94+rand(-1.71,1.38),z+rand(-1,1))
                local g=stone(10,8,rand(.1,12),j==1)
                g:Scale(rand(1.8,3.24),rand(2.41,5.86),rand(2.74,4.36))
                K.add(b,j==0 and "Gneiss" or "Basalt",g,p,Q(rand(-25,26),rand(-13,19),side*rand(-6,15)))
            end
            if i<12 then
                local g=stone(11,9,rand(.14,12),false)
                g:Scale(rand(3,6),rand(2.4,3.82),rand(2.61,6.26))
                K.add(b,"Basalt",g,V(side*5.37,-.64,z),Q(0,rand(-60,60),side*rand(-17,26)))
            end
            local slot=V(side*rand(5.92,7.09),-10.71+rand(-3.2,3.8),z)
            for j=1,4 do
                local p=slot+V(-side*rand(.41,1.2),rand(-.45,.31),rand(-.86,.91))
                local q=p+V(-side*rand(.16,.63),rand(.21,1.37),rand(-.41,.56))
                pipe(b,"Emerald",p+V(side*.83,0,0),q,.078,5,.021)
                K.oval(b,j%4==1 and "Plasma" or "Beam",q,.058,.136,.082,nil,nil,7)
            end
        end
    end
    K.limits(K.place(root,b,"PillowLava"),123,86)
end

-- Rim drive: the blades run between two fixed bearing races. The middle
-- stays open all the way through, including the triangle collision mesh.
local function runner()
    local b=K.new()
    ring(b,"TideBronze",V.ZERO,5.69,.143,64,V.FORWARD)
    ring(b,"Steel",V.ZERO,3.65,.128,64,V.FORWARD)
    for j=0,10 do
        b:Push(V.ZERO,Q(j*360/11,V.FORWARD))
        local function foil(t,x,z)
            local r=3.56+2.23*t
            local a=.51*t*t-.22+(.116+.032*t)*x
            return V(r*sin(a),r*cos(a),x*(.39-.164*t)+.114*z-.095*sin(pi*t))
        end
        local blade=SphereGeometry(1,12,18)
        blade:Deform(function(x,y,z)
            local q=foil(.5+.5*y,x,z)
            return q.x,q.y,q.z
        end)
        blade:ComputeVertexNormals()
        K.add(b,"Saltplate",blade,V.ZERO,nil,j%4==1 and Color(1,.14,.043) or nil)
        local edge={}
        for k=0,12 do
            local t=.5-.5*cos(k*pi/12)
            edge[#edge+1]=foil(t,-sin(k*pi/12),0)
        end
        K.cable(b,"TideBronze",edge,.042,16,6)
        local hub=foil(0,0,0)
        pipe(b,"Steel",hub-V.FORWARD*.25,hub+V.FORWARD*.23,.217,12)
        pipe(b,"TideBronze",hub-V.FORWARD*.28,hub-V.FORWARD*.24,.156,10)
        if j%4==1 then ring(b,"Beam",V(0,0,-.124),3.65,.032,7,V.FORWARD,83,17) end
        b:Pop()
    end
    return K.compile(b,"MillRunner")
end

local function housing(b,p)
    for s=-1,1,2 do
        local face=p+V.FORWARD*(s*.64)
        ring(b,"Copper",face,5.94,.19,64,V.FORWARD)
        ring(b,"Steel",face,3.41,.189,64,V.FORWARD)
        -- Keep the guard pitch below the swimmer's diameter on both faces.
        for j=1,3 do
            ring(b,"Steel",face,3.41+j*.6325,.035,64,V.FORWARD)
        end
        for j=0,5 do
            local q=Q(j*60,V.FORWARD)
            local r=q*V.UP
            local pivot=face+r*5.52
            ring(b,"Beam",face+V.FORWARD*(s*.174),3.395,.046,14,V.FORWARD,j*60+105,30)
            K.strut(b,"Gunmetal",pivot,face+q*V(.79,3.294,0),.252,.28,.064)
            beam(b,"Copper",pivot,face+q*V(-.684,3.314,0),.098,.14,.023)
            local collar=face+q*V(.79,3.294,s*.164)
            pipe(b,"Copper",collar,collar+V(0,0,s*.171),.221,12,.148)
            pipe(b,"Gold",collar+V(0,0,s*.161),collar+V(0,0,s*.183),.071,6)
            pipe(b,"Steel",pivot,pivot+V(0,0,s*.452),.479,14,.371)
            pipe(b,"Emerald",pivot+V(0,0,s*.447),pivot+V(0,0,s*.58),.297,12,.245)
            ring(b,"Beam",pivot+V(0,0,s*.443),.323,.027,20,V.FORWARD)
            pipe(b,"Gold",pivot+V(0,0,s*.577),pivot+V(0,0,s*.6),.102,6)
            K.milled(b,"Steel",face+r*6.11,1.074,1.344,.91,.17,q)
            for k=-1,1 do
                local f=face+q*V(.242*k,6.088,s*.477)
                box(b,"Copper",f,.125,.787,.172,.035,q)
            end
        end
    end
    ring(b,"Emerald",p,3.315,.114,64,V.FORWARD)
    for j=0,23 do
        local q=Q(15*j,V.FORWARD)
        pipe(b,"Steel",p+q*V(0,3.39,-.64),p+q*V(0,3.39,.64),.054,7)
    end
end

local function turbine(root)
    local b=K.new()
    local rand=K.stream(3324)
    local stations={}
    for i=0,4 do
        local p=V(0,-9.56,1.66+i*9.82)
        ring(b,"Steel",p,6.63,.491,48,V.FORWARD)
        ring(b,"Copper",p+V.FORWARD*.344,6.38,.13,48,V.FORWARD)
        for j=0,11 do
            local a=j*30
            local r=Q(a,V.FORWARD)
            local axis=r*V.UP
            local q=p+axis*6.18
            box(b,"Emerald",q,2.471,.327,.927,.056,r)
            K.milled(b,"Gunmetal",q+axis*.13,1.27,.751,1.07,.088,r)
            if (j+2*i)%5~=1 then
                if j%3==0 then
                    box(b,"Gold",q-axis*.271-V.FORWARD*.429,.541,.121,.291,.024,r)
                else ring(b,"Beam",p,5.97,.038,7,V.FORWARD,a+82,16) end
            end
            if i==0 or i==4 then
                pipe(b,"Steel",p+axis*6.81,p+axis*8.81,.25,10,.14)
            end
        end
        if i%2==0 then
            housing(b,p)
            stations[#stations+1]=p
        end
        for s=-1,1,2 do
            if i<4 then
                for n=1,3 do
                    local st=p+V(5.07*s,3.04-.22*n,.14)
                    local ed=st+V(0,0,9.88)
                    local center=(st+ed)*.5+V(-s*rand(.017,.55),-rand(.43,2.69),rand(-.92,.66))
                    K.cable(b,n==3 and "Copper" or "Gunmetal",{st,center,ed},n==2 and .107 or .063,14)
                end
                local r=p+V(s*4.91,-3.24,0)
                pipe(b,"Steel",r,r+V.FORWARD*9.9,.27,10)
                pipe(b,"Emerald",r-V.UP*.493,r-V.UP*.493+V.FORWARD*9.78,.161,9)
            end
        end
        do
            local n=root:CreateChild("AbyssLight"..i)
            n.position=p+V(i%2==0 and -2.72 or 2.65,1.18,-3.84)
            local l=n:CreateComponent("Light")
            l.lightType=LIGHT_POINT
            l.color=i%2==0 and Color(.09,.77,.92) or Color(1,.392,.072)
            l.range=15.81
            l.brightness=52.6
            l.sourceRadius=1.1
            l.drawDistance=76
            l.volumetricFogIntensity=.26
        end
    end
    local housingFinishes={Steel="RaceSteel",Copper="RaceBronze",Gunmetal="RaceIron"}
    local casing=K.limits(K.place(root,b,"TidalRings",nil,nil,housingFinishes),138,98)
    local wheel=runner()
    for i,p in ipairs(stations) do
        K.limits(K.attach(casing,wheel,"Impeller"..i,p),116,75)
    end
end

local function conveyor(root)
    local b=K.new()
    local r=Q(-43,0,0)
    b:Push(V(0,-6.758,55.342),r)
    for j=-13,13 do
        local z=j*.88
        local offset=j%3==1 and .09 or .046
        box(b,"Steel",V(0,.798,z),4.65,.107,.842,.039)
        box(b,"Grate",V(0,.852,z),3.23,.032,.72,.009)
        for s=-1,1,2 do
            box(b,"Gunmetal",V(s*1.919,.871,z),.335,.062,.637,.013)
            if j%3==1 then
                box(b,"Amber",V(s*1.924,.911,z),.131,.034,.39,.008)
            end
            box(b,"Obsidian",V(s*4.212,.811,z),2.7,offset,.683,.014)
        end
    end
    for s=-1,1,2 do
        box(b,"Copper",V(s*2.72,.841,0),.27,.31,23.74,.054)
        for j=-3,3 do
            local z=j*3.36
            local p=V(s*3.18,1.31,z)
            K.milled(b,"Steel",p,.65,1.328,.85,.128)
            box(b,"Copper",p+V.UP*.376,.72,.36,.947,.06)
            box(b,"Beam",p+V(0,.296,-.496),.44,.136,.082,.014)
            if j>-3 then
                local a=p+V.UP*.512
                K.cable(b,"Rubber",{a,a+V(0,-.44,-1.67),a+V(0,0,-3.36)},.088,8)
            end
        end
    end
    b:Pop()
    for s=-1,1,2 do
        local p=V(s*3.94,2.1,63.81)
        pipe(b,"Steel",p,p+V(0,5.28,0),.472,12)
        pipe(b,"Copper",p+V(0,.512,0),p+V(0,4.44,0),.547,12)
        box(b,"Ivory",p+V(0,2.57,-.34),.87,3.13,.81,.162)
        box(b,"Gold",p+V(0,2.57,-.776),.168,2.43,.116,.023)
        beam(b,"Steel",p+V(0,4.38,0),V(0,7.92,63.6),.48,1.26,.06)
        local n=root:CreateChild("PortLight")
        n.position=p+V(-s*.4,1.,-2.8)
        local l=n:CreateComponent("Light")
        l.lightType=LIGHT_POINT
        l.color=Color(1,.52,.14)
        l.brightness=4.3
        l.range=9.
        l.drawDistance=55.
    end
    local n=root:CreateChild("AmberGuide")
    n.position=V(-2.05,-1.35,54.43)
    local l=n:CreateComponent("Light")
    l.color,l.brightness,l.range=Color(.94,.388,.107),37.,12.47
    l.sourceRadius=.69
    l.drawDistance=72.
    local guideFinishes={Steel="WinchSteel",Copper="WinchBronze",Ivory="WinchEnamel"}
    K.limits(K.place(root,b,"Tread",nil,nil,guideFinishes),96,74)
end

function T.channel(root,stone)
    tube(root,stone)
    turbine(root)
    conveyor(root)
end
return T
