-- An ancient optical annealing kiln. The circular floor, cranes and heliograph have a common axis.
local K=require "_proc.Kit"
local V=Vector3
local Q=Quaternion
local pi,cos,sin=math.pi,math.cos,math.sin
local box,beam,pipe,ring=K.box,K.beam,K.pipe,K.ring
---@return Vector3,Vector3,Quaternion
local function radial(degrees)
    local yaw=Q(degrees,V.UP)
    return yaw*V.FORWARD,yaw*V.RIGHT,yaw
end
local function assembly(root,b,name,p)
    return K.limits(K.place(root,b,name,p),116,90)
end

local function dial(root)
    local b=K.new()
    local reset=K.stream(3349)
    -- The floor stays almost flush, including the movable lift.
    for k,r in ipairs({3.1,3.47,6.66,11.53,16.08,20.07,23.1}) do
        ring(b,k%2==0 and "Copper" or "Steel",V(0,-.09,0),r,.153,96)
        if k==1 or k==4 or k==6 then ring(b,"Ember",V(0,.014,0),r+.176,.022,96) end
    end
    for i=0,47 do
        local d,t,q=radial(i*7.5)
        for j=0,2 do
            local u,v=({6.82,11.82,16.23})[j+1],({11.37,15.94,19.94})[j+1]
            local inner=V(0,reset(.011,.032),0)
            local su,sv=u*.0652-.013,v*.0652-.01
            K.plate(b,((i+j)%11==2 and "Gunmetal" or "Obsidian"),
                d*u-t*su+inner,d*v-t*sv+inner,d*v+t*sv+inner,d*u+t*su+inner,V(0,.2,0))
        end
        box(b,"Steel",d*14,.058,.082,12.69,.014,q)
        box(b,"Copper",d*5.1,.062,.12,2.29,.02,q)
        if i%4==0 then
            box(b,"Ember",d*8.22+V(0,.058,0),.09,.034,2.55,.015,q)
            box(b,"Copper",d*12.8+V(0,.04,0),.37,.06,.87,.017,q)
            box(b,"Gold",d*12.8+V(0,.073,0),.13,.017,.45,.005,q)
            for s=-1,1,2 do
                box(b,"Steel",d*17.99+t*.2*s+V(0,.025,0),.31,.115,2.75,.034,q)
            end
            box(b,"Plasma",d*17.99+V(0,.045,0),.087,.055,2.4,.012,q)
        end
        box(b,"Grate",d*21.47,.87,.084,2.37,.03,q)
        box(b,"Steel",d*21.47+t*.6,.14,.118,2.58,.02,q)
    end
    assembly(root,b,"Dial")
    local c=K.new()
    pipe(c,"Gunmetal",V(0,-.64,0),V(0,.065,0),3.03,48)
    pipe(c,"Obsidian",V(0,.048,0),V(0,.115,0),2.46,36)
    ring(c,"Beam",V(0,.086,0),2.65,.041,48)
    for i=0,5 do
        local d,t=radial(i*60)
        beam(c,"Copper",V(0,.124,0)+d*.66-t*.3,V(0,.124,0)+d*1.92,.1,.046,.012)
        beam(c,"Copper",V(0,.124,0)+d*.66+t*.3,V(0,.124,0)+d*1.92,.1,.046,.012)
    end
    for i=0,23 do
        local d,t,q=radial(i*15)
        box(c,"Copper",d*2.33+V.UP*.091,.021,.133,.33,.007,q)
        if i%2==0 then
            box(c,"Amber",d*2.33+V.UP*.162,.029,.021,.247,.005,q)
            K.ring(c,"Steel",d*2.838+V.UP*.051,.118,.021,10)
        end
    end
    ring(c,"Copper",V(0,.107,0),2.045,.031,64)
    local lift=assembly(root,c,"Lift")
    for s=-1,1,2 do
        local rim=lift:CreateChild("Skywell"..s)
        rim.position=V(1.94*s,1.42,-1.47)
        local fill=rim:CreateComponent("Light")
        fill.color=s==1 and Color(.093,.86,1) or Color(1,.472,.18)
        fill.range=5.86
        fill.brightness=0.
        fill.sourceRadius=.63
        fill.specularIntensity=.317
        fill.volumetricFogIntensity=1.74
    end
end

