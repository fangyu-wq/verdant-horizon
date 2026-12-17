-- Living edge of the archipelago. Curved fronds, branched laurels and orange inflorescences.
local K=require "_proc.Kit"
local bands=require "_proc.Bands"
local V,Q,C=Vector3,Quaternion,Color
local pi,sin,cos=math.pi,math.sin,math.cos
---@param p Vector3
---@param q Vector3
local function twig(b,p,q,r,s,n)
    local delta=q-p --[[@as Vector3]]
    local stem=CylinderGeometry(s,r,delta.length,n,1,true)
    b:Push((p+q)*.5,Q(V.UP,delta:Normalized())):Add("Cambium",stem):Pop()
end

-- Sweep a continuous, fluted limb. Use the same centreline to attach the
-- next order of branches, including when fewer rings survive at distance.
---@param a Vector3
---@param b Vector3
---@param c Vector3
---@param d Vector3
local function arc(a,b,c,d)
    return function(t)
        local s=1.-t
        return a*(s*s*s)+b*(3*s*s*t)+c*(3*s*t*t)+d*(t*t*t)
    end
end

local function limb(b,path,r1,r2,seed,sides,rings,branch)
    local g=CylinderGeometry(1.,1.,1.,sides,rings,true)
    local axis=path(1)-path(0)
    local guide=math.abs(axis:Normalized().z)<.8 and V.FORWARD or V.RIGHT
    g:Deform(function(x,y,z)
        local t=y+.5
        local dir=(path(t+.001)-path(t-.001)):Normalized()
        local u=dir:CrossProduct(guide):Normalized()
        local v=u:CrossProduct(dir)
        local phase=math.atan(z,x)+.52*t+.132*sin(7.*t+seed)
        local lobes=.082*cos(5.*phase+seed)+.054*sin(3.*phase-seed)+.028*cos(9.*phase)
        local collar=(branch and .41 or .19)*(1.-t)^9
        local radius=(r2+(r1-r2)*(1.-t)^1.18)*(1.+lobes+collar+.055*sin(t*17.+seed))
        local p=path(t)+(u*x+v*z)*radius
        return p.x,p.y,p.z
    end)
    g:ComputeVertexNormals(true)
    -- Let fibres follow the branch all the way to its tip. One full wrap
    -- closes the seam even when different instances stretch the branch.
    if branch then g:TransformUV(Vector2(1.,axis.length*11.),Vector2(4.,seed*.729)) end
    b:Add("Cambium",g)
end

-- Near a fork the outermost twigs need parallax against the sky. Their leaves
-- use the second UV band; the denser inner sprays share a cutout and its folds.
---@param p Vector3
local function flush(b,p,r,angle,pitch,phase,band)
    local rng=K.stream(197+math.floor(angle*47))
    local forward=Q(angle,V.UP)
    local side=forward*V.RIGHT
    local elbow=p+forward*V(.056,pitch*.58+.081,.49)*r
    local tip=p+forward*V(.191*sin(phase),pitch-.181,.966)*r
    local radial=band==1 and 4 or 3
    twig(b,p,elbow,.011*r,.006*r,radial)
    twig(b,elbow,tip,.007*r,.002*r,radial)
    for j=0,3 do
        local s=j%2==0 and 1 or -1
        local t=j*.243
        local base=elbow+(tip-elbow)*t
        local reach=r*(1.-t*.573)
        local endpt=base+side*(s*rng(.17,.39)*reach)+forward*V(0,rng(-.231,.194),rng(.15,.42))*reach
        twig(b,base,endpt,r*.0047,r*.0018,radial)
        -- Use the same random stream in every band. Fine branches have to
        -- meet the same forks when a tree crosses a distance threshold.
        for k=1,7 do
            local at=base+(endpt-base)*(k/7)
            local len=r*rng(.089,.142)*(1.13-k*.033)
            local width=rng(.415,.572)*len
            local fall=rng(.19,.72)
            local rise=rng(-.28,.72)+.28*pitch
            local roll=rng(-.89,.97)
            local tilt=rng(-.34,.34)
            local jitter=rng(-27,27)
            local g=band==1 and PlaneGeometry(1,1,2,len<.018 and 6 or 7) or PlaneGeometry(1,1,1,3)
            g:Deform(function(x,y)
                local v=y+.5
                local w=width*(band==1 and 1. or 1.21)*(.023+math.max(0,sin(v*pi))^.68*(1.26-.64*v))
                local a=roll+tilt*v+.13*sin(7.8*v+phase)
                return x*w*cos(a)+len*tilt*v*v*.37,
                       len*(rise-fall*v)*v+w*(sin(a)*x+.33*math.abs(x)),len*(v-.041*x*x)
            end)
            g:ComputeVertexNormals()
            local hue=.48+.24*cos(phase)+.27*k/7
            g:TransformUV(Vector2(.5,1),Vector2(hue>.72 and 2. or 2.5,0))
            local q=Q(angle+s*46+(-1)^k*58+jitter,V.UP)
            b:Push(at,q):Add("Verdure",g,{color=C(.58+.42*hue,.75+.25*hue,1.-.29*hue)}):Pop()
        end
    end
