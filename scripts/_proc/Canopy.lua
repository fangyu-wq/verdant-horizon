-- The Solarium was assembled in petals. Glass ribs delaminate into a lattice to the south-west.
local K=require "_proc.Kit"
local V=Vector3
local pi,sin,cos,rad=math.pi,math.sin,math.cos,math.rad
local C=Color
---@param p Vector3
local function normal(p) return (p+V(5,7,-4)):Normalized() end

---@param rib fun(i:number,j:number,dr?:number):Vector3
---@param lengths integer[]
local function screens(base,rib,lengths)
    local roll=K.stream(125)
    for sector=0,3 do
        local b=K.new()
        for i=sector*6,sector*6+5 do
            local avail=math.min(lengths[i+1],lengths[(i+1)%24+1])
            local top=lengths[i+1]
            for j=0,top-1 do
                local p,q=rib(i,j),rib(i,j+1)
                local axis=(q-p):Normalized()
                local tangent=axis:CrossProduct(normal(p)):Normalized()
                local width=(i%3==0 and 1.6 or .84)*(1-j*.038)
                -- Service galleries and cast connectors anchor the pressurized skin.
                local collar=p+axis*.58
                K.pipe(b,"Steel",collar-axis*.67,collar+axis*.43,width*1.53,10)
                K.pipe(b,"Copper",collar+axis*.39,collar+axis*.61,width*1.57,12)
                if j%2==0 then
                    K.pipe(b,"Ivory",p+normal(p)*width,q+normal(q)*width,.24,7)
                    K.pipe(b,"Steel",p-tangent*width,rib(i,j+1,-2.8),.205,6)
                end
                if (i+j)%4==0 then
                    K.beam(b,"Beam",p+normal(p)*(width+.27)+axis*.9,
                        p+normal(p)*(width+.27)+axis*2.72,.165,.154,.03)
                end
                if j<avail then
                    local r,s=rib(i+1,j+1),rib(i+1,j)
                    local span=s-p
                    local split=(i>=12 and i<21)
                    local closed=roll()<(split and .36 or .84)
                    if i==14 and j<4 then closed=false end
                    if closed or j==4 or j==8 then
                        K.beam(b,"Steel",p,s,.42,.56,.058)
                        K.pipe(b,"Steel",rib(i+.5,j),rib(i+.5,j+1),.24,8)
                    end
                    if closed then
                        local shell=(j==0 or j==4 or j>=9 or (i%5==1 and j>2))
                        local material=shell and (j==4 and "Copper" or (roll()<.34 and "Emerald" or "Ivory")) or "DiaGlass"
                        local n=normal((p+q+r+s)*.25)
                        for wing=0,1 do
                            local u,v=wing*.5+.028,wing*.5+.465
                            local a=p+span*u+axis*.21
                            local d=p+span*v+axis*.21
                            local c=q+(r-q)*v-axis*.22
                            local e=q+(r-q)*u-axis*.22
                            local tear=roll()<(split and .71 or .18)
                            if tear then
                                c=d+(c-d)*roll(.13,.81)
                                e=a+(e-a)*roll(.17,.89)+n*roll(-.67,.61)
                                K.pipe(b,"Steel",e,e-axis*roll(1,7)+tangent*roll(-.43,.53),.126,6,.061)
                            end
                            if not tear or roll()>.24 then
                                local t=roll(.68,.99)
                                K.plate(b,material,a,e,c,d,n*(shell and .49 or .24),C(t,t*.99,t*.96))
                                K.pipe(b,(j%3==0 and "Copper" or "Steel"),a,e,.176,6)
                                if j==4 or j==9 then
                                    K.pipe(b,"Steel",a+n*.28,d+n*.28,.24,6)
                                    K.pipe(b,"Ivory",a+n*.31+axis*.7,d+n*.31+axis*.7,.104,6)
                                end
                            end
                        end
                    elseif j%3==1 then
                        K.cable(b,"Steel",{p,(p+s)*.5-V(0,roll(1,6),0),s},.116,10)
                    end
                    if j==1 or j==4 then
                        local c=rib(i,j,-5.8)
                        K.beam(b,"Steel",c,rib(i+1,j,-5.8),1.42,1.52,.13)
                        K.pipe(b,"Steel",c,p,.61,8)
                    end
                end
            end
            if top>0 then
                local foot=rib(i,0)
                local core=foot+V(0,7.14,0)
                K.pipe(b,"Basalt",foot-V(0,7,0),core,6.25,12,5.64)
                K.pipe(b,"Copper",core,core+V(0,.58,0),5.8,12)
                K.pipe(b,"Ivory",core+V(0,.58,0),core+V(0,1.24,0),5.47,12,4.9)
                for k=0,3 do
                    local d=V(cos(k*pi*.5+i),0,sin(k*pi*.5+i))
                    K.beam(b,"Steel",core+d*4.71,foot+d*2+V(0,10.9,0),.82,.9,.08)
                end
                if top<11 then
                    local endp=rib(i,top)
                    K.cable(b,"Steel",{endp,endp+V(1,-3,1),endp+V(2,-10,1),endp+V(-2,-roll(12,22),2)},.196)
                    K.pipe(b,"Copper",endp,endp+V(3.2,-4.2,1.11),.53,8,.26)
                end
            end
        end
        K.place(base,b,"Shields"..sector)
    end
