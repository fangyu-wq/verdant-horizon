-- Living edge of the archipelago. Curved fronds, branched laurels and orange inflorescences.
local K=require "_proc.Kit"
local bands=require "_proc.Bands"
local V,Q,C=Vector3,Quaternion,Color
local pi,sin,cos,rad=math.pi,math.sin,math.cos,math.rad
---@param p Vector3
---@param q Vector3
local function twig(b,p,q,r,s,n)
    local delta=q-p --[[@as Vector3]]
    local stem=CylinderGeometry(s,r,delta.length,n or 6)
    stem:ScaleUVToMeters(.092)
    b:Push((p+q)*.5,Q(V.UP,delta:Normalized())):Add("Cambium",stem):Pop()
end

-- Near a fork the outermost twigs need parallax against the sky. Their leaves
-- use the second UV band; the denser inner sprays share a cutout and its folds.
---@param p Vector3
local function flush(b,p,r,angle,pitch,phase)
    local rng=K.stream(197+math.floor(angle*47))
    local forward=Q(angle,V.UP)
    local side=forward*V.RIGHT
    local elbow=p+forward*V(.056,pitch*.58+.047,.53)*r
    local tip=p+forward*V(.133*sin(phase),pitch-.217,1.027)*r
    twig(b,p,elbow,.011*r,.006*r,4)
    twig(b,elbow,tip,.007*r,.002*r,4)
    for j=0,4 do
        local s=j%2==0 and 1 or -1
        local t=j*.187
        local base=elbow+(tip-elbow)*t
        local reach=r*(1.-t*.573)
        local endpt=base+side*(s*rng(.17,.39)*reach)+forward*V(0,rng(-.231,.194),rng(.15,.42))*reach
        twig(b,base,endpt,r*.0047,r*.0018,4)
        for k=1,8 do
            local at=base+(endpt-base)*(k/8)
            local len=r*rng(.078,.161)
            local width=rng(.317,.577)*len
            local fall=rng(.27,.91)
            local rise=rng(-.47,.84)+.28*pitch
            local roll=rng(-1.2,1.2)
            local tilt=rng(-.46,.46)
            local g=PlaneGeometry(1,1,2,6)
            g:Deform(function(x,y)
                local v=y+.5
                local w=width*(.027+math.max(0,sin(v*pi))^.62*(1.28-.57*v))
                local a=roll+tilt*v+.19*sin(7.8*v+phase)
                return x*w*cos(a)+len*tilt*v*v*.41,
                       len*(rise-fall*v)*v+w*(sin(a)*x+.37*math.abs(x)),len*(v-.051*x*x)
            end)
            g:ComputeVertexNormals()
            g:TransformUV(Vector2.ONE,Vector2(2,0))
            local hue=.58+.23*cos(phase)+.19*k/8
            local q=Q(angle+s*46+(-1)^k*58+rng(-27,27),V.UP)
            b:Push(at,q):Add("Verdure",g,{color=C(.52+.43*hue,.66+.29*hue,.97-.28*hue)}):Pop()
        end
    end
end

-- Start each spray at the fork. Keep the same leading shoots across LODs;
-- outer limbs arch down, young leaves at the heart of the tree point skyward.
---@param p Vector3
local function crown(b,p,r,level,seed)
    local count=({13,11,6})[level]
    for j=1,count do
        local a=seed*43.6+j*137.51
        local phase=seed*1.37+j*2.35
        local pitch=.32+.39*sin(phase)+.109*cos(j*6.75)
        local radius=r*(.97+.18*sin(phase*2.67))
        if level==1 and j%2==1 and seed<13 then flush(b,p,radius,a,pitch,phase) end
        local roll=.63*sin(3.79*phase)
        local g=PlaneGeometry(1,1,({5,3,1})[level],({7,4,2})[level])
        g:Deform(function(x,y)
            local t=y+.5
            local w=x*(.73+.23*level)
            local curl=t*(.49*sin(phase+t*4.)+roll)+.39*cos(phase)
            local arch=t*(pitch+.41-.68*t)+w*curl-.69*w*w+.058*sin(t*8.+phase)*t
            return (w+.18*t*t*sin(phase))*radius,arch*radius,t*radius*(1.-pitch*.23)+.22*w*radius*roll
        end)
        g:ComputeVertexNormals()
        local sun=.5+.5*sin(phase)
        b:Push(p,Q(a,V.UP)):Add("Verdure",g,{color=C(.69+.31*sun,.8+.19*sun,.96-.25*sun)}):Pop()
    end
