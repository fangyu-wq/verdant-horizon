-- Submerged expansion joints around the four dome foundations beside the dive route.
local K=require "_proc.Kit"
local Q,V=Quaternion,Vector3
local pipe,box,ring=K.pipe,K.box,K.ring
local function group(b,id,p)
    local rand=K.stream(503+17*id)
    -- Match the outer jacket in Canopy, not the thinner telescopic shaft hidden inside it.
    local function radius(y) return 6.25-(y+13)*.61/14.14 end
    for _,y in ipairs({-12.71,-9.9,-4.16,-1.82}) do
        local a=V(p.x,y,p.z)
        local r=radius(y)
        pipe(b,"Steel",a-V.UP*.41,a+V.UP*.38,r+.36,24,r+.26)
        ring(b,"Emerald",a-V.UP*.36,r+.196,.266,32)
        ring(b,"Copper",a+V.UP*.28,r+.32,.129,32)
    end
    for i=0,11 do
        local orient=Q(0,30*i,0)
        local n=orient*V.FORWARD
        local a=V(p.x,-13.14,p.z)+n*(radius(-13.14)+.12)
        local c=V(p.x,-3.8,p.z)+n*(radius(-3.8)+.1)
        local dy=(c-a):Normalized()
        pipe(b,"Emerald",a,c,.218,9,.173)
        pipe(b,"Copper",a+dy*.8,a+dy*3.7,.269,8)
        if (i+id)%3==0 then
            box(b,"Steel",c-dy*2.01+n*.173,.719,2.44,.78,.119,orient)
            box(b,"Beam",c-dy*2.1+n*.582,.098,1.72,.041,.01,orient)
            K.cable(b,"Rubber",{c,c-dy*2.64+n*.55,a+dy*2.36+n*1.12,a+dy*.22},.126,15)
        end
        for j=0,2 do
            local y=rand(-13.7,-6.57)
            local m=V(p.x,y,p.z)+n*(radius(y)+rand(.13,.54))
            local k=rand(.13,.36)
            local t=orient*Q(rand(-13,16),rand(-25,21),rand(-7,8))
            K.oval(b,"Slate",m,.37+k,.063+k*.13,.26+k,t,nil,10)
            K.oval(b,j==0 and "Copper" or "Emerald",m+V.UP*k*.27,.34+k,.047+k*.08,.23+k,t,nil,9)
            pipe(b,"Gneiss",m,m+n*rand(.26,.48)+V.UP*k*1.33,k*.21,6,k*.4)
        end
    end
end
return function(base,rib)
    local b=K.new()
    local feet=base:CreateChild("Piers")
    for i=0,23 do
        if i~=17 then
            local p=rib(i,0)
            if i>=11 and i<=14 then group(b,i,p) end
            feet:CreateComponent("CollisionShape"):SetCylinder(9.63,11.,p-V.UP*12.51)
            feet:CreateComponent("CollisionShape"):SetCylinder(12.46,15.28,p+V.UP*.64)
            feet:CreateComponent("CollisionShape"):SetCylinder(5.73,3.61,p+V.UP*9.27)
        end
    end
    local fix=feet:CreateComponent("RigidBody")
    fix:SetCollisionLayerAndMask(CollisionLayerStatic,CollisionMaskStatic)
    K.limits(K.place(base,b,"Breakwater"),129,67)
end