end

-- Start each spray at the fork. Keep the same leading shoots across LODs;
-- outer limbs arch down, young leaves at the heart of the tree point skyward.
---@param p Vector3
local function crown(b,p,r,bearing,seed,band)
    local count=({9,9,9,8,7,5,4})[band]
    local size=({1.,1.,1.05,1.09,1.16,1.29,1.47})[band]
    for j=1,count do
        local phase=seed*1.37+j*2.35
        local turn=((j-1)*137.51+180)%360-180
        local a=bearing+turn+19*sin(phase)
        local pitch=.13+.44*sin(phase)+(p.y-.58)*.83+.19*math.abs(turn)/180
        local radius=r*size*(.91+.14*sin(phase*2.67)+.18*cos(math.rad(turn)))
        if band<=2 and (j==1 or j==4 or j==6) then
            flush(b,p,radius,a+13,pitch,phase,band)
        end
        local roll=.74*sin(3.79*phase)
        local g=PlaneGeometry(1,1,({4,2,2,1,1,1,1})[band],({6,4,2,2,2,2,1})[band])
        g:Deform(function(x,y)
            local t=y+.5
            local w=x*(.73+.13*cos(phase)+.18*(size-1.))
            local curl=t*(.49*sin(phase+t*4.)+roll)+.39*cos(phase)
            local arch=t*(pitch+.47-.69*t)+w*curl-.93*w*w+.046*sin(t*8.+phase)*t
            return (w+.16*t*t*sin(phase))*radius,arch*radius,(t*(1.-pitch*.19)+.16*w*roll)*radius
        end)
        g:ComputeVertexNormals()
        local sun=.49+.26*sin(phase)+.24*cos(seed*3.731)
        b:Push(p,Q(a,V.UP)):Add("Verdure",g,{color=C(.49+.51*sun,.72+.28*sun,.99-.32*sun)}):Pop()
    end
end

-- Attachment, bearing, lateral reach, height and sweep. The two oldest
-- limbs spread out below the upturned leaders, leaving windows between them.
local boughs={
    {.436, 34,.357,.493,-.094}, {.494,213,.386,.564,.081},
    {.571,122,.324,.623,.098}, {.638,301,.292,.696,-.088},
    {.695,  7,.208,.769,.071}, {.781,177,.225,.823,-.048},
    {.846, 86,.149,.856,-.054},
}