end
local function fig(level)
    local b=K.new()
    local side=V(-.053,.34,0)
    local fork=V(.02,.535,-.012)
    twig(b,V(0,-.082,0),side,.044,.032,level==1 and 12 or 7)
    twig(b,side,fork,.035,.023,level==1 and 10 or 6)
    if level==1 then
        for j=1,13 do
            -- Sweep the full buttress through one curved surface, from below
            -- ground to inside the trunk. No exposed joint caps on the bend.
            local root=CylinderGeometry(1,1,1,12,21,true)
            local height=.424+.074*sin(j*1.83)
            root:Deform(function(x,y,z)
                local t=y+.5
                local h=t*height-.135
                local angle=j*2.4+.31*sin(t*4.71+1.79*j)+.22*t
                local radius=(.009+.013*sin(pi*t))*(.81+.22*cos(j*5.4))
                local span=(.139+.037*cos(j))*(1.-t)^2.18+.021+.007*sin(8.6*t+j)
                local along=span+x*radius*(1.42+.22*cos(11*t+j))
                local across=z*radius*.67
                return side.x*(h+.082)/.422+along*cos(angle)-across*sin(angle),
                    h,along*sin(angle)+across*cos(angle)
            end)
            root:ComputeVertexNormals()
            b:Add("Cambium",root)
        end
    end
    for k=0,(level==3 and 8 or 12) do
        local a=k*2.4+.24*sin(k*3.31)
        local h=k==0 and .819 or .612+.122*sin(k*2.73)+.054*cos(k*1.45)
        local reach=k==0 and .086 or .273+.059*cos(k*1.67)-.43*(h-.61)
        local start=h<.61 and side or fork
        local p=V(cos(a)*reach,h,sin(a)*reach)
        local elbow=(start+p)*.5+V(.036*cos(a+1.),-.057,.049*sin(a+1.))
        twig(b,start,elbow,.017,.011,7)
        twig(b,elbow,p,.012,.004,7)
        if level==1 and k%3==1 then
            -- Bundles of aerial roots at the older, lower branch joints.
            for j=1,8 do
                local from=elbow+(p-elbow)*(.22+.18*cos(j*1.93))
                local h=.17+.068*sin(4.27*j+k)+.094*cos(1.93*k)
                local mid=from+V(.009*sin(j),-.5*h,.011*cos(j))
                local foot=mid+V(.018*sin(k+j),-.5*h,.013*cos(j*2.3))
                twig(b,from,mid,.0028,.0017,4)
                twig(b,mid,foot,.0017,.00039,4)
            end
        end
        if level==1 and k%2==1 then
            local spur=elbow+V(.137*cos(a+1.23),.058,.137*sin(a+1.23))
            twig(b,elbow,spur,.008,.003,4)
            crown(b,spur,.123,level,k+17)
        end
        local radius=({.237,.271,.327})[level]*(1.+.16*sin(5*k))
        crown(b,p,radius,level,k)
    end
    return b
end

