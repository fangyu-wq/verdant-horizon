-- N-09 collects floating pollen between paired filter combs. A gimbal lights the intake.
local K=require "_proc.Kit"
local M=require "_proc.Machining"
local spec=require("Game.Species").Caiman
local V,Q=Vector3,Quaternion
local fair,hub,lens,vane,sheet=M.fair,M.hub,M.lens,M.vane,M.sheet
local beam,pipe,box=K.beam,K.pipe,K.box
local sin,cos=math.sin,math.cos

local function skull(b)
    K.joint(b,"Skull")
    fair(b,"Carbon",V(0,.077,.474),1.21,.64,1.345,Q(2,0,0),.23,-.084,.618,24)
    fair(b,"Jet",V(0,.061,.916),1.75,.41,.899,nil,-.134,-.049,.81,36)
    fair(b,"Nacre",V(0,.25,.686),1.62,.216,1.261,nil,-.209,-.221,.76,32)
    fair(b,"Zest",V(0,.301,.778),.241,.142,1.147,nil,.29,-.21)
    for s=-1,1,2 do
        local r=Q(-8,26*s,0)
        hub(b,V(s*.556,-.039,.148),s,.252,.219,true)
        for t=0,2 do
            local c=V((.61+t*.016)*s,.09,.22+.101*t)
            sheet(b,"Nacre",c,.162,.038,.31,Q(29,-s*19,-s*78),-.24,.029,.014)
            box(b,"Cerulean",c+V(.047*s,-.06,.011),.069,.213,.025,.012,Q(-27,s*4,0))
        end
        local side=V(.432*s,.224,.616)
        fair(b,"Carbon",side,.38,.423,.661,Q(-13,4*s,0),.114,.023)
        lens(b,side+V(.065*s,.071,.287),.149,r)
        vane(b,"Nacre",V(.398*s,.472,.977),side+V(.059*s,.267,-.494),.174,.094,.42,13*s)
        M.cowl(b,"Zest",side+V(.118*s,.17,-.282),side+V(.084*s,.151,.252),.207,.135,.379,-.09)
        vane(b,"Nacre",V(.566*s,.435,.52),V(.401*s,.481,1.14),.229,.097,.396,17*s)
        vane(b,"Zest",V(.616*s,.391,.497),V(.339*s,.449,1.146),.071,.071,.254,22*s)
        M.valve(b,V(s*.54,.17,.38),V(s*1.47,.011,1.82),V(s*.15,.13,.069),
            V.UP,.311,"Nacre","Cerulean")
        M.valve(b,V(s*.711,.1,.88),V(s*.59,.358,2.008),V(s*.18,-.03,0),
            V(-s,.66,0),.173,"Jet","Zest")
        for j=0,8 do
            local p=V(s*(.08+.076*j),.02,1.349-.0016*j*j)
            pipe(b,"Chrome",p,p+V(.027*s,-.24,.023),.019,10,.014)
        end
    end
    K.joint(b,"Jaw")
    fair(b,"Carbon",V(0,-.137,.606),1.281,.196,1.165,nil,-.263,-.087)
    for s=-1,1,2 do
        M.valve(b,V(.42*s,-.241,.06),V(1.24*s,-.222,1.483),V(.211*s,-.067,0),
            V(0,-1,0),.233,"Nacre","Cerulean")
        M.jack(b,V(s*.481,-.074,.031),V(s*.428,-.194,.64),.054)
    end
    K.joint(b,"Lantern")
    fair(b,"Jet",V.ZERO,.401,.409,.628,nil,-.089)
    lens(b,V(0,0,.239),.174,Q.IDENTITY)
    K.ring(b,"Zest",V(0,0,.198),.212,.026,22,V.FORWARD)
    for j=-1,1,2 do pipe(b,"Chrome",V(.15*j,0,0),V(.279*j,.136,-.091),.041,8) end
end

local function torso(b)
    for j=0,1 do
        local width=j==0 and 1.427 or 1.194
        K.joint(b,j==0 and "Hull" or "Waist")
        local o=V(0,0,j==0 and .205 or -.59)
        fair(b,"Carbon",o,width,.849-j*.131,1.49,Q(-2,0,0),j*.122,.038,.705,24)
        fair(b,"Alloy",o+V(0,-.244,0),width*.712,.556,1.397)
        for t=0,3 do
            local p=o+V(0,-.43,.52-t*.341)
            sheet(b,t%2==0 and "Nacre" or "Alloy",p,width*.733,.137,.345,Q(-11,0,0),.12,.018,.038)
            for s=-1,1,2 do
                local a=p+V(width*.465*s,.399,0)
                local q=Q(-17,s*5,-s*46)
                fair(b,"Nacre",a+V(0,.097,.021),.356,.291,.434,q,.21,-.081,.498,16)
                sheet(b,j==0 and t==1 and "Zest" or "Alloy",a+V(s*.154,.058,.017),.194,.094,.43,q,.034,-.029,.027)
                vane(b,"Nacre",a+V(-s*.215,.276,.096),a+V(-s*.121,.552,-.271),.203,.144,.77,-s*22)
                pipe(b,"Cerulean",a+V(.143*s,-.067,.115),a+V(s*.16,-.072,-.092),.023,6)
                M.cowl(b,"Zest",a+V(-.164*s,.309,.031),a+V(-.092*s,.394,-.129),.193,.137,.423,-.117)
            end
        end
    end
