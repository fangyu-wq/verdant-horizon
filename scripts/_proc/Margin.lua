-- An endemic dwarf rosette in the bare seams of the road, and its coastal pollinator.
-- All lengths normalized to the growth record, all sections baked with face normals.
local K=require "_proc.Kit"
local bands=require "_proc.Bands"
local V,Q,C=Vector3,Quaternion,Color
local pi,sin,cos,abs=math.pi,math.sin,math.cos,math.abs
local leaf="Marsh"
local wing="Mariposa"

-- A folded fan at ground level, two arched culms, spiralling rows of
-- awned seeds. Preserve the longest arc through all silhouettes.
local function tidegrass(band)
    local level=band<=3 and 1 or band<=5 and 2 or 3
    local b=K.new()
    local function ribbon(steps,fold,color,shape)
        local g=PlaneGeometry(1,1,fold and 2 or 1,steps)
        g:Deform(function(x,y) return shape(x,y+.5) end)
        g:ComputeVertexNormals()
        b:Add("Tidegrass",g,{color=color})
    end
    -- Outer leaves have rolled back onto the sand. Short salt-blue shoots
    -- emerge between them before the tall leaves turn towards the wind.
    for j=1,({21,21,14,9,6,0})[band] do
        local young=j%4~=1
        local reach=.488+.197*sin(j*5.43)
        local rise=.224+.084*cos(j*2.17)
        b:Push(V.ZERO,Q(j*137.51+53,V.UP))
        ribbon(({8,5,4,3,2,2})[band],false,young and C(.09,.462,.97) or C(.11,.06,.88),function(x,t)
            local w=(young and .047 or .029)*(.46+.72*sin(pi*t)-.45*t*t)
            local y=rise*sin(t*(young and 2.82 or 3.12))+.038*t-.025
            local roll=t*(1.67*sin(j*2.42)+.41*sin(6.6*t+j))
            return .167*sin(j*2.4)*t*t+x*w*cos(roll),y+x*w*sin(roll),t*reach
        end)
        b:Pop()
    end
    for j=1,({14,14,11,8,6,4})[band] do
        local tilt=.5+.44*sin(2.14*j)
        local height=.36+.4*tilt+.089*sin(3.81*j)
        local span=.37-.235*tilt
        b:Push(V.ZERO,Q(j*137.51,V.UP))
        -- Alternate a narrow rolled leaf with an open folded one. Near the
        -- ground, both lean away from the crown before bending in the gust.
        local folded=j%2==0
        local hue=C(.113+.079*sin(j*1.36),.22+.05*tilt,1.)
        ribbon(({10,7,5,4,3,2})[band],band<=2 and folded,hue,function(x,t)
            local width=(.021+.006*level+(folded and .008 or 0.))*(.38+.62*sin(pi*t)-.36*t^3)
            local curl=t*t*(.19*sin(5.7*j)+.038*sin(pi*t*1.62))+.036*t*sin(j*3.4)
            local twist=1.58*t*sin(2.43*j)+.51*t*sin(7.4*t+j)
            local reach=span*(.047+.448*t+.69*t*t)
            local crease=folded and abs(x)*width*(.52-.28*t) or 0.
            return curl+x*width*cos(twist)-crease*sin(twist),height*(1.39*t-.39*t^3)-span*.69*t^4-.026*(1.-t),
                reach+x*width*sin(twist)+crease*cos(twist)
        end)
        b:Pop()
    end
    for k=1,level==3 and 1 or 2 do
        local h=k==1 and 1. or .79
        local span=k==1 and .173 or .294
        b:Push(V.ZERO,Q((k-1)*146,V.UP))
        local function stalk(t)
            return h*t-.056*t^5,span*(t*.33+t^3*.77)
        end
        for i=0,level==3 and 0 or 1 do
            ribbon(({10,7,5,5,4,4})[band],false,C(.104,.205,.041),function(x,t)
                local y,z=stalk(t)
                local w=(.009+.002*level)*(1.-.71*t)*x
                return w*(1-i),y,z+w*i
            end)
        end
        -- Florets have a short, swollen husk and a separate fine awn. Keep
        -- the centre of the awn attached even where the culm turns downwind.
        local rows=({31,28,19,13,8,6})[band]
        for j=0,rows-1 do
            local f=j/rows
            local t=.731+.269*f
            local a=j*2.4+k
            local side,front=sin(a),cos(a)
            local spread=(.034-.022*f)*(.91+.21*sin(j*4.1))
            local length=(.078-.027*f)*h*(.94+.22*cos(j*2.63))
            local width=({.012,.012,.014,.016,.019,.023})[band]
            local y,z=stalk(t)
            local function axis(u)
                local r=spread*(u*1.32-.32*u*u)
                return r*side,y+length*u,z+r*front+u*span*.206
            end
            ribbon(band==1 and 3 or 2,false,C(.92,.361+.355*f+.09*sin(a),.18),function(x,u)
                local w=width*x*(.13+sin(pi*u^.87)^1.23)
                local px,py,pz=axis(u)
                return px+w*front,py,pz-w*side
            end)
            if band<=2 then
                local px,py,pz=axis(1.)
                local extension=length*(.85+.28*cos(5.4*j))
                ribbon(band==1 and 2 or 1,false,C(.92,.93,.24),function(x,u)
                    local w=.0024*x*(1.-.94*u)
                    local r=spread*u*(1.24-.39*u)
                    return px+r*side+w*front,py+extension*u,pz+r*front-w*side+u*span*.156
                end)
            end
        end
        b:Pop()
    end
    -- Feather panicles rise out of the same crown as the shorter grain heads.
    -- The stem and both curved fans use one centreline, including in wind.
    for j=1,(level==3 and 2 or 3) do
        local h=({1.211,.983,1.077})[j]
        local lean=({.124,.284,.193})[j]
        b:Push(V.ZERO,Q(j*137.51+26,V.UP))
        local function culm(t)
            return .059*t*t*sin(j*1.78),h*t-.113*t^5-.022,lean*(t*.21+.82*t^3)
        end
        for i=0,1 do
            ribbon(({13,8,6,5,4,3})[band],false,C(.162,.224,.137),function(x,t)
                local a,y,z=culm(t*.91)
                local w=x*(.008+.0013*level)*(1.-.68*t)
                return a+w*i,y,z+w*(1-i)
            end)
        end
        for k=0,1 do
            local fan=PlaneGeometry(1,1,({4,3,2,2,1,1})[band],({12,7,6,4,4,3})[band])
            fan:Deform(function(x,y)
                local u=y+.5
                local t=.616+.426*u
                local a,b,c=culm(t)
                local angle=j+.82*u+k*pi*.5
                local w=x*(.106+.007*level)*(.92+.18*sin(j*2.6))*(1.-.43*u*u)
                local curl=.52*w*x
                local across=w*sin(angle)+curl*cos(angle)
                local slope=lean*(.21+2.46*t*t)
                local lift=h-.565*t^4
                local unit=across/math.sqrt(lift*lift+slope*slope)
                return a+w*cos(angle)-curl*sin(angle),b-slope*unit,c+lift*unit
            end)
            fan:ComputeVertexNormals()
            fan:TransformUV(Vector2.ONE,Vector2(2.,0.))
            b:Add("Tidegrass",fan,{color=C(.64+.273*sin(j*2.11),.64,.139)})
        end
        b:Pop()
    end
    return b