local function sail(b,mat,p,angle,reach,rise,drop,width,color,level,tilt)
    local n=({18,9,4})[level]
    local blade=PlaneGeometry(1,1,({8,4,2})[level],n)
    blade:Deform(function(x,y)
        local t=y+.5
        local wave=sin(10.*t+angle)+.39*sin(21.*t+angle*.174)
        local fan=width*(.19+.81*sin(pi*t^.88)^.61)
        local curve=fan*(math.abs(x)*.236+x*(tilt*1.57*t+.088*wave))
        return x*fan+.118*reach*t*t*sin(angle),
            (rise*t-drop*t*t)*reach-curve+sin(pi*t)*reach*.099,
            reach*t+x*fan*tilt+.043*wave*fan*math.abs(x)
    end)
    blade:ComputeVertexNormals()
    b:Push(p,Q(angle,V.UP)):Add(mat,blade,{color=color}):Pop()
end

-- Paired leaflets with a compound bend. UV.x selects the blade, rachis or distant silhouette
-- within one continuous draw material. Wind is evaluated on the entire frond in object space.
local function pinnae(b,root,j,count,level)
    local h=j/count
    local a=j*137.51+sin(j*8.39)*8.3
    local reach=.344+.059*sin(2.1*j)+.067*cos(h*3.2-1.64)
    local rise=.43+1.29*h+.174*sin(j*2.61)
    local drop=1.29-.59*h+.132*sin(j*1.43)
    local lift=.142*sin(j*.61)
    local hue=h<.185 and C(.975,.59,.287) or C(.73+h*.25,.86+h*.14,.913-.117*h)
    local q=Q(a,V.UP)
    local function point(t)
        return V(.074*t*t*sin(j*2.3),rise*t-drop*t*t+lift*t*t*t,t)*reach
    end
    if level==3 then
        sail(b,"Frond",root,a,reach,rise,drop,.267,hue,level,.14*sin(j))
        return
    end
    local rib=CylinderGeometry(.00043,level==1 and .0054 or .0064,1,6,level==1 and 24 or 12)
    rib:Deform(function(x,y,z)
        local t=y+.5
        local p=point(t)
        local slope=rise-2.*drop*t+3.*lift*t*t
        local h=z/math.sqrt(1.+slope*slope)
        return p.x+x,p.y-h,p.z+slope*h
    end)
    rib:ComputeVertexNormals()
    rib:TransformUV(Vector2(1.,1.),Vector2(4.,0.))
    b:Push(root,q):Add("Frond",rib,{color=hue}):Pop()
    local pairs=level==1 and 48 or 32
    for k=1,pairs do
        for s=-1,1,2 do
            local key=j*52.41+k*17.22+s
            local at=.046+((k-1)+.13*s+.126*sin(key*.73))*.927/pairs
            local r=(.153+.02*sin(21.*at+j))*(sin(at*pi))^.544
            local out=r*(.853+.173*cos(key))
            local aim=math.min(1.01,at+.13+.1*cos(at*pi)+.034*sin(key*1.4))
            local lean=.062*sin(key*.57)+.17
            local width=(level==1 and .0098 or .0151)*(1.+.31*sin(key))
            if k<3 then width=width*.71 end
            local roll=.47*sin(key*4.5)+.47
            local hang=.726-.354*h+.23*sin(key*1.275)
            local geo=PlaneGeometry(1.,1.,2,level==1 and 11 or 6)
            geo:Deform(function(x,y)
                local u=y+.5
                local t=at+(aim-at)*u
                local p=point(t)
                local w=width*math.max(.019,sin(pi*u^.69))^.531*(1.27-.79*u)
                local curl=out*(.127*sin(pi*u)-hang*u^2-.027*sin(pi*3.11*u)*u)
                local twist=roll+u*sin(key*3.1)*.84
                return p.x+s*(out*(u+.123*sin(pi*u))+.5*w*x*sin(twist)),
                     p.y+curl+w*(sin(twist)*x-.317*math.abs(x)),
                     p.z+w*x*cos(twist)+lean*out*sin(pi*u)
            end)
            geo:ComputeVertexNormals()
            geo:TransformUV(Vector2(1.,1.),Vector2(2.,0.))
            b:Push(root,q):Add("Frond",geo,{color=hue*(.861+.107*cos(k*6.932))}):Pop()
        end
    end
