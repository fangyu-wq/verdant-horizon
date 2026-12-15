-- Floodgate viaduct. Render geometry keeps its plate edges clear of the continuous ride surface.
local K=require "_proc.Kit"
local V=Vector3
local Q=Quaternion
local pi,cos,sin=math.pi,math.cos,math.sin
local box,beam,pipe=K.box,K.beam,K.pipe

-- Only the stationary stock can use metre-scale world projection. Scute panels
-- keep their own UVs so their finish follows them into the water.
local finishes={Copper="TideBronze",Steel="TideSteel",Ivory="TideEnamel",Amber="TideAmber"}
local stamps={Rails={Amber="TideGuide",Steel="TideRail",Ivory="TidePost"},
    Treads={Gunmetal="TideStud"},
    SealArch={Copper="TideSleeve",Amber="TidePennant",Ivory="TideJamb"},
    Lock={Alloy="TideDial",Ivory="TideCrest",Copper="TideBearing",Steel="TideLink",Amber="TideOchre"}}
local function fixed(parent,b,id,pos)
    local prop=K.compile(b,id)
    local stamped=stamps[id] or {}
    for _,model in ipairs(prop.models) do
        for slot,key in ipairs(model.materials) do
            model.materials[slot]=stamped[key] or finishes[key] or key
        end
    end
    return K.attach(parent,prop,id,pos)
end

local function road(root)
    local b,trim=K.new(),K.new()
    local rand=K.stream(407)
    for side=-1,1,2 do
        local s=side
        for j=0,11 do
            local z=5+10*j
            box(b,"Steel",V(s*4.7,.011,z),.66,.105,9.81,.023)
            box(b,"Grate",V(s*4.17,.012,z),.356,.094,9.82,.015)
            box(b,"Rubber",V(s*3.76,.01,z),.073,.065,9.92,.019)
            box(b,"Copper",V(s*3.58,.012,z),.117,.064,9.81,.016)
            box(b,"Steel",V(s*5.72,-1.84,z),.77,1.95,9.71,.19)
            if j~=9 or s~=1 then
                beam(b,"Steel",V(s*6.24,-2.55,z-4.8),V(s*6.24,-.23,z-.1),.255,.26,.042)
                beam(b,"Steel",V(s*6.24,-.23,z+.1),V(s*6.24,-2.55,z+4.8),.255,.26,.042)
                pipe(b,"Copper",V(s*6.22,-2.12,z-4.91),V(s*6.22,-2.12,z+4.91),.185,9)
            end
            for k=-1,1,2 do
                local p=V(s*5.3,.51,z+2.45*k)
                if j%5~=2 then
                    local angle=rand()<.075 and s*rand(-64,-18) or 0
                    local tilt=Q(0,0,angle)
                    K.milled(b,"Steel",p,.68,.58,.9,.115)
                    box(b,"Ivory",p+tilt*V(0,.52,0),.25,1.44,.39,.07,tilt)
                    K.milled(b,"Steel",p+tilt*V(0,1.23,0),.35,.19,.48,.04,tilt)
                    box(b,"Gold",p+tilt*V(-s*.076,1.135,0),.286,.085,.41,.012,tilt)
                    if k==1 then
                        local q=V(s*5.32,1.78,z)
                        box(b,"Steel",q,.16,.17,5.4,.04)
                        pipe(b,"Copper",q+V(0,-.57,-2.43),q+V(0,-.57,2.44),.053,6)
                    end
                else
                    local q=V(s*5.46,-.22,z-1)
                    K.cable(b,"Rubber",{q,q+V(s*1.9,-1,-1),q+V(s*2,-3,-2.5),q+V(s*1.54,-4.2,-2.91)},.061)
                end
                box(b,"Amber",V(s*3.33,.012,z+k*2.6),.092,.054,rand(2.54,3.9),.012)
                if j%3==0 then
                    beam(b,"Amber",V(s*1.13,.066,z-1.1),V(s*.16,.066,z-.32),.16,.036,.012)
                    beam(b,"Amber",V(s*1.13,.066,z-.6),V(s*.16,.066,z+.18),.16,.036,.012)
                end
                if j%5~=2 then
                    for v=-1,1,2 do
                        pipe(trim,"Gunmetal",p+V(.29*s,-.06,v*.27),p+V(-.36*s,-.06,v*.27),.08,6)
                    end
                end
            end
            for k=0,3 do
                local zz=z-4.55+k*2.69
                box(trim,"Copper",V(s*4.56,.053,zz),.11,.072,.72,.018)
                box(trim,"Steel",V(s*4.79,.069,zz),.22,.054,.36,.02)
            end
            box(trim,"Steel",V(s*2.73,.006,z+4.89),1.42,.038,.15,.012)
            for i=1,8 do
                box(trim,"Rubber",V(s*(1.62+.255*i),.013,z+4.68),.13,.045,.28,.012,Q(0,s*-23,0))
            end
            if j>=10 then
                for t=1,4 do
                    local a=V(s*rand(2.11,5.02),.046,z+rand(-4.91,4.91))
                    box(b,"Steel",a,rand(.17,.56),rand(.11,.31),rand(.54,1.53),.04,Q(rand(-12,12),rand(-90,90),rand(-13,13)))
                end
            end
        end
        for k=0,2 do
            local start=V(s*5.42,.11,117+k*.27)
            K.cable(b,"Steel",{start,start+V(0,-.05,3),start+V(-s*(k+.1),-1.34,4),start+V(k*.55,-3.7-k*.74,6)},.085)
        end
    end
    fixed(root,b,"Rails")
    K.limits(fixed(root,trim,"Treads"),126,73)