end

local function paddle(b,i)
    local s=i%2==1 and -1 or 1
    local elbow=V(.532*s,-.188,-.415)
    K.joint(b,"Fin"..i)
    hub(b,V.ZERO,s,.184,.228)
    M.cowl(b,"Carbon",V.ZERO,elbow,.363,.312,.184,-.032)
    M.cowl(b,"Nacre",V(0,.122,-.014),elbow+V(0,.137,0),.319,.181,.287,-.036)
    vane(b,"Zest",V(0,.184,0),elbow+V(0,.171,0),.091,.066,.24)
    K.joint(b,"Paddle"..i)
    hub(b,V.ZERO,s,.134,.177)
    local fore=i<3
    local size=fore and 1. or .59
    for k=0,5 do
        local tip=V(s*(2.558-.365*k),.396-.133*k,.617-.476*k)*size
        local camber=V(.213*s,.236-.052*k,.18)*size
        M.valve(b,V(0,0,-.057*k),tip,camber,V.UP,(.34-.015*k)*size,
            k%3==1 and "Jet" or "Nacre",k%2==0 and "Cerulean" or "Zest")
        -- Countermarks on the underside remain visible above a swimmer.
        for j=1,3 do
            local t=.518+j*.107
            local bead=tip*t+V(0,-.047*size,-.057*k*(1.-t))+camber*(4*t*(1-t))
            local r=(.057-.011*j)*size
            K.oval(b,"Cerulean",bead,r,r*.91,r)
        end
    end
    M.jack(b,V.ZERO,V(.051*s,0,-.314),.092)
end

local function tail(b)
    for i=1,5 do
        K.joint(b,"Caudal"..i)
        local r=1.24-i*.183
        fair(b,"Carbon",V(0,0,-.236),.866*r,.606*r,.812,nil,-.164,-.046)
        K.ring(b,"Alloy",V(0,0,-.059),.311*r,.069*r,16,V.FORWARD)
        sheet(b,i==2 and "Zest" or "Nacre",V(0,.246*r,-.293),.712*r,.126*r,.56,nil,-.21,.037,.023)
        for j=-1,1,2 do
            local light=V(.369*r*j,.126*r,-.185)
            pipe(b,"Cerulean",light,light+V(0,.014,-.237),.03*r,6,.011)
            local a=V(.264*r*j,.258*r,-.247)
            vane(b,"Carbon",a,a+V(j*.063,.318*r,-.433),.129*r,.17*r,.6)
            M.cowl(b,"Zest",a,a+V(j*.067,.199*r,-.352),.122*r,.146*r,.64,.067)
            pipe(b,"Cerulean",a-V(0,.082,0),a+V(j*.021,-.081,-.27),.023*r,6)
        end
    end
    vane(b,"Alloy",V(0,0,-.324),V(0,.717,-1.245),.171,.275,.85,0)
    vane(b,"Nacre",V(0,0,-.342),V(0,.109,-1.39),.166,.29,.568,0)
    vane(b,"Zest",V(0,0,-.281),V(0,-.472,-.839),.15,.182,.712)
end

return function()
    local b=K.new()
    b:Bone("Hull",nil,V.ZERO)
    b:Bone("Skull","Hull",V(0,0,.782))
    b:Bone("Jaw","Skull",V(0,-.13,.025))
    b:Bone("Lantern","Jaw",V(0,-.377,.875),Q(23,0,0))
    b:Bone("Waist","Hull",V(0,0,-.479))
    for i=1,4 do
        local s=i%2==1 and -1 or 1
        b:Bone("Fin"..i,i<3 and "Hull" or "Waist",V((i<3 and .619 or .489)*s,-.18,i<3 and .612 or -.654))
        b:Bone("Paddle"..i,"Fin"..i,V(.532*s,-.188,-.415))
    end
    for i=1,5 do b:Bone("Caudal"..i,i==1 and "Waist" or "Caudal"..(i-1),V(0,0,i==1 and -1.164 or -.56)) end
    M.joints(b,spec.plates)
    skull(b)
    torso(b)
    for i=1,4 do paddle(b,i) end
    tail(b)
    M.cells(b,spec.plates)
    return M.skin(b,"Caiman")
end