end

local function palm(level)
    local b=K.new()
    local n=({14,8,4})[level]
    local function point(h) return V(.066*h+.061*sin(h*4.31),.826*h,.055*h*h) end
    for j=0,n-1 do
        local a,t=j/n,(j+1)/n
        twig(b,point(a),point(t),.024-.009*a,.024-.009*t,level==1 and 12 or 7)
        if level==1 then
            twig(b,point(a),point(a+.012),.026-.009*a,.025-.009*a)
            twig(b,point(a+.044),point(a+.053),.025-.009*a,.024-.009*a)
        end
    end
    local p=point(1)
    local count=({17,14,11})[level]
    for k=0,count-1 do
        pinnae(b,p,k,count,level)
        if level==1 then
            local d=Q(k*137.51,V.UP)*V.FORWARD
            local v=p-V(0,k*.003,0)
            twig(b,v,v+d*.036+V(0,-.044+.019*sin(k*2.71),0),.018,.009,6)
        end
    end
    return b
end

local function ginger(level)
    local b=K.new()
    local n=({10,7,5})[level]
    for k=0,n-1 do
        local d=k/n
        sail(b,"Rosette",V.ZERO,k*137.51,.732-d*.399,.604+d*2.24,.548+.138*sin(k),.259+.022*level,
             C(.61+.36*d,.82+.16*d,.92-.17*d),level,.49*cos(k*1.6))
    end
    -- The two files of bracts clasp the same stem. The underside curls around the keel,
    -- while the tips turn up and expose clusters of short yellow stamens.
    local start=V(.032,.042,-.03)
    local top=V(.078,1.013,.026)
    local axis=top-start
    local stem=CylinderGeometry(.0083,.017,axis.length,level==1 and 9 or 5)
    b:Push((start+top)*.5,Q(V.UP,axis:Normalized())):Add("Heliconia",stem,{color=C(.16,.264,.032)}):Pop()
    local buds=({11,9,6})[level]
    for k=0,buds-1 do
        local t=k/buds
        local q=Q(k*163.21+16*sin(k*7.74),V.UP)
        local base=top-axis*(.011+.348*t)
        local w=.042+.055*sin(t*pi)
        local reach=.041+.141*t^.65
        local lift=.109-.088*t+.022*sin(k*5.2)
        local geo=PlaneGeometry(1.,1.,level==1 and 10 or 6,level==1 and 14 or (level==2 and 7 or 4))
        geo:Deform(function(x,y)
            local u=y+.5
            local lip=(.03+.97*math.max(0,sin((u*.875+.125)*pi))^.76)*(1.29-.53*u)
            local keel=x*w*lip
            return keel*(.82+.18*cos(6.28*x))+.044*u*u*cos(k*2.1),
                u*lift+u^3*.071-.021*sin(pi*u)+math.abs(x)^1.68*w*1.77*lip,
                reach*u-.013+.052*u*(x*x)+.019*sin(pi*u)
        end)
        geo:ComputeVertexNormals()
        local hue=C(.872+.092*sin(pi*t),.053+.302*(1.-t)^3,.016+t*.017)
        b:Push(base,q):Add("Heliconia",geo,{color=hue}):Pop()
        if level<3 then
            for j=1,(level==1 and 2 or 1) do
                local lean=Q(29+j*21,-14+j*31,4)
                local from=base+q*V((j-1.56)*.014,lift*.28+.012,reach*.37)
                local filament=CylinderGeometry(.0043,.011,.083,level==1 and 6 or 4)
                b:Push(from,q*lean):Add("Heliconia",filament,{color=C(.918,.644,.137)}):Pop()
            end
        end
    end
    return b
end

return function()
    bands("Banyan",fig,{0,6.8,18.7})
    bands("Sago",palm,{0,9.6,23.8})
    bands("Ginger",ginger,{0,10.4,22.7})
end