local function ovens(root)
    local g=K.stream(657)
    local b=K.new()
    for i=0,23 do
        if i~=12 then
            local d,t,q=radial(i*15)
            local yaw=q*Q(-12,0,0)
            local arm=d*26.8
            local height=g(9.8,18)
            box(b,"Gunmetal",arm+V(0,1.03,0),5.3,2.05,4.12,.16,q)
            box(b,"Obsidian",arm+V(0,2.44,0),4.47,1.13,2.64,.21,q)
            for j=0,3 do
                box(b,"Steel",arm+V(0,.38+j*.43,0)-d*2.05,3.41,.14,.464,.05,q)
            end
            for s=-1,1,2 do
                local a=arm+t*1.87*s+V(0,1.46,0)
                local h=a+V(0,height,0)-d*(height*.186)
                beam(b,"Copper",a,h,.34,.61,.078)
                box(b,"Steel",h,1.05,1.9,1.32,.18,yaw)
                K.cable(b,"Rubber",{h,h+t*1.8*s-d*1.5+V(0,2,0),d*20+t*2.8*s+V(0,20,0),d*21+t*1.91*s+V(0,29,0)},.157)
                if i%2==0 then
                    local start=d*28.1+t*3.17*s+V(0,2,0)
                    pipe(b,"Ember",start,start+V(0,height+6,0)-d*1.4,.26,8)
                    pipe(b,"Copper",start+t*.42*s,start+t*.51*s+V(0,height+6,0)-d*1.4,.19,7)
                end
            end
            if i%2==1 then
                local p=d*23.71
                for k=1,6 do
                    local stage=p+V(0,3.85+k*2.86,0)-d*k*.53
                    box(b,"Steel",stage,4.51,1.02,1.48,.108,yaw)
                    box(b,"Obsidian",stage+V(0,.23,0)-d*.32,3.9,.72,.99,.09,yaw)
                    box(b,k==2 and "Ember" or "Copper",stage-d*.848,2.72,.13,.18,.035,yaw)
                end
            end
            local a=d*20+V(0,22,0)
            local z=d*12+V(0,34,0)
            beam(b,"Steel",a,z,2.58,1.36,.19)
            box(b,"Gunmetal",a,3.21,2.65,2.03,.23,q)
            pipe(b,"Copper",a-t*1.82,a+t*1.82,.68,16)
            box(b,"Plasma",a-d*1.11,2.75,.125,.21,.04,q)
            for s=-1,1,2 do
                K.cable(b,"Steel",{z+t*.89*s,a+t*1.67*s-d*2.62,d*17+t*.58*s+V(0,14,0)},.077,10,5)
            end
        end
    end
    for i,r in ipairs({17,14,12,11}) do
        local y=25+2.56*i
        ring(b,"Steel",V(0,y,0),r,.63,64)
        ring(b,i==3 and "Beam" or "Copper",V(0,y-.67,0),r-.28,.163,64)
    end
    assembly(root,b,"Tuyeres")
end

local function instrument(root)
    -- A bearing surrounds the last seed. Three independently animated nested gyroscopes.
    local b=K.new()
    local pivot=V(0,9.31,20.7)
    for s=-1,1,2 do
        local foot=V(s*8.41,0,20.2)
        beam(b,"Steel",foot,V(s*10.2,11,21),2.86,3,.24)
        beam(b,"Copper",foot-V(0,0,1.5),V(s*9.83,10,19.8),.47,.43,.095)
        box(b,"Obsidian",foot+V(0,.71,0),4.52,2.77,5.45,.25)
        for k=1,5 do
            local p=pivot+V(s*(6+k*.8),0,0)
            pipe(b,k%2==0 and "Copper" or "Gunmetal",p,p+V(.86*s,0,0),1.11+k*.23,24)
        end
        local tip=pivot+V(s*7,0,-1)
        for j=1,4 do
            local high=V(s*(6.12+j*.78),19+j*.85,22.75)
            K.cable(b,"Gunmetal",{tip,tip+V(s*j*.36,6,1),high,V(5.6*s+j,32,12)},.185,19,7)
        end
    end
    for i=0,21 do
        local a=i*pi/11
        local d=V(sin(a),cos(a),0)
        local q=Q(-a*180/pi,V.FORWARD)
        box(b,"Obsidian",pivot+d*7.58,1.73,1.85,1.76,.16,q)
        box(b,"Copper",pivot+d*8.6,1.39,1.14,1.17,.15,q)
        box(b,"Flux",pivot+d*7.67-V(0,0,.91),.22,.71,.185,.044,q)
    end
    ring(b,"Copper",pivot,6.9,.51,64,V.FORWARD)
    ring(b,"Ember",pivot-V(0,0,.63),6.76,.14,72,V.FORWARD)
    -- The control lectern is reachable from the arena with the gate behind it.
    local foot=V(0,0,14.1)
    K.lathe(b,"Gunmetal",{{1.6,0},{1.6,.3},{.77,.46},{.42,.86},{.42,1.17},{.94,1.27},{.94,1.41},{0,1.41}},foot,18)
    ring(b,"Gold",foot+V(0,1.3,0),.96,.051,24)
    K.oval(b,"Beam",foot+V(0,1.58,0),.25,.29,.25)
    assembly(root,b,"Armature")
    for j=1,3 do
        local axis=K.new()
        local r=6.99-1.47*j
        ring(axis,"Steel",V.ZERO,r,.316,56,V.FORWARD)
        ring(axis,"Flux",V.ZERO,r-.26,.096,56,V.FORWARD)
        ring(axis,"Copper",V(0,0,.39),r-.21,.13,56,V.FORWARD)
        for i=0,11 do
            local a=i*pi/6
            local q=Q(-a*180/pi,V.FORWARD)
            local d=V(sin(a),cos(a),0)
            box(axis,"Copper",d*r,.56,.94,1.12,.122,q)
            box(axis,"Gold",d*r-V(0,0,.56),.27,.52,.084,.023,q)
        end
        local node=assembly(root,axis,"Rotor"..j,pivot)
        node.rotation=Q(15*j,-19*j,3*j)
    end
    local core=K.new()
    K.oval(core,"Flux",V.ZERO,1.45,1.45,1.45,nil,nil,32)
    K.oval(core,"DiaGlass",V.ZERO,1.81,1.81,1.81,nil,nil,32)
    assembly(root,core,"Heart",pivot)
    local n=root:CreateChild("Igniter")
    n.position=pivot-V(0,.46,3.35)
    local l=n:CreateComponent("Light")
    l.lightType=LIGHT_POINT
    l.color=Color(1,.207,.051)
    l.range,l.brightness=21,17
    l.sourceRadius=1.45
    l.volumetricFogIntensity=1.05
    l.drawDistance=94
end

return function(root)
    dial(root)
    ovens(root)
    instrument(root)
end
