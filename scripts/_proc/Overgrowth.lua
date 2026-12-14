-- Clinging colonies choose bolt flanges, open gutters and the failed ends of steel ribs.
local K=require "_proc.Kit"
local V,Q,C=Vector3,Quaternion,Color
local sin,cos=math.sin,math.cos
local grow=K.stream(21407)
local function spray(b,p,w,h,tint,angle)
    for j=1,3 do
        local plane=PlaneGeometry(w*grow(.87,1.14),h,2,2)
        plane:Deform(function(x,y) return x,y,(.28*x*x-.39*y*y)/h end)
        plane:ComputeVertexNormals()
        b:Push(p,Q(j==3 and -64 or grow(-33,33),angle+j*67,grow(-31,31))):Add("Epiphyte",plane,{color=tint}):Pop()
    end
end
---@param p Vector3
local function lianas(b,p,size,number)
    local s=size
    local c=C(.31,.43,.14)
    local amber=C(.83,.58,.106)
    local fresh=C(.69,.78,.34)
    local angle=grow(0,360)
    spray(b,p,s*1.97,s*1.44,c,angle)
    for k=1,number do
        local phi=k*2.381+angle
        local d=V(sin(phi),0,cos(phi))
        local a=p+d*grow(.4,.83)*s
        local q=a+V(0,grow(-.45,.7)*s,0)
        spray(b,q,s*grow(1.04,1.53),s*grow(.84,1.34),grow()<.31 and amber or fresh,phi*57.29)
        if grow()<.72 then
            local reach=s*grow(1.17,4.94)
            local rot=Q(0,phi*57.29,0)
            local mid=a+d*.31*s-V(0,reach*.28,0)
            local tip=a+d*s*.25-V(0,reach,0)
            K.cable(b,"Wicker",{p,mid,(mid+tip)*.5+d*.078*s,tip},.023*s,6,5)
            for j=1,3 do
                local t=j*.29
                local r=grow(.57,.97)*(1.19-t)*s
                b:Push(a+(tip-a)*t+d*.16*s,rot*Q(0,grow(-46,51),grow(-13,13))):Add("Epiphyte",
                    PlaneGeometry(r,reach*grow(.4,.61)),{color=(j==3 or grow()<.19) and amber or c}):Pop()
            end
        end
    end
end

return function(scene,rib,lengths)
    local root=scene:GetChild("Solarium")
    for quadrant=0,3 do
        local b=K.new()
        for i=quadrant*6,quadrant*6+5 do
            local last=lengths[i+1]
            for j=1,last do
                if (j==last and last<11) or (j==2 and grow()<.72) or (j>3 and grow()<.186) then
                    local p=rib(i,j) --[[@as Vector3]]
                    local n=V(p.x,.01,p.z):Normalized()
                    lianas(b,p+n*1.12,grow(1.67,4.15),grow()<.55 and 5 or 3)
                end
            end
        end
        K.place(root,b,"CrownFerns"..quadrant)
    end
    local road=scene:GetChild("Causeway")
    local b=K.new()
    for s=-1,1,2 do
        for j=1,30 do
            local x=s*grow(5.29,6.12)
            local z=(j-.62)*4+grow(-.7,.7)
            local h=z%50
            local p=V(x,(h>20 and h<30) and -.27 or (j%6==3 and 1.5 or .679),z)
            if grow()<.69 then lianas(b,p,grow(.31,1.39),3) end
            if j%2==0 then
                local d=V(3.81*s,.109,z)
                spray(b,d,.91,.42,C(.92,.83,.47),33)
            end
        end
        for j=0,1 do
            local z=30+j*58
            local foot=V(s*6.8,-5,z)
            local sky=V(s*10,42-j*5,z+10)
            for k=0,6 do
                local t=.072+k*.148
                local p=foot+(sky-foot)*t
                if grow()<.52 then
                    lianas(b,p+V(s*.81,.54,-1.47),grow(1.07,2.31),4)
                end
            end
        end
    end
    K.limits(K.place(road,b,"HangingGarden"),281,122)
end