local function fig(band)
    local b=K.new()
    local trunk=arc(V(.014,-.106,0),V(-.141,.352,-.029),V(.118,.531,.063),V(-.062,.864,.038))
    limb(b,trunk,.058,.006,4,({28,16,10,8,6,5,4})[band],({32,16,9,6,5,4,3})[band])
    crown(b,trunk(1),.149,277,71,band)
    if band<=4 then
        for j=1,10 do
            local root=CylinderGeometry(1,1,1,({14,8,5,4})[band],({24,12,6,3})[band],true)
            local height=.475+.147*sin(j*1.83)
            root:Deform(function(x,y,z)
                local t=y+.5
                local p=trunk(t*height)
                local angle=j*2.4+.26*sin(t*5.61+1.79*j)+.64*t
                local radius=(.006+.018*sin(pi*t)^.67)*(.84+.29*cos(j*5.4))
                local span=(.204+.086*cos(j))*(1.-t)^3.45+.039+.009*sin(9.*t+j)-.027*t^5
                local along=span+x*radius*(1.94-.72*t+.29*cos(11*t+j))
                local across=z*radius*(.67-.18*x)
                return p.x+along*cos(angle)-across*sin(angle),p.y,p.z+along*sin(angle)+across*cos(angle)
            end)
            root:ComputeVertexNormals(true)
            b:Add("Cambium",root)
        end
    end
    for k,s in ipairs(boughs) do
        local yaw=Q(s[2],V.UP)
        local p=trunk(s[1])
        local d=yaw*V(0,s[4]-p.y,s[3])
        local elbow=arc(p,p+yaw*V(-s[5]*.49,.098+.043*sin(k*2.18),.061),
            p+d+yaw*V(s[5],-.093-.052*cos(k*1.64),-s[3]*.32),p+d)
        local function path(t)
            local bow=sin(pi*t)*s[3]*.047
            return elbow(t)+yaw*V(bow*sin(11.*t+k),bow*cos(10.*t+k),0)
        end
        limb(b,path,.0246-.00184*k,.004,k,({13,8,5,4,3,3,3})[band],({15,8,5,3,2,2,2})[band],true)
        crown(b,path(1),.185+.025*sin(k*4.4),s[2],k,band)
        for j=1,({3,3,3,3,3,2,1})[band] do
            local seed=k*7+j
            local u=path(.94-j*.176+.038*sin(seed))
            local turn=s[2]+(-1)^(k+j)*(36+j*16+17.*sin(seed*1.7))
            local q=Q(turn,V.UP)
            local len=.135+.043*sin(seed*2.92)
            local tip=u+q*V(0,.106+.069*sin(seed*3.73),len)
            local fork=arc(u,u+q*V(0,.056+.024*cos(seed),.048),tip+q*V(.051*sin(seed),-.057,-.042),tip)
            limb(b,fork,.0049+.0015*j,.0019,seed,({7,5,4,3,3,3,3})[band],({7,4,3,2,1,1,1})[band],true)
            crown(b,tip,.149+.024*cos(seed*2.38),turn,seed,band)
        end
        if band<=3 and k<=4 then
            local rand=K.stream(914+k*878)
            for j=1,12 do
                local a=path(.61+.16*sin(j*2.369)+rand(-.031,.031))
                local h=rand(.062,.293)
                local v=a+V(rand(-.018,.018),-h,rand(-.016,.016))
                local cord=arc(a,a+V(.016,-h*.31,.005),v+V(-.014,h*.27,.008),v)
                limb(b,cord,rand(.0011,.0031),.00024,j,band==1 and 5 or 3,({9,4,2})[band])
            end
        end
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
local function pinnae(b,root,j,band)
    local h=j/19
    local a=j*137.51+sin(j*8.39)*11.3
    local reach=.308+.054*sin(2.1*j)+.192*sin(h*2.93)
    local rise=.063+1.36*h+.207*sin(j*2.61)
    local drop=2.06-1.46*h*h+.31*sin(j*4.43)
    local lift=.203*sin(j*.61)
    local hue=h<.161 and C(.98,.52,.26) or C(.68+h*.32,.82+h*.17,.97-.27*h)
    local q=Q(a,V.UP)
    -- Integrate the inclination along the midrib. A tired frond can hang
    -- straight down without stretching the leaflets at the tip.
    local function point(t)
        local theta=rise-drop*t
        return V(lift*t*t+.018*sin(t*7.+j)*t,
            (cos(theta)-cos(rise))/drop,(sin(rise)-sin(theta))/drop)*reach
    end
    if band==7 then
        local card=PlaneGeometry(1,1,2,4)
        card:Deform(function(x,y)
            local p=point(y+.5)
            local w=.237*reach/.453
            return p.x+w*x,p.y-w*(.4*math.abs(x)+x*lift),p.z
        end)
        card:ComputeVertexNormals()
        b:Push(root,q):Add("Frond",card,{color=hue}):Pop()
        return
    end
    local rib=CylinderGeometry(.00043,.0063,1,({6,4,3,3,3,3})[band],({24,12,8,6,4,3})[band],band>1)
    rib:Deform(function(x,y,z)
        local t=y+.5
        local p=point(t)
        return p.x+x,p.y-z*cos(rise-drop*t),p.z+z*sin(rise-drop*t)
    end)
    rib:ComputeVertexNormals(true)
    rib:TransformUV(Vector2(1.,1.),Vector2(4.,0.))
    b:Push(root,q):Add("Frond",rib,{color=hue}):Pop()
    -- Follow both sides of the rachis down to individual sub-pixel
    -- blades. A broad cutout would seal the gaps as its alpha mips blend.
    local pairs=({51,51,51,33,31,20})[band]
    local bends=({9,4,2,2,1,1})[band]
    for k=1,pairs do
        for s=-1,1,2 do
            local key=j*52.41+k*17.22+s*9.4
            local at=.105+((k-1)+.21*s+.216*sin(key*.73))*.877/pairs
            local p=point(at)
            local group=sin(39.*at+j*5.+s)+.51*cos(67.*at-j)
            local spread=(sin(at*pi)^.536)*reach*(.238+.031*group-.063*h^6)
            local torn=cos(key*2.37)>.87+.103*h or (group< -1.13 and h<.49)
            local out=spread*(.97+.129*cos(key))*(torn and .37+.24*sin(key) or 1.)
            local sweep=.37+.54*at+.155*sin(key*1.4)+.176*group
            local theta=rise-drop*at
            local width=({.0053,.0061,.0073,.011,.012,.018})[band]*(1.+.32*sin(key))*reach/.445
            local roll=.67*sin(key*4.5)+.63+.47*group
            local hang=.74-.32*h+.31*sin(key*1.275)+.24*group
            -- Preserve the crown silhouette and the long, curling leaflets.
            local short=band==1 and h<.85 and out<.066
            local geo=PlaneGeometry(1.,1.,band==1 and 2 or 1,short and 7 or bends)
            geo:Deform(function(x,y)
                local u=y+.5
                local w=width*(.91+.28*sin(pi*u)-u^3*(torn and .36 or .887))
                local curl=out*((.095+.103*group)*sin(pi*u)-hang*u^2+.021*sin(key+u*10.)*u)
                local twist=roll+u*sin(key*3.1)*1.18
                local lead=out*(sweep*u+.171*sin(pi*u))
                return p.x+s*(out*(.84*u+.124*sin(pi*u))+.5*w*x*sin(twist)),
                     p.y+lead*sin(theta)+curl+w*(sin(twist)*x-.431*math.abs(x)),
                     p.z+lead*cos(theta)+w*x*cos(twist)
            end)
            geo:ComputeVertexNormals()
            geo:TransformUV(Vector2(.5,1.),Vector2(h+.19*sin(key)>.59 and 2. or 2.5,0.))
            b:Push(root,q):Add("Frond",geo,{color=hue*(.923+.067*cos(key)+.068*group)}):Pop()
        end
    end
