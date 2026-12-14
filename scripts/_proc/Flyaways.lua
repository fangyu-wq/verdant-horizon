-- Tapered locks following the H3.5 head in bind space (millimetres).
-- Keep the original silhouette under them; one opaque draw, no alpha sorting.
local K=require "_proc.Kit"
local V=Vector3
local sin,cos=math.sin,math.cos

---@param head Node
return function(head)
    local b=K.new()
    local rand=K.stream(76215)
    ---@param guide fun(t:number,u:number):Vector3
    ---@param across Vector3
    local function lock(guide,width,across,phase)
        local g=PlaneGeometry(1,1,2,27)
        g:Deform(function(x,y)
            local t=y+.5
            local u=1.-t
            local w=width*(.026+.974*u^.69)*(.98+.13*sin(8.*t+phase))
            w=w*math.min(1.,.12+5.4*t)
            local pnt=guide(t,u)+across*(x*w)+V(0,0,(.35-math.abs(x))*.67*w)
            return pnt.x*.001,pnt.y*.001,pnt.z*.001
        end)
        g:ComputeVertexNormals()
        b:Add("Filament",g,{color=Color(.5+.33*sin(phase),math.min(1.,width*.29),.31),castShadows=false})
    end
    ---@param p Vector3
    ---@param q Vector3
    ---@param r Vector3
    ---@param s Vector3
    local function curl(p,q,r,s,width,across,phase)
        lock(function(t,u)
            return p*(u^3)+q*(3.*u*u*t)+r*(3.*u*t*t)+s*(t^3)
        end,width,across,phase)
    end
    for _,d in ipairs({-1,1}) do
        local function p(x,y,z) return V(d*x,y,z) end
        -- The loose hairs at the part turn outwards along the forehead. Their
        -- ends sit just above the scan, following the curve to the temple.
        for j=0,5 do
            local a=j*2.4+d
            local x=1.2+4.25*j
            local z=136.8-.008*x*x
            curl(p(x+1,1595,z-5),p(x-3,1588,z+3),
                p(x+3,1581+2.3*sin(a),z-.1),p(x+8+2*cos(a),1582+2.7*sin(a),z-1.1),
                .72+.24*cos(a),p(.86,.45,-.08),a)
        end
        -- Continue the three blunt ends on the source scan into points, starting
        -- inside the original locks. Nothing is painted over the face.
        local side=p(.84,0,-.53)
        curl(p(65,1486,115),p(65,1478,113),p(63,1465,107),p(57,1454+3*d,105),6.4,side,1.9+d)
        curl(p(67,1503,109),p(67,1494,105),p(71,1485,99),p(68,1476-5*d,98),5.6,side,3.4+d)
        curl(p(54,1518,131.5),p(55,1503,129),p(58,1487,123),p(56,1472+4*d,117),6.3,side,2.8-d)
        -- Split the last centimetres into finer, offset tips. Keep a gap
        -- between them in profile as well as in the frontal view.
        for j=-1,1,2 do
            curl(p(65,1486,115),p(64+3*j,1481,117),p(64+4*j,1465,112),
                p(56+4*j,1456+7*j*d,107+2*j),1.47,side,3.+j*d)
            curl(p(54,1518,131.5),p(56+4*j,1504,134),p(58+5*j,1489,123),
                p(57+3*j,1475-6*j*d,121),1.31,side,1.+j*d)
        end
        -- Split each temple curl into a dark core and finer, differently cut
        -- fibres. The three arcs cross the scan at different depths below the eye.
        for k=0,2 do
            for j=0,18 do
                local a=rand(0.,6.283)
                local lane=j<3 and (j-1)*.33 or rand(-1.,1.)
                local length=rand(-9.,9.)-8.9*sin(a+2.*k)
                local near=rand(-3.7,4.9)
                local span=lane*(5.6+1.4*k)
                local width=j<3 and 2.73 or rand(.39,1.02)
                curl(p(34+k*4.06,1582,122),p(47+7*k+span,1543,161-7*k+near),
                    p(55+9.2*k+span+4.7*cos(a),1504,138-9.2*k+near),
                    p(53+6.7*k+span+6.*sin(a),1479-9.5*k+length+4*d,117-8.4*k+near+4.*cos(a)),
                    width,side,a)
            end
        end
        -- Wind lifts the outer layer over the crown, then draws the fibres
        -- back under the tie. Separate small groups rather than a uniform halo.
        for i=0,12 do
            local x=2.8*i
            local sweep=rand(-7.,8.)
            local lift=rand(0.,9.)
            for j=1,4 do
                local a=rand(0.,6.283)
                local lean=rand(-2.2,2.2)
                curl(p(x,1596,126-.007*x*x),p(x+sweep+lean,1641+lift-.22*x,166-x*.58),
                    p(x*1.56+lean,1677-.39*x+lift+4.*sin(a),66+6.*cos(a)),
                    p(x*.57,1633,-29),rand(.34,.79),p(.97,-.08,.14),a)
            end
        end
        for i=0,29 do
            local a=rand(0.,6.283)
            local bend=rand(-9.,8.)
            curl(p(46,1615,98),p(82+bend,1617+9.*sin(a),108+bend),
                p(97+6.*cos(a),1581+bend,29+27*sin(a)),p(85+6.*cos(a),1502+14.*sin(a),-11+bend),
                rand(.34,.82),p(.7,.31,.43),a)
        end
        for i=1,7 do
            local a=2.4*i+d
            curl(p(46,1615,98),p(81+9*sin(a),1615,89+26*cos(a)),
                p(107+7*cos(a),1565,15+30*sin(a)),p(76,1515,-2+11*cos(a)),
                1.02+.35*sin(a),p(.79,.61,0),a)
        end
    end
    -- Ellipsoid fitted to the knot. Each wisp enters at the tie, lifts only
    -- a few mm off the scan and twists back in at a different latitude.
    for i=1,91 do
        local a=2.39996*i
        local phase=1.63*i
        local lift=10.4+2.6*sin(phase)+rand(0.,4.)
        lock(function(t)
            local phi=-.91+(2.43+.48*cos(phase))*t
            local theta=a+t*(.54+.29*sin(a*1.77))
            local offset=-6.7+lift*sin(math.pi*t*.87)+1.25*sin(8.75*t+phase)
            local ring=cos(phi)
            return V(-1.8+(48.1+offset)*ring*cos(theta),1655.1+(54.3+offset)*sin(phi),
                -63.2+(51.2+offset)*ring*sin(theta))
        end,.71+.33*cos(phase),V(-sin(a+.24),.29,cos(a+.24)),phase)
    end
    local n=K.place(head,b,"Filament",V(0,-1.466,-.049))
    local hair=n:GetComponent("StaticModel")
    hair.viewMask=1
    hair.drawDistance=9
end