end

-- A 4 mm grain projects to about one pixel once its parent is 250 px tall.
-- Preserve its centre and tint; simplify the spherical profile first. The
-- remaining pollen disc is continuous even when the grains are subpixel.
local function pollen(b,pos,r,band,detail)
    local nx=band==6 and ({13,9,7,5,4,4})[detail] or (detail==1 and 8 or 4)
    local ny=band==6 and ({7,5,4,3,2,2})[detail] or (detail==1 and 5 or 2)
    local g=SphereGeometry(r,nx,ny)
    g:Scale(1.,band==6 and .69 or 1.45,1.):TransformUV(Vector2.ONE,Vector2(band,0))
    b:Push(pos):Add(leaf,g):Pop()
end

local function plant(band)
    local level=band<=3 and 1 or band<=5 and 2 or 3
    local b=K.new()
    local count=({23,23,16,11,8,6})[band]
    for j=0,count-1 do
        local t=j/count
        local extent=.68-.407*t+.093*sin(j*1.41)
        local q=Q(j*137.51,V.UP)
        local blade=PlaneGeometry(1,1,({4,2,2,2,1,1})[band],({10,6,5,4,3,2})[band])
        blade:Deform(function(x,y)
            local u=y+.5
            local width=.141*math.max(.03,sin(pi*u^1.51))^.621*(1.29-.64*t)
            local twist=u*cos(j*1.87)+.37*sin(4.*u)
            local lift=(.095+t*.348)*u+sin(pi*u)*(.133+.074*sin(j*1.4))-.032
            return width*x*cos(twist)+.118*u*u*sin(j*2),
                lift+width*(x*sin(twist)+.49*abs(x)),extent*u
        end)
        blade:ComputeVertexNormals()
        local color=C(.081+.106*t,.211+.092*t,.096-.052*t)
        b:Push(V.ZERO,q):Add(leaf,blade,{color=color}):Pop()
    end
    -- Tilt the corollas off the vertical, keeping the disc and the pollen
    -- attached to the same moving stem. UV bands distinguish tissue types.
    for k=1,(level==1 and 2 or 1) do
        local head=k==1 and V(.13,1.,.087) or V(-.269,.694,-.119)
        local size=k==1 and 1. or .73
        local stalk=TubeGeometry({V(0,-.045,0),head*.37+V(-.096,.022,.014),
            head*.78+V(.043,0.,.047),head},({14,9,6,6,4,3})[band],.0089,band==1 and 6 or 3)
        b:Add(leaf,stalk,{color=C(.167,.276,.057)})
        b:Push(head,Q(16-29*k,37*k,13*k-3))
        local petals=({12,12,12,9,9,6})[band]
        for i=1,petals do
            local petal=PlaneGeometry(1,1,({12,6,4,3,2,1})[band],({12,7,4,3,2,2})[band])
            local phase=i*2.41+k
            local rise=.037+.027*(i%2)+.023*cos(phase)
            local span=(.156+.012*sin(phase))*size
            petal:Deform(function(x,y)
                local u=y+.5
                local w=(.072+.014*level)*size*(.206+.794*sin(pi*u*.937)^.55)
                local bevel=.046*x*x+.024*x*sin(phase)+.004*cos(13*x+phase)
                local tip=u^4*(.107*(1.-cos(11.*x))-.53*x*x+.026*sin(23*x+phase))
                return w*x+.018*u*u*cos(phase),size*(rise*u+.029*sin(pi*u)+u*bevel),
                    span*(u+tip*.36+.045)
            end)
            petal:ComputeVertexNormals()
            petal:TransformUV(Vector2.ONE,Vector2(2*k,0))
            b:Push(V.ZERO,Q(i*360/petals+4*sin(phase),V.UP)):Add(leaf,petal,{color=C(.93,.91,.83)}):Pop()
        end
        pollen(b,V(0,.025*size,0),.043*size,6,band)
        if band<=2 then
            for j=1,48 do
                local r=.038*math.sqrt(j/48.)
                local a=j*2.39996
                local tip=.054-.014*(j/48.)^1.25+.0014*sin(4.*a)
                pollen(b,V(r*cos(a),tip,r*sin(a))*size,(.0042+.0007*cos(a))*size,8,band)
            end
        end
        b:Pop()
    end
    return b