end

local function palm(band)
    local b=K.new()
    local function point(h) return V(.066*h+.061*sin(h*4.31),.826*h,.055*h*h) end
    local g=CylinderGeometry(1,1,1,({18,12,9,8,7,6,5})[band],({148,38,18,12,9,6,5})[band],true)
    g:Deform(function(x,y,z)
        local t=1.067*(y+.5)-.056
        local p=point(t)
        local scar=math.max(0.,cos(2.*pi*(35.*t+.21*x+.29*sin(t*15.))))^3
        local radius=.0198-.006*t+.013*(1.-t)^9+.009*t^15+.0019*scar+.0012*sin(12.*t+z)
        return p.x+radius*x,p.y,p.z+radius*z
    end)
    g:ComputeVertexNormals(true)
    g:TransformUV(Vector2.ONE,Vector2(2.,0.))
    b:Add("Cambium",g)
    local count=({20,20,20,20,20,17,14})[band]
    for k=0,count-1 do
        local j=math.floor(k*20/count)
        local p=point(.947+j*.003)
        pinnae(b,p,j,band)
        if band<=3 then
            local d=Q(j*137.51,V.UP)*V.FORWARD
            local v=p-V(0,.052+.003*j,0)
            local boot=arc(v,v+d*.029,p+d*.021,p+d*.043+V(0,-.045+.031*sin(k*2.71),0))
            limb(b,boot,.016,.0039,j,band==1 and 7 or 4,band==1 and 6 or 3)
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
    bands("Banyan",fig,{0,1.36,2.44,4.17,6.8,12.56,18.7})
    bands("Sago",palm,{0,1.46,2.74,4.81,7.44,13.9,23.8})
    bands("Ginger",ginger,{0,10.4,22.7})
end
