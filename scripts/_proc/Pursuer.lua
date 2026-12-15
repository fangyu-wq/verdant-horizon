-- 叩潮. A sluice tender: two articulated crab claws pry the lock apart.
-- Low centre of gravity, heavy forepaws, an independent rack of cooling gills.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local spec=require("Game.Species").Pursuer
local V,Q=Vector3,Quaternion
local fair,sheet,cowl,jack,hub=M.fair,M.sheet,M.cowl,M.jack,M.hub
local box,pipe,ring,cable=K.box,K.pipe,K.ring,K.cable
local sin,pi=math.sin,math.pi
local red=Color(.81,.042,.018)
local copper=Color(.94,.286,.078)

local function pincers(b,s)
    K.joint(b,s<0 and "PinnaL" or "PinnaR")
    hub(b,V.ZERO,s,.175,.257,true)
    local function arc(t)
        return V(s*(.069+.331*sin(pi*t*.94)-.219*t*t),-.073-.21*sin(t*3.79)+.321*t*t,.078+1.036*t)
    end
    local function section(u,x,z)
        local d=(arc(u+.002)-arc(u-.002)):Normalized()
        local side=V.UP:CrossProduct(d):Normalized()
        return arc(u)+(side*x+side:CrossProduct(d)*z)*(1.46-1.09*u)
    end
    -- The inner jaw, outer enamel and brass seam share the same moving frame.
    local function blade(w,h,offset,mat,tint)
        local g=SphereGeometry(1,24,38)
        g:Deform(function(x,y,z)
            local point=section(.5+.5*y,x*w+s*offset,z*h)
            return point.x,point.y,point.z
        end)
        g:ComputeVertexNormals()
        K.add(b,mat,g,V.ZERO,nil,tint)
    end
    blade(.141,.194,0,"Nacre",red)
    blade(.081,.104,-.083,"Zest")
    blade(.055,.112,.101,"Jet")
    local function rim(u,angle)
        local r=2*math.sqrt(u*(1-u))
        return section(u,s*(.101+.055*r*math.cos(angle)),.112*r*sin(angle))
    end
    local line={}
    for j=0,14 do
        line[#line+1]=rim(.08+.059*j,.88)
    end
    cable(b,"Zest",line,.011,40,8)
    for j=0,2 do
        local t=.247+j*.086
        cable(b,"Strontium",{rim(t,-.52),rim(t+.014,-.04),rim(t+.024,.389)},.012,14,8)
    end
    for i=1,4 do
        local t=.257+.113*i
        local p=arc(t)
        local tooth=V(-s*(.197-.024*i),.061,.072)
        cowl(b,"Chrome",p-V(s*.084,0,0),p+tooth,.102,.121,.62,-.08)
    end
    jack(b,V(s*.105,.046,.018),arc(.39)+V(0,.114,0),.054)
end

local function mask(b)
    K.joint(b,"Neck")
    cowl(b,"Carbon",V(0,0,-.19),V(0,-.081,.561),.562,.477,.14,.09)
    for s=-1,1,2 do
        jack(b,V(.213*s,.062,-.014),V(.158*s,-.102,.51),.087)
        cable(b,"Hose",{V(.19*s,-.067,-.034),V(.286*s,-.229,.246),V(.147*s,-.171,.497)},.049,14,8)
    end
    K.joint(b,"Skull")
    fair(b,"Carbon",V(0,.007,.158),.706,.557,.787,Q(9,0,0),.18,-.124)
    fair(b,"Jet",V(0,.169,.137),.815,.334,.753,Q(17,0,0),.24,.061)
    fair(b,"Nacre",V(0,.29,.158),.427,.162,.72,Q(22,0,0),.54,.18,.64,24,red)
    sheet(b,"Zest",V(0,.366,.181),.09,.043,.677,Q(22,0,0),.62,.02)
    fair(b,"Alloy",V(0,-.196,.348),.574,.193,.634,Q(7,0,0),.31,-.01)
    fair(b,"Jet",V(0,-.079,.523),.408,.217,.282,Q(13,0,0),.27)
    -- Paired wedge visors run from the nose to the skull hinges. The crest
    -- never covers the optical strip, even with both mandibles closed.
    for s=-1,1,2 do
        local q=Q(0,s*27,s*18)
        local eye=V(.199*s,.041,.5)
        box(b,"Alloy",eye,.382,.138,.141,.047,q)
        box(b,"Zest",eye+q*V(0,0,.064),.338,.098,.061,.024,q)
        box(b,"Carbon",eye+q*V(0,0,.086),.317,.081,.046,.017,q)
        box(b,"Oculus",eye+q*V(0,0,.114),.273,.036,.025,.01,q)
        box(b,"Oculus",eye+q*V(-s*.051,0,.12),.041,.067,.021,.008,q)
        fair(b,"Nacre",V(.304*s,.248,.13),.203,.163,.741,Q(19,-s*14,18*s),.41,-.08,.69,24,copper)
        cowl(b,"Jet",V(.259*s,.143,.066),V(.504*s,.469,-.46),.183,.266,.574,.067)
        K.oval(b,"Hose",V(s*.089,-.065,.659),.061,.032,.019,Q(0,s*11,-s*13))
        for i=1,3 do
            box(b,"Chrome",V(s*(.047+.054*i),-.228,.647-.012*i),.032,.124,.043,.011,Q(18,s*12,0))
        end
    end
    for s=-1,1,2 do pincers(b,s) end
end

local function chassis(b)
    K.joint(b,"Hull")
    fair(b,"Carbon",V(0,-.016,.021),.862,.771,1.968,nil,-.176,.107,.702,28)
    fair(b,"Jet",V(0,.086,.42),1.129,.902,1.234,Q(-5,0,0),-.118,.129)
    fair(b,"Alloy",V(0,.016,-.708),.792,.719,.728,nil,.071)
    for i=0,6 do
        ring(b,i%2==0 and "Alloy" or "Zest",V(0,-.017,-.601+i*.148),.378,.037,24,V.FORWARD,176,188)
    end
    for s=-1,1,2 do
        local yoke=Q(-13,6*s,-s*23)
        fair(b,"Nacre",V(.409*s,.326,.467),.542,.433,1.154,yoke,-.206,.092,.664,24,red)
        fair(b,"Zest",V(.508*s,.477,.481),.176,.132,1.095,yoke,-.139,.122)
        for i=0,3 do
            local p=V((.711-.032*i)*s,.389-.039*i,.746-.163*i)
            local q=Q(-38,9*s,-s*21)
            fair(b,"Jet",p,.099,.093,.326,q,.24,.018)
            fair(b,"Zest",p+q*V(.046*s,0,0),.024,.034,.239,q,.39)
            K.oval(b,"Strontium",p+q*V(.054*s,0,-.063),.009,.012,.033,q)
        end
        cable(b,"Hose",{V(.267*s,.134,-.719),V(.463*s,-.217,-.428),V(.484*s,-.229,.19),V(.489*s,.083,.392)},.068,19,10)
        jack(b,V(.358*s,.251,-.612),V(.421*s,.205,.184),.071)
    end
    K.joint(b,"Crest")
    pipe(b,"Alloy",V(-.26,0,0),V(.26,0,0),.104,18)
    for j=0,4 do
        local p=V(0,-.087-.033*j,.248-j*.195)
        local w=.649-.046*j
        fair(b,"Jet",p,w,.237,.394,Q(44,0,0),-.229,.087)
        sheet(b,"Zest",p+V(0,.101,-.076),w*.89,.048,.174,Q(44,0,0),-.263)
        for s=-1,1,2 do
            local root=p+V(s*w*.396,0,0)
            local tip=p+V(s*(.497-.058*j),.595-.068*j,-.421-.064*j)
            local spine=tip-root
            local rim=V(s,0,0)
            M.vane(b,"Jet",root,tip,.134,.183,.79)
            M.vane(b,"Zest",root+rim*.063,tip+rim*.015,.038,.134,.78)
            M.vane(b,"Nacre",root+rim*.075,tip+rim*.016,.034,.096,.8)
            local eye=root+spine*.57+rim*.063
            pipe(b,"Alloy",eye-rim*.016,eye+rim*.018,.056,16)
            ring(b,"Zest",eye+rim*.018,.043,.007,18,rim)
            pipe(b,"Strontium",eye+rim*.018,eye+rim*.024,.022,12)
        end
    end
    K.joint(b,"Tail")
    cowl(b,"Carbon",V(0,0,.092),V(0,.073,-.917),.196,.194,.42,.12)
    for i=0,5 do
        local p=V(0,.012*i,-.122*i)
        ring(b,i%2==0 and "Zest" or "Alloy",p,.105-i*.007,.018,16,V.FORWARD)
    end
    for s=-1,1,2 do
        cowl(b,"Jet",V(0,.068,-.711),V(s*.174,.167,-1.191),.136,.186,.54,.092)
        cowl(b,"Strontium",V(.031*s,.141,-.748),V(.136*s,.211,-1.101),.033,.036,.284,0)
    end
end

local function paws(b,l,i)
    local u,v,s,fore=l.upper,l.lower,l.s,l.fore
    local side=V(s,0,0)
    K.joint(b,"Hip"..i)
    hub(b,V.ZERO,s,fore and .238 or .183,.312,true)
    cowl(b,"Carbon",V.ZERO,u,.297,.318,.204,.081)
    jack(b,V(0,0,fore and -.194 or .229),u,.087)
    cowl(b,"Jet",side*.154,u*.91+side*.131,fore and .231 or .137,fore and .377 or .251,.278,-.09)
    cowl(b,"Zest",side*.237+u*.198,side*.214+u*.76,.063,.102,.43,-.04)
    K.joint(b,"Knee"..i)
    hub(b,V.ZERO,s,fore and .184 or .131,.267)
    jack(b,V.ZERO,v,.098)
    pipe(b,"Hose",V(0,0,-.118),v-V(0,0,.06),.062,12,.045)
    if fore then
        fair(b,"Nacre",v*.39+V(s*.093,0,.102),.386,.614,.362,Q(19,0,0),.22,.018,.68,20,red)
        for j=1,3 do
            sheet(b,"Jet",v*(.22+j*.152)+V(s*.107,0,.231),.303,.071,.138,Q(14,0,0),.16)
        end
    else
        cowl(b,"Jet",V(.14*s,0,0),v+side*.107,.117,.196,.328,-.081)
    end
    K.joint(b,"Hoof"..i)
    hub(b,V.ZERO,s,.109,.233)
    fair(b,"Hose",V(0,-.122,.054),.318,.157,.353,Q(9,0,0))
    for j=-1,1 do
        local p=V(.112*j,-.104,.163-.035*math.abs(j))
        fair(b,"Alloy",p,.129,.153,.247,Q(14,11*j,0),.236)
        cowl(b,"Chrome",p+V(0,-.011,.067),p+V(.031*j,-.087,.204),.084,.096,.61,.09)
    end
end

return function()
    local b=K.new()
    b:Bone("Hull",nil,spec.root)
    b:Bone("Neck","Hull",V(0,.011,.796))
    b:Bone("Skull","Neck",V(0,-.071,.532))
    b:Bone("PinnaL","Skull",V(-.342,-.101,.182))
    b:Bone("PinnaR","Skull",V(.342,-.101,.182))
    b:Bone("Tail","Hull",V(0,.123,-.967))
    b:Bone("Crest","Hull",V(0,.548,.392))
    for i,leg in ipairs(spec.legs) do
        b:Bone("Hip"..i,"Hull",leg.hip)
        b:Bone("Knee"..i,"Hip"..i,leg.upper)
        b:Bone("Hoof"..i,"Knee"..i,leg.lower)
    end
    M.joints(b,spec.plates)
    chassis(b)
    mask(b)
    for i,leg in ipairs(spec.legs) do paws(b,leg,i) end
    M.cells(b,spec.plates)
    return M.skin(b,"Pursuer")
end