end

-- A tall, pleated cup and a lower spray of narrow, split-tipped rays.
-- Both crowns share the same mesh and gust, even at the intermediate LOD.
local function saltbloom(band)
    local level=band<=3 and 1 or band<=5 and 2 or 3
    local b=K.new()
    local radius=level==1 and .00356 or level==2 and .00415 or .0063
    for k=1,level==3 and 1 or 2 do
        local cup=k==1
        local head=cup and V(.113,1.,-.061) or V(-.162,.754,.166)
        local node=head*.435+V(-.042,0.,-.014)
        local stem=TubeGeometry({V(0,-.056,0),node,head*.78+V(.033,.0,.014),head},
            ({24,13,9,6,4,3})[band],radius,({7,4,3,3,3,3})[band])
        b:Add(leaf,stem,{color=C(.093,.218,.038)})
        for j=1,({4,2,0})[level] do
            local g=PlaneGeometry(1,1,({4,2,1,1,1,1})[band],({11,6,4,3,2,2})[band])
            g:Deform(function(x,y)
                local v=y+.5
                local a=.26*j+sin(v*4.17+j)
                local w=(.042+.018*sin(j))*(.056+sin(pi*v^.81))
                return w*x*cos(a)+.037*v*v*sin(j),w*x*sin(a)+.078*sin(v*3)+v*(.021*j-.033),v*(.195+.045*cos(j))
            end)
            g:ComputeVertexNormals()
            b:Push(node,Q(137.51*j+89*k,V.UP)):Add(leaf,g,{color=C(.112,.292,.025)}):Pop()
        end
        b:Push(head,Q(cup and -22 or 34,61*k,cup and 8 or -26))
        local n=cup and 6 or 9
        local size=cup and .86 or .705
        for i=1,n do
            local petal=PlaneGeometry(1,1,({12,6,4,2,1,1})[band],({10,5,4,3,2,2})[band])
            local phase=i*2.39996+1.7*k
            petal:Deform(function(x,y)
                local t=y+.5
                local wave=sin(x*18.+phase+2.*t)
                local w=(cup and .08 or .036)*(.087+sin(pi*t^1.24*.979)^.55)
                local r=(.085+.009*cos(phase))*(t+.038)-t^4*(.041*x*x+.0036*cos(11.*x)+.0015*wave)
                local lip=(cup and .044 or .009)+.017*sin(phase)+.026*x*x+.01*x*cos(phase)
                local curl=.0038*wave*t*t+.011*sin(pi*t)*cos(phase)
                return size*(w*x+.008*t*t*sin(phase)),size*(t*lip+curl+.006),size*r
            end)
            petal:ComputeVertexNormals()
            petal:TransformUV(Vector2.ONE,Vector2(8+2*k,0))
            b:Push(V.ZERO,Q(i*360/n+3.1*cos(phase),V.UP)):Add(leaf,petal):Pop()
        end
        if level<3 then
            pollen(b,V(0,.011*size,0),.019*size,6,band)
            if band<=2 then
                for j=1,13 do
                    local a=2.39996*j
                    local r=.016*math.sqrt(j/13)
                    pollen(b,V(r*sin(a),.025-.005*j/13,r*cos(a))*size,.0038*size,8,band)
                end
            end
        end
        b:Pop()
    end
    return b