end

local function pinnacles(root)
    local b=K.new()
    local rnd=K.stream(1274)
    for j=0,1 do
        local z=30+j*58
        for s=-1,1,2 do
            local foot=V(s*6.8,-5,z)
            local sky=V(s*10,42-j*5,z+10)
            local axis=(sky-foot):Normalized()
            local q=Q(V.UP,axis)
            for k=0,6 do
                local t=.072+k*.148
                local p=foot+(sky-foot)*t
                K.milled(b,"Steel",p,2.66,.89,3.8,.11,q)
                box(b,"Copper",p+axis*.24,2.78,.3,3.96,.086,q)
                K.milled(b,"Steel",p+q*V(0,.21,-1.96),1.36,1.65,.5,.071,q)
                if k~=0 then
                    box(b,"Gold",p+q*V(0,-.25,-2.232),.98,.13,.083,.017,q)
                    box(b,"Amber",p+q*V(.4*s,-2.91,-1.768),.29,3.93,.128,.04,q)
                end
                if k>2 then
                    local h=p+V(0,-.16,-1.62)
                    pipe(b,"Steel",h-V(1.48,0,0),h+V(1.48,0,0),.4,10)
                end
            end
            for k=0,3 do
                local anchor=sky-V(0,2*k,0)
                for _,t in ipairs({z-23+k*5.4,z+30-k*4.7}) do
                    local base=V(s*5.85,-.5,t)
                    local v=(anchor-base):Normalized()
                    pipe(b,"Steel",base,base+v*2.47,.362,10,.247)
                    pipe(b,"Amber",base+v*2.45,base+v*2.84,.263,10)
                    pipe(b,"Steel",anchor-v*1.3,anchor,.25,8,.413)
                end
            end
            pipe(b,"Gunmetal",sky-V(0,1,0),sky+V(0,7,0),.75,12,.37)
            pipe(b,"Gold",sky+V(0,6.73,0),sky+V(0,8.37,0),.303,10)
            for k=1,3 do
                pipe(b,"Steel",sky+V(k*s*.34,0,0),sky+V(k*s*.37,rnd(5,15),0),.105,7,.058)
            end
            for k=1,2 do
                local a=V(s*6.2,-.72,z+k*12)
                K.cable(b,"Rubber",{a,a+V(1.8*s,-3,4),a+V(2*s,-4.31,k*9),a+V(0,0,k*12)},.102)
            end
        end
    end
    fixed(root,b,"Pins")