end

-- The mirrors are a split paraboloid. Its missing south-west sector exposes
-- the return yokes that are normally hidden under the silvered faces.
local function collector(b,center)
    local function shell(t,x)
        local r=11+27*t
        return V(x*(2.15+4.78*t),98.6+2.96*t+11.27*t*t+.54*x*x,r)
    end
    K.ring(b,"Copper",center+V(0,78,0),11.8,.98,48)
    K.lathe(b,"Steel",{{12,77},{11.8,79},{6.1,84},{4.7,96},{11,98},{11,99},{4.3,99}},center,32)
    K.ring(b,"Steel",center+V(0,99,0),11,.95,64)
    K.ring(b,"Beam",center+V(0,99.7,0),10.61,.22,64)
    for i=0,15 do
        b:Push(center,Quaternion(22.5*i,V.UP))
        local broken=i==8 or i==9 or i==10
        local stop=broken and .27 or 1.
        local lift=V(0,1.11,0)
        local hinge=V(0,98.8,19.8)
        K.beam(b,"Steel",V(0,98.45,11),hinge,1.14,1.28,.17)
        K.pipe(b,"Steel",hinge-V.RIGHT*3.42,hinge+V.RIGHT*3.42,1.38,16)
        for s=-1,1,2 do
            local tips={}
            for j=0,10 do tips[#tips+1]=shell(stop*j/10,s*.93)-lift end
            K.cable(b,"Copper",tips,.34,20,7)
            K.pipe(b,"Ivory",hinge+V(2.8*s,0,0),hinge+V(3.7*s,0,0),1.14,12,.8)
            local strut=V(s*1.7,78,11.7)
            local endcap=shell(stop*.79,s*.75)-lift
            K.pipe(b,"Steel",strut,endcap,.43,10)
            K.pipe(b,"Ivory",strut,strut:Lerp(endcap,.64),.78,12,.63)
        end
        if not broken then
            for j=0,3 do
                local u,v=j*.25+.006,(j+1)*.25-.006
                local a,c=shell(u,-.922),shell(v,-.922)
                local d,e=shell(v,.922),shell(u,.922)
                K.plate(b,j==0 and "Copper" or "Ivory",a,c,d,e,lift)
                K.plate(b,"Steel",a-lift,c-lift,d-lift,e-lift,V(0,.38,0))
                K.beam(b,"Copper",c,d,.22,.31,.04)
                for n=-1,1 do
                    local x=n*.46
                    local offset=V.UP*(.54*(.922^2-x*x)+.03)
                    K.beam(b,"Steel",shell(u,x)+offset,shell(v,x)+offset,.125,.17,.04)
                end
            end
            K.beam(b,"Beam",shell(.995,-.78),shell(.995,.78),.25,.29,.045)
            K.pipe(b,"Copper",shell(.34,0)-V.UP*1.4,shell(.97,0)-V.UP*1.5,.61,12,.23)
        end
        b:Pop()
    end
    K.lathe(b,"Copper",{{4.8,98},{4.61,103},{2.2,105},{1.57,116},{3.98,119},{4.1,122},{2,123},{.1,126}},center,28)
    for i=0,3 do K.ring(b,"Gold",center+V(0,119.4+i*.77,0),4.03,.173,36) end
end

local function tower(base)
    local b=K.new()
    local center=V(-8,0,6)
    local gen=K.stream(512)
    K.lathe(b,"Steel",{{10,8},{13,9},{14,11},{13,13},{8,17},{6,41},{11,53},{13,66},{14,76},{12,78},{11,78}},center,36)
    K.lathe(b,"Copper",{{12.3,52},{12.7,53},{12,55},{10.6,57}},center,36)
    for k=0,2 do
        local size=19-k*2.4
        local h=17+k*15
        K.ring(b,"Copper",center+V(0,h,0),size,.86)
        K.ring(b,"Steel",center+V(0,h-1.7,0),size-.8,1.1)
        K.ring(b,"Beam",center+V(0,h-.5,0),size+.65,.1)
    end
    for i=0,15 do
        local a=i*pi/8
        local de=V(sin(a),0,cos(a))
        local rot=Quaternion(i*22.5,V.UP)
        local p=center+de*14
        local extent=gen(14,27)
        K.box(b,"Ivory",p+V(0,61,0),3.7,extent,1.5,.37,rot*Quaternion(9,0,0))
        K.pipe(b,"Steel",p+V(0,52,0),p+de*2+V(0,80,0),.56,8)
        K.beam(b,"Copper",center+de*8+V(0,5,0),center+de*18+V(0,16,0),1.7,1.47,.11)
        K.box(b,"Steel",center+de*13+V(0,15.5,0),4.11,1.6,12,.14,rot)
        K.box(b,"Gold",center+de*15.35+V(0,66,0),.33,extent*.23,.31,.06,rot*Quaternion(9,0,0))
        if i%4==0 then
            K.pipe(b,"Steel",center+de*8+V(0,76,0),center+de*8+V(0,gen(103,136),0),.55,10,.18)
        end
        if i%3==1 then
            K.cable(b,"Steel",{p+V(0,77,0),p+de*1.6+V(0,68,0),de*41+V(0,65,0),de*65+V(0,72,0)},.17,18)
        end
    end
    collector(b,center)
    -- The heliostat's outer rim has a double track, open spokes and engraved timing stops.
    local tilt=Quaternion(18,-24,24)
    local center2=V(-8,44,-9)
    for i=0,49 do
        local a=i*pi*1.39/49
        local rot=tilt*Quaternion(a*180/pi,V.FORWARD)
        local p=center2+rot*V.RIGHT*83
        K.box(b,"Steel",p,8,1.22,3.58,.27,rot)
        if i>4 and i<33 and i~=18 and i~=19 then
            local tiltAngle=(i==20 or i==28) and -69 or 18*sin(a*4)-21
            b:Push(p,rot*Quaternion(0,tiltAngle,0))
            K.pipe(b,"Copper",V(0,-3.39,0),V(0,3.39,0),1.97,16)
            for s=-1,1,2 do
                local out=s==1 and 12.6+3.42*cos(7*a) or 8.92
                K.pipe(b,"Steel",V.ZERO,V(s*out,0,0),.86,9,.51)
                if not (s==1 and (i==17 or i==29)) then
                    local near,far=s*1.86,s*out
                    local width=s==1 and 2.21 or 2.69
                    K.plate(b,"Ivory",V(near,-2.98,0),V(far,-width,.81),V(far,width,.81),V(near,2.98,0),V(0,0,1.15))
                    for k=1,3 do
                        local u=(k-.5)/3
                        local x=near+(far-near)*u
                        local tile=V(x,0,-1.18+.81*u)
                        K.box(b,"Steel",tile,(out-2.43)/3,4.97-1.39*u,.39,.112,Quaternion(0,-s*4.8,0))
                    end
                    if i%4~=1 then
                        K.beam(b,"Beam",V(near,0,-1.427),V(far,0,-.65),.11,.116,.023)
                    end
                    K.pipe(b,"Copper",V(far,-width,0),V(far,width,0),.281,8)
                end
            end
            b:Pop()
        end
    end
    K.place(base,b,"Atlas")
end

return function(base,rib,lengths)
    screens(base,rib,lengths)
    tower(base)
end
