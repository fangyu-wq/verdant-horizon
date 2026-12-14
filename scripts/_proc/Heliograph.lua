-- Heliograph, the surveyor's travelling sundial. Both halves draw the same radial motif as the cape.
local K=require "_proc.Kit"
local C=require "_proc.Machining"
local V,Q=Vector3,Quaternion

local function crown()
    local b=K.new()
    local c=V(0,0,.096)
    -- A crescent echoes the two moons. Round the open ends where the light
    -- trace passes behind the knuckles so the little finger stays readable.
    local function crescent(key,r,size)
        K.ring(b,key,c,r,size,32,V.RIGHT,54,252)
        local angle=math.rad(54)
        for _,s in ipairs({-1,1}) do
            local p=c+V(0,s*r*math.sin(angle),-r*math.cos(angle))
            K.oval(b,key,p,size,size,size,nil,nil,12)
        end
    end
    crescent("Alloy",.094,.016)
    crescent("Chrome",.078,.006)
    crescent("Flux",.068,.0038)
    K.pipe(b,"Hose",V(0,-.114,0),V(0,.113,0),.0197,10)
    for i=-3,3 do
        K.ring(b,"Gasket",V(0,.025*i,0),.019,.004,14)
    end
    for _,sign in ipairs({-1,1}) do
        local function v(y,z,x) return V(x or 0,y*sign,z) end
        local heart=v(.16,.047)
        local yoke=v(.419,-.005)
        local horn=v(.596,-.204)
        C.cowl(b,"Alloy",v(.068,.011),v(.23,.066),.078,.091,.033)
        C.cowl(b,"Nacre",v(.091,.012),v(.369,.044),.083,.094,.23,-.12)
        C.cowl(b,"Zest",v(.213,.096),v(.44,.014),.064,.091,.27,.14)
        C.cowl(b,"Carbon",v(.305,.02),horn,.044,.072,.49,.42)
        C.vane(b,"Nacre",v(.406,.03),v(.571,-.193),.047,.048,.52)
        C.vane(b,"Zest",v(.456,.005),v(.632,-.265),.031,.039,.617)
        K.cable(b,"Flux",{v(.156,.119),v(.274,.141),v(.462,.046),v(.574,-.148)},.0041,17)
        for _,side in ipairs({-1,1}) do
            local x=.038*side
            K.cable(b,"Alloy",{v(.112,-.008,x),v(.248,.026,x),v(.337,.059,x),v(.436,-.039,x*.41)},.0082,17)
            K.cable(b,"Gold",{v(.12,.004,x*1.2),v(.232,.047,x*1.21),v(.323,.074,x),v(.431,-.016,x*.49)},.0037,17)
            for _,pivot in ipairs({heart,yoke}) do
                local radius=pivot==heart and .041 or .026
                local hub=pivot+V(x,0,0)
                K.pipe(b,"Alloy",pivot,hub+V(.014*side,0,0),radius,14)
                K.ring(b,"Chrome",hub+V(.014*side,0,0),radius*.91,.0041,18,V.RIGHT)
                K.ring(b,"Flux",hub+V(.016*side,0,0),radius*.59,.0039,16,V.RIGHT)
            end
        end
        for i=1,4 do
            local pos=v(.333+.038*i,-.047-.038*i)
            C.vane(b,"Carbon",pos,v(.401+.041*i,-.063-.056*i),.032,.038,.41)
            C.vane(b,"Gold",pos+V(.009,0,0),v(.396+.041*i,-.063-.056*i,.01),.006,.006,.35)
        end
    end
    return K.compile(b,"Heliograph")
end

return function(actor)
    local rose=K.attach(actor,crown(),"Heliograph")
    local line=K.new()
    K.pipe(line,"Gold",V.ZERO,V.FORWARD,.0027,8)
    local thread=K.compile(line,"ArcLight")
    K.attach(rose,thread,"North")
    K.attach(rose,thread,"South")
    K.attach(rose,thread,"Ray")
    for _,mesh in ipairs(rose:GetComponents("StaticModel",true)) do
        mesh.viewMask=1
        mesh.drawDistance=113
        if mesh.node~=rose then mesh.castShadows=false end
    end
    rose:SetDeepEnabled(false)
end