end

local function skipper(level)
    local b=K.new()
    local body=C(.019,.027,.039)
    K.oval(b,wing,V.ZERO,.038,.043,.231,nil,body,level==1 and 9 or 5)
    if level==1 then K.oval(b,wing,V(0.,.018,.174),.054,.048,.059,nil,C(.052,.046,.028),7) end
    for side=-1,1,2 do
        if level==1 then
            local r=V(.134*side,.134,.203)
            b:Push(V(0,.029,.191)+r*.5,Q(V.UP,r:Normalized())):Add(wing,
                CylinderGeometry(.004,.008,r.length,4),{color=body}):Pop()
        end
        for j=1,2 do
            local anterior=j==1
            local vane=PlaneGeometry(1,1,level==1 and 5 or 2,level==1 and 6 or 3)
            vane:Deform(function(x,y)
                local u=y+.5
                local h=math.max(.073,sin(pi*u))^.52
                local width=h*(.49+.63*u)*(anterior and .412 or .329)
                local sweep=anterior and (.073+.221*u) or (-.047-.144*u)
                local reach=u*(anterior and .527 or .398)
                local tail=anterior and 0 or math.max(0,1.-abs(x+.2)*8.)*.185*u^4
                return side*(.012+reach+tail),.019+.067*u*u+x*.033,sweep+x*width+tail*(-.86)
            end)
            vane:ComputeVertexNormals()
            b:Add(wing,vane,{color=anterior and C(.976,.955,.96) or C(.74,.687,.849)})
        end
    end
    return b
end

return function()
    bands("Eveningstar",plant,{0,3.28,5.28,12.33,18.85,31.8})
    bands("Saltbloom",saltbloom,{0,3.31,5.4,9.2,15.7,27.6})
    bands("Skipper",skipper,{0,22.5})
    bands("Tidegrass",tidegrass,{0,3.67,6.4,11.2,18.41,34.8})
end
