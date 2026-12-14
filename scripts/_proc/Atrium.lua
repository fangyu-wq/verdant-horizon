-- Tidal Seed Archive, aisle 07. A double-height gallery with glass growing cabinets, a projection well
-- and unobstructed submerged side aisles around the screen.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local box,beam,pipe,ring=K.box,K.beam,K.pipe,K.ring
local sin,cos,pi=math.sin,math.cos,math.pi

local function botanicals(b)
    local scatter=K.stream(8899)
    for side=-1,1,2 do
        for i=0,5 do
            local p=V(side*(8.56+scatter(-.6,.84)),.02,-15+i*6.12)
            local r=scatter(.75,1.3)
            local h=scatter(2.73,5.84)
            pipe(b,"Steel",p,p+V(0,.67,0),r+.39,12,r+.1)
            pipe(b,"Copper",p+V(0,.58,0),p+V(0,1.07,0),r,12,r*.72)
            ring(b,i%3==0 and "Gold" or "Beam",p+V(0,1,0),r*.75,.057,18)
            if (i+side)%4~=0 then
                pipe(b,"DiaGlass",p+V(0,1,0),p+V(0,h,0),r*.712,16,r*.61)
                pipe(b,"Steel",p+V(0,h,0),p+V(0,h+.44,0),r*.75,16,r*.54)
                ring(b,"Copper",p+V(0,h,0),r*.71,.086,18)
                for k=0,2 do
                    local d=V(sin(k*2.094),0,cos(k*2.094))
                    pipe(b,"Steel",p+d*(r*.72)+V(0,.71,0),p+d*(r*.61)+V(0,h,0),.063,6)
                end
            end
            -- The last viable seeds are still warm.
            for j=0,4 do
                local a=j*2.401+i
                local d=V(sin(a),0,cos(a))
                local tip=p+d*scatter(.13,.38)+V(0,1.38+(h-1.71)*j*.22,0)
                pipe(b,"Emerald",p+V(0,.91,0),tip,.061,7,.033)
                K.oval(b,(i%4==0 and "Ember" or "Beam"),tip,.138,.235,.139,Q(21,0,47*d.x),nil,10)
            end
        end
    end
end

local function eaves(b)
    local rand=K.stream(878)
    for j=-3,3 do
        local z=j*6
        for s=-1,1,2 do
            local p=V(11.86*s,.96,z)
            local top=V(8*s,11.04,z)
            local tilt=Q(0,0,s*20)
            box(b,"Steel",p,1.77,2.16,2.51,.14)
            box(b,"Copper",p+V(0,.97,0),1.96,.36,2.72,.078)
            for k=1,3 do
                local a=p+(top-p)*(.26*k)
                box(b,"Steel",a,1.48,.62,1.81,.1,tilt)
                box(b,"Copper",a+V(0,-.18,0),1.48,.1,1.91,.022,tilt)
            end
            box(b,"Gunmetal",top,2.45,1.45,1.93,.21)
            pipe(b,"Copper",top,top+V(-s*3.16,-.7,0),.28,9,.18)
            beam(b,"Steel",top+V(0,-2.31,0),top+V(-s*3.43,.17,0),.42,.51,.068)
            if j<3 then
                local front=top+V(0,0,.26)
                box(b,"Steel",front+V(0,.39,2.68),.76,1.23,6.1,.119)
                if j%2~=0 or s==1 then
                    local e=V(0,0,5.57)
                    local d=V(3.36*s,-9.47,0)
                    K.plate(b,"DiaGlass",front,front+d,front+d+e,front+e,V(.21,0,0))
                    pipe(b,"Copper",front+d*.62,front+d*.62+e,.114,7)
                end
                if rand()>.17 then
                    local rotation=Q(rand(-4,5),0,s*rand(-12,3))
                    box(b,"DiaGlass",V(s*4.88,11.51,z+3),5.73,.19,5.78,.031,rotation)
                end
                local rise=V(0,-rand(.71,4.26),3.44)
                K.cable(b,"Rubber",{front,front+rise,front+V(0,.23,6)},.099)
                if rand()<.55 then
                    local t=top+V(-s*rand(2.62,5.87),0,0)
                    K.cable(b,"Emerald",{t,t+V(.41,-1.7,.54),t+V(.17,-2.53,1.41),t+V(.73,-3.23,2.52)},.096,14)
                end
            end
        end
        box(b,"Emerald",V(0,11.94,z),17.6,.5,1.48,.084)
        box(b,"Steel",V(0,11.06,z),3.04,.72,1.65,.096)
        for s=-1,1,2 do
            box(b,j%2==0 and "Plasma" or "Beam",V(3.07*s,10.953,z-.614),2.21,.085,.19,.018)
            box(b,"Steel",V(2.42*s,.011,z),4.23,.089,.24,.027)
            box(b,"Copper",V(3.46*s,.073,z),1.54,.048,.166,.017)
        end
    end
end

local function well(b)
    for s=-1,1,2 do
        local a=V(4.51*s,.14,-18)
        box(b,"Steel",a+V(0,0,18),.62,.33,36,.069)
        box(b,"Beam",a+V(-s*.28,.116,18),.13,.13,36,.025)
        box(b,"Copper",V(6.22*s,6.1,10.68),.76,7.77,1.17,.123)
        box(b,"Steel",V(6.31*s,5.4,11),1.441,10.6,1.23,.142)
        box(b,"Gold",V(6.29*s,6.36,9.99),.153,5.22,.25,.054)
        for k=0,3 do
            local p=V(6.22*s,3.31+1.54*k,10.1)
            box(b,"Gunmetal",p,1.13,.442,1.18,.096)
        end
        beam(b,"Steel",V(s*6.27,7.46,10),V(s*8.84,10.74,11),.93,.82,.14)
    end
    for j=0,2 do
        local p=V(0,2.68+6.62*j*.5,10.87)
        box(b,"Gunmetal",p,12,.47,1.16,.083)
    end
    local p=V(0,0,3)
    for i=0,2 do
        ring(b,i==1 and "Beam" or "Copper",p+V(0,.17,0),2.11+.45*i,.084,40)
    end
    pipe(b,"Obsidian",p,p+V(0,.49,0),1.97,28,1.44)
    pipe(b,"Steel",p+V(0,.49,0),p+V(0,2.57,0),1.02,16,.56)
    pipe(b,"Copper",p+V(0,2.57,0),p+V(0,3.23,0),.74,16,1.08)
    ring(b,"Gold",p+V(0,3.27,0),1.1,.051,32)
    for i=0,7 do
        local d=Q(i*45,V.UP)*V.RIGHT
        pipe(b,"Gold",d*.79+p+V(0,.65,0),d*.56+p+V(0,2.25,0),.039,6)
    end
end

return function(root)
    local c=K.new()
    eaves(c)
    well(c)
    botanicals(c)
    K.limits(K.place(root,c,"Genebank"),126,84)
    local key=K.new()
    K.add(key,"Flux",OctahedronGeometry(.54,0):Scale(.54,1.18,.54),V.ZERO)
    ring(key,"Beam",V.ZERO,.89,.04,32,V.FORWARD)
    ring(key,"Gold",V.ZERO,.76,.046,32,V.RIGHT)
    K.limits(K.place(root,key,"Keystone",V(0,4.76,3)),95)
end