end

-- Keep the cut coordinates through every course. The shock liner and both
-- face plates belong to the same two material batches and one Bullet hull.
local C=Color
local chalk,ochre=C(.98,.924,.79),C(.974,.335,.048)
local function panel(gate,hull,p,index)
    local b=K.new()
    -- Use an interior centroid for offsets, even on the narrow outside cells.
    local x,y=0.,0.
    for _,v in ipairs(hull) do x=x+v.x y=y+v.y end
    x,y=x/#hull,y/#hull
    local cx,cy=x-p.x,y-p.y
    local r=4.
    for j,v in ipairs(hull) do
        local w=hull[j%#hull+1]
        local u,t=v.x-w.x,v.y-w.y
        local d=math.abs(t*(v.x-x)-u*(v.y-y))/math.max(.0001,math.sqrt(u*u+t*t))
        r=math.min(r,d)
    end

    -- Z follows the thickness. Flange, seal, ceramics and sockets have
    -- distinct silhouettes when the panel turns over in the surf.
    local function ply(finish,shade,levels)
        local shell={}
        for k=1,#levels,2 do
            local height,ratio=.1+levels[k],levels[k+1]
            for _,v in ipairs(hull) do
                shell[#shell+1]=V(cx+(v.x-x)*ratio,cy+(v.y-y)*ratio,height)
            end
        end
        K.add(b,finish,ConvexGeometry(shell),V.ZERO,nil,shade)
    end
    ply("Alloy",nil,{-.158,.927,-.106,.988,.106,.988,.158,.927})
    ply("Ivory",ochre,{-.041,.991,-.027,.994,.027,.994,.041,.991})
    local shade=index%4==1 and C(.238,.482,.472) or C(.152,.291,.347)
    local stripe=index%3==2 and ochre or chalk
    for s=-1,1,2 do
        ply("Ivory",stripe,{.116*s,.949,.142*s,.964,.182*s,.913})
        ply("Alloy",nil,{.171*s,.914,.194*s,.92,.207*s,.9})
        ply("Ivory",s<0 and shade or C(.485,.532,.492),{.203*s,.871,.225*s,.871,.248*s,.835})

        -- Angled service marks distinguish reversed faces in the surf.
        local n=V(0,0,s)
        local anchor=V(cx,cy,.1+.25*s)
        local bearing=index%2==0 and -1 or 1
        local turn=Q(s<0 and 0. or bearing*45.,V.FORWARD)
        local w=math.min(.72,r)
        for j=-1,1 do
            local v=anchor+turn*V(0,j*.164*w,0)
            box(b,"Alloy",v,.915*w,.121*w,.015,.004,turn)
            box(b,"Ivory",v+turn*V(-.127*w,0,s*.011),.577*w,.057*w,.011,.002,turn,j==0 and ochre or chalk)
        end
        -- Recessed hex heads near the corners. Leave the smallest mitres plain.
        local last=V(9,9,9)
        for j,v in ipairs(hull) do
            local pad=V(v.x-x,v.y-y,0)*.688+anchor
            if (pad-last).length>.18 and (pad-anchor).length>w*.476 then
                local rad=math.min(.052,r*.12)
                pipe(b,"Alloy",pad-n*.011,pad+n*.009,rad,10)
                pipe(b,"Ivory",pad+n*.007,pad+n*.016,rad*.655,6)
                last=pad
            end
        end
    end
    local m=K.compile(b,"Scute"..index,{seed=771+index,groundHeight=.81,groundDarken=.186,
        groundTint=C(.92,.83,.74),smallScale=4.842,largeScale=.76,largeAmount=.16,smallAmount=.15})
    K.attach(gate,m,"Scute"..index,V(p.x,p.y,0))
end

local function transom(b)
    K.milled(b,"Steel",V(0,7.27,-1.586),6.4,.553,1.82,.12)
    for s=-1,1,2 do
        K.milled(b,"Copper",V(2.56*s,7.18,-1.566),.41,.69,2.02,.067)
        beam(b,"Ivory",V(2.59*s,7.38,-1.993),V(4.89*s,6.14,-1.),.245,.278,.052)
    end
    local face=Q(V.FORWARD,V(0,-.925,.38):Normalized())
    for j=-2,2 do
        box(b,"Steel",V(j*1.071,6.946,-2.026),1.062,.535,.58,.071,face)
        box(b,"Beam",V(j*1.071,6.691,-1.916),.901,.331,.164,.048,face)
    end
end

local function luminaire(post,lock)
    local head=post:CreateChild("PilotWash")
    head.position=V(0,6.49,-1.84)
    head.direction=V(0,-.925,.38):Normalized()
    local l=head:CreateComponent("Light")
    l.lightType=LIGHT_RECT
    l.sourceWidth,l.sourceHeight=5.18,.394
    l.brightness,l.color=67.6,C(.494,.813,1.)
    l.range,l.drawDistance=11.4,97.
    l.volumetricFogIntensity=.28
    local inner=lock:CreateChild("SignalReturn")
    inner.position=V(0,2.65,-1.32)
    local source=inner:CreateComponent("Light")
    source.lightType=LIGHT_POINT
    source.brightness,source.color=14.37,C(1.,.31,.059)
    source.sourceRadius=.651
    source.range,source.drawDistance=4.87,100.
    source.volumetricFogIntensity=.134
end

local function gateway(root)
    local b=K.new()
    local pos=V(0,0,101.2)
    for s=-1,1,2 do
        local p=V(s*5.21,0,0)
        K.milled(b,"Steel",p+V(0,3.4,0),1.93,7.45,2.63,.26)
        box(b,"Ivory",p+V(.13*s,3.3,-.95),1.21,6.03,.92,.19)
        K.milled(b,"Amber",p+V(.13*s,4.8,-1.412),1.04,1.96,.14,.028)
        box(b,"Gold",p+V(-.61*s,3.8,-1.353),.132,3.36,.16,.032)
        K.strut(b,"Steel",p+V(0,5.1,0),p+V(-s*2.73,7.5,0),1.59,1.56,.18)
        pipe(b,"Copper",p+V(-s*.98,1.3,-1),p+V(-s*.98,6.07,-1),.224,10)
        for i=0,4 do
            K.milled(b,"Steel",p+V(0,1.33+i*.36,-1.48),.95,.12,.206,.036,Q(0,0,-18*s))
        end
    end
    K.milled(b,"Steel",V(0,7.35,0),6.57,1.2,1.84,.2)
    box(b,"Beam",V(0,7.35,-.95),3.33,.118,.18,.022)
    transom(b)
    local arch=fixed(root,b,"SealArch",pos)
    -- The plate is cut in real Voronoi cells. The same pieces switch to rigid bodies on release.
    local gate=root:CreateChild("Seal")
    gate.position=pos
    local points={}
    local r=K.stream(7129)
    for j=1,4 do for i=1,6 do
        points[#points+1]={x=(i-3.5)*1.44+r(-.65,.65),y=(j-.5)*1.57+r(-.69,.69)}
    end end
    for i,p in ipairs(points) do
        local hull={{x=-4.36,y=.04},{x=4.36,y=.04},{x=4.36,y=6.69},{x=-4.36,y=6.69}}
        for _,q in ipairs(points) do
            if p~=q then
                local half={}
                local function d(v)
                    return (v.x-(p.x+q.x)*.5)*(q.x-p.x)+(v.y-(p.y+q.y)*.5)*(q.y-p.y)
                end
                for k,v in ipairs(hull) do
                    local w=hull[k%#hull+1]
                    local d1,d2=d(v),d(w)
                    if d1<0 then half[#half+1]=v end
                    if (d1<0)~=(d2<0) then
                        local t=d1/(d1-d2)
                        half[#half+1]={x=v.x+(w.x-v.x)*t,y=v.y+(w.y-v.y)*t}
                    end
                end
                hull=half
            end
        end
        panel(gate,hull,p,i)
    end
    local cap=K.new()
    -- The latches run in two common slides under the annulus, each with
    -- its own cast mounting, hinge pin and wear sleeve.
    for s=-1,1,2 do
        local x=s*.279
        K.milled(cap,"Alloy",V(x,3.198,-.284),.239,6.272,.27,.066)
        pipe(cap,"Chrome",V(x,.266,-.382),V(x,6.32,-.382),.079,12)
        K.milled(cap,"Steel",V(x,6.331,-.309),.358,.379,.446,.071)
        box(cap,"Amber",V(x,6.307,-.53),.26,.168,.086,.026)
        for i=0,2 do
            local y=4.74+i*.124
            box(cap,"Copper",V(x,y,-.387),.226,.078,.211,.025)
        end
    end
    for j=0,5 do
        local y=.657+j*1.031
        for s=-1,1,2 do
            local a=V(s*4.29,y+.1,-.18)
            local c=V(s*.306,y-.42,-.18)
            K.strut(cap,j==2 and "Amber" or "Steel",a,c,.246,.21,.044)
            local joint=V(3.32*s,y-.023,-.297)
            K.milled(cap,"Copper",joint,.399,.516,.33,.055)
            pipe(cap,"Alloy",joint+V(0,0,-.121),joint+V(0,0,-.231),.151,16)
            pipe(cap,j==2 and "Gold" or "Ivory",joint+V(0,0,-.229),joint+V(0,0,-.273),.087,6)
            if j<2 or j>3 then
                local hub=c+V(0,0,-.189)
                K.milled(cap,"Alloy",hub,.455,.43,.399,.079)
                box(cap,"Ivory",hub+V(0,0,-.186),.357,.347,.084,.052)
                pipe(cap,"Steel",hub+V(0,0,-.222),hub+V(0,0,-.318),.119,12)
                pipe(cap,"Copper",hub+V(0,0,-.315),hub+V(0,0,-.334),.082,6)
                beam(cap,"Alloy",c:Lerp(a,.365)+V(0,0,-.093),c:Lerp(a,.609)+V(0,0,-.093),.096,.103,.024)
            end
        end
    end
    local axis=V(0,2.65,0)
    for i=0,2 do K.ring(cap,({"Steel","Amber","Gold"})[i+1],axis+V(0,0,-.43-i*.18),1.51-i*.36,.15,48,V.FORWARD) end
    pipe(cap,"Alloy",axis+V(0,0,-1.036),axis+V(0,0,-.172),.711,36)
    for i=0,11 do
        local turn=Q(i*30.,V.FORWARD)
        local radial=turn*V.UP
        box(cap,"Ivory",axis+radial*1.287+V(0,0,-.762),.216,.429,.132,.034,turn)
        K.milled(cap,"Alloy",axis+radial*1.281+V(0,0,-.823),.153,.262,.053,.015,turn)
        if i%3==0 then
            box(cap,"Gold",axis+radial*1.281+V(0,0,-.854),.061,.171,.024,.008,turn)
        end
        box(cap,i%3==0 and "Gold" or "Copper",axis+radial*.539+V(0,0,-1.04),.146,.147,.095,.024,turn)
    end
    K.ring(cap,"Chrome",axis+V(0,0,-1.043),.434,.055,40,V.FORWARD)
    K.oval(cap,"Gold",axis+V(0,0,-1.084),.384,.384,.177)
    luminaire(arch,fixed(gate,cap,"Lock",V.ZERO))
end

return function(root)
    road(root)
    pinnacles(root)
    gateway(root)
end
