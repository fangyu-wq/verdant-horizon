-- 蜜栗豚. UV tiles select the linkage and finish in Puffer.shader. The vertex
-- colour stores each tile's outward axis so that its fittings stay together.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local sin,cos,pi=math.sin,math.cos,math.pi
local seal,paint,ivory,brass,steel,lens,lamp,blush,foil,mouth,tip=0,1,2,3,4,5,6,7,8,9,10

local function skin()
    local b=K.new()
    local function add(rig,finish,g,p,q,axis)
        g:TransformUV(Vector2(.78,.78),Vector2(rig*2+.11,finish*2+.11))
        local tint=axis and Color(.5+.5*axis.x,.5+.5*axis.y,.5+.5*axis.z) or Color.WHITE
        b:Push(p or V.ZERO,q):Add("Puffer",g,{color=tint}):Pop()
    end
    local function turn(rig,finish,p,d,section,n)
        local path={}
        for _,v in ipairs(section) do path[#path+1]=Vector2(v[1],v[2]) end
        add(rig,finish,LatheGeometry(path,n or 24),p,Q(V.UP,d),d)
    end
    local function hull(d) return V(d.x*.242,d.y*.22,d.z*.281) end
    add(0,seal,SphereGeometry(1,48,32):Scale(.242,.22,.281))

    -- Two offset courses of curved tiles. Every quill comes out of a brass
    -- gland on its own tile, leaving room for the fin pivots and crown lamp.
    for row=0,1 do
        local polar=math.rad(79+37*row)
        for j=0,11 do
            local a=(j+.5*row)*pi/6
            local d=V(sin(a)*sin(polar),cos(a)*sin(polar),cos(polar))
            local plate=BoxGeometry(2,2,2,6,6,1)
            plate:Deform(function(x,y,z)
                local u=polar-.303*y
                local v=a-.247*x*(1.-.16*y^6)
                local r=.991+.065*z+.015*(1.-x^6)*(1.-y^6)
                return .242*r*sin(v)*sin(u),.22*r*cos(v)*sin(u),.281*r*cos(u)
            end)
            plate:ComputeVertexNormals()
            add(1,d.y<-.31 and ivory or paint,plate,V.ZERO,Q.IDENTITY,d)
            local foot=hull(d)*1.058
            turn(2,seal,foot,d,{{.039,-.052},{.038,-.021}},12)
            if row==1 or (j~=0 and j~=3 and j~=9) then
                turn(2,steel,foot,d,{{.041,-.011},{.04,.003},{.034,.01},{.024,.01},{0,.006}},16)
                turn(2,brass,foot,d,{{.034,.007},{.032,.014},{.026,.014},{.026,.008}},16)
                turn(3,tip,foot,d,{{.016,-.098},{.016,-.069},{.025,-.063},{.023,-.052},{.003,.019},{0,.021}},12)
            end
        end
    end

    for s=-1,1,2 do
        local eye=V(.122*s,.034,.238)
        local yaw=Q(0,32*s,0)
        local gaze=yaw*V.FORWARD
        turn(4,seal,eye,gaze,{{.097,-.059},{.097,-.013},{.089,.004},{.079,.021},{.071,.021}},32)
        turn(4,brass,eye,gaze,{{.089,-.001},{.091,.008},{.085,.021},{.076,.024},{.072,.019}},36)
        turn(4,steel,eye,gaze,{{.076,.016},{.077,.026},{.072,.031},{.066,.027}},32)
        add(4,lens,SphereGeometry(1,32,20):Scale(.071,.071,.036),eye+gaze*.016,yaw)
        for k=0,5 do
            local at=eye+yaw*Q(k*60,V.FORWARD)*V.UP*.082+gaze*.023
            add(4,steel,CylinderGeometry(.004,.004,.005,6),at,Q(V.UP,gaze))
        end
        -- A visor rotates around the port, like an eyebrow.
        local visor=BoxGeometry(2,2,2,16,2,3)
        visor:Deform(function(x,y,z)
            local a=x*(.88-.09*z-.04*y*y)
            local r=.09+.008*y+.004*z
            return r*sin(a),r*cos(a),.011+.028*z-.014*x*x
        end)
        visor:ComputeVertexNormals()
        add(11,steel,visor,eye,yaw)
        -- Slotted cheek lights inset below the glass ports.
        for j=-1,1 do
            local d=V(s*(.51+.067*j),-.332+.015*j,.795):Normalized()
            add(5,blush,SphereGeometry(1,8,6):Scale(.005,.014,.007),hull(d),Q(V.FORWARD,d)*Q(0,0,-21*s),d)
        end

        local pin=V(.237*s,0,.048)
        local side=V.RIGHT*s
        turn(6,steel,pin,side,{{.056,-.037},{.059,.007},{.046,.023},{.012,.026}},18)
        turn(6,brass,pin,side,{{.053,.014},{.053,.023},{.046,.028},{.037,.028}},18)
        -- The three leaves share a pin, but splay apart on the return stroke.
        for j=-1,1 do
            local vane=SphereGeometry(1,16,10)
            vane:Deform(function(x,y,z)
                local u=.5+.5*x*s
                return s*(.245+u*(.175-.026*j*j)),j*u*.068+y*(.012+.025*u),.052-.131*u+.011*z+.027*j*u
            end)
            vane:ComputeVertexNormals()
            add(7,foil,vane,nil,nil,V(0,j,0))
        end
    end
    local lip=V(0,-.032,.275)
    turn(8,steel,lip,V.FORWARD,{{.046,-.018},{.044,.007},{.035,.022},{.024,.019}},24)
    add(8,brass,TorusGeometry(.031,.008,8,28),lip+V.FORWARD*.022)
    add(8,mouth,SphereGeometry(1,16,10):Scale(.029,.029,.008),lip+V.FORWARD*.015)

    -- A spring-mounted float doubles as the warning beacon.
    local socket=V(0,.216,.046)
    turn(9,steel,socket,V.UP,{{.055,-.028},{.05,.019},{.035,.028},{.013,.028}},20)
    turn(9,brass,socket,V.UP,{{.041,.023},{.04,.033},{.021,.033},{.012,.029}},20)
    turn(9,steel,socket,V.UP,{{.011,.017},{.011,.04},{.009,.111},{.027,.119},{.03,.132}},12)
    local coil={}
    for i=0,48 do coil[#coil+1]=V(.016*sin(i*pi/6),.033+i*.00145,.016*cos(i*pi/6)) end
    add(9,brass,TubeGeometry(coil,48,.003,5),socket)
    add(9,lamp,SphereGeometry(.043,20,14),socket+V.UP*.147)
    turn(9,steel,socket,V.UP,{{.012,.101},{.024,.106},{.042,.121},{.042,.127},{.036,.127}},20)
    turn(9,brass,socket,V.UP,{{.036,.127},{.043,.127},{.042,.132},{.038,.132}},20)
    turn(9,brass,socket,V.UP,{{.028,.179},{.028,.183},{.013,.19},{0,.191}},20)
    for i=0,3 do
        local rail={V(0,.121,.038),V(0,.15,.044),V(0,.182,.027)}
        add(9,steel,TubeGeometry(rail,6,.0025,5),socket,Q(0,45+90*i,0))
    end

    local stern=V(0,0,-.251)
    turn(10,steel,stern,-V.FORWARD,{{.112,-.041},{.108,0},{.066,.042},{.031,.053},{.024,.105}},24)
    turn(10,brass,stern,-V.FORWARD,{{.078,.027},{.079,.038},{.057,.048},{.035,.048}},24)
    for j=-1,1 do
        local vane=SphereGeometry(1,16,12)
        vane:Deform(function(x,y,z)
            local u=.5-.5*z
            return x*.017,j*.118*u+y*(.024+.043*u),-.317-u*(.153+.042*j*j)
        end)
        vane:ComputeVertexNormals()
        add(10,foil,vane)
    end
    local asset=b:Build()
    assert(#asset.models==1)
    local entry=asset.models[1]
    K.trimPoles(entry.model:GetGeometry(0,0))
    -- Include the fully extended quills, the mast and the tail at peak pressure.
    entry.model.boundingBox=BoundingBox(V(-.77,-.77,-.74),V(.77,.77,.55))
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
    -- Clear the clerestory and the submerged pier cylinders on both aisles.
    {-20.28,-8.28,71.65,6}, {-31.85,-7.19,77.51,5}, {-14.38,-8.52,90.17,7},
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
