-- The lamp lifted from the chart table. Twin trunnions hold a stepped glass
-- lens inside a brass bearing scale. Its centre is the pickup pivot.
local K=require "_proc.Kit"
local V,Q=Vector3,Quaternion
local up,out=V.UP,V.FORWARD

return function()
    local b=K.new()
    local glass={{0,-.45},{.135,-.45}}
    for i=-5,5 do
        local y=i*.078
        local r=.292-i*i*.0042
        glass[#glass+1]={r-.032,y-.038}
        glass[#glass+1]={r,y-.006}
        glass[#glass+1]={r,y+.008}
        glass[#glass+1]={r-.032,y+.038}
    end
    glass[#glass+1]={.135,.45}
    glass[#glass+1]={0,.45}
    K.lathe(b,"Lightwell",glass,V.ZERO,64)
    for s=-1,1,2 do
        local axis=up*s
        K.pipe(b,"Zest",axis*.422,axis*.483,.236,32,.225)
        K.pipe(b,"Jet",axis*.481,axis*.578,.221,32,.147)
        K.ring(b,"Zest",axis*.502,.21,.018,40)
        K.pipe(b,"Zest",axis*.566,axis*.694,.108,12,.059)
        K.pipe(b,"Jet",axis*.67,axis*.97,.068,12)
        K.ring(b,"Beam",axis*.62,.096,.012,32)
        K.ring(b,"Zest",axis*.713,.078,.019,24)
        K.pipe(b,"Zest",axis*.906,axis*(s==1 and 1.132 or 1.029),.095,8,.009)
        for i=0,7 do
            local q=Q(i*45,up)
            K.box(b,"Zest",axis*.52+q*V(0,0,.177),.037,.112,.056,.009,q*Q(-s*34,0,0))
        end
        -- The two guards curve away from the optical axis, leaving the flash unobstructed.
        for j=-1,1,2 do
            K.cable(b,"Zest",{V(.128*s,-.456,.11*j),V(.33*s,-.216,.146*j),
                V(.33*s,.216,.146*j),V(.128*s,.456,.11*j)},.019,22,8)
        end
        local x=V.RIGHT*s
        K.pipe(b,"Jet",x*.355-out*.176,x*.355+out*.176,.044,12)
        K.pipe(b,"Zest",x*.343,x*.89,.027,10)
        K.pipe(b,"Jet",x*.608,x*.874,.063,12,.114)
        K.pipe(b,"Zest",x*.862,x*.976,.127,12,.079)
        K.oval(b,"Beam",x*.983,.026,.048,.048)
        K.ring(b,"Zest",out*(s*.054),.882,.025,96,out)
        K.ring(b,"Zest",out*(s*.051),.78,.014,96,out)
    end
    K.lathe(b,"Jet",{{.768,-.051},{.893,-.051},{.9,-.042},{.9,.042},
        {.893,.051},{.768,.051},{.768,-.051}},V.ZERO,96,Q(90,V.RIGHT))
    for i=0,71 do
        local q=Q(i*5,out)
        local major=i%6==0
        local r=major and .809 or .835
        K.box(b,major and "Beam" or "Zest",q*up*r,major and .024 or .013,major and .098 or .049,.113,.004,q)
        if major then
            K.ring(b,"Beam",V.ZERO,.899,.009,8,out,i*5+4,13)
            K.box(b,"Zest",q*up*.911,.078,.041,.128,.009,q)
        end
    end
    return K.compile(b,"Keystone")
end
