-- Midpoint subdivision with shorter tertiary side channels.
local K=require "_proc.Kit"
local V=Vector3
return function(scene)
    local seed=709
    local function rand()
        seed=(seed*16807)%2147483647
        return seed/1073741824-1
    end
    ---@param p Vector3
    ---@param q Vector3
    local function channel(b,p,q,width,steps,order)
        if steps==0 then
            K.pipe(b,"Afterlight",p,q,width,5)
            return
        end
        local d=q-p
        local mid=(q+p)*.5+V(rand()*.21,rand()*.057,rand()*.094)*d.length
        channel(b,p,mid,width,steps-1,order)
        channel(b,mid,q,width*.982,steps-1,order)
        if order<2 and steps>=3 and steps<=5 and rand()<.06 then
            local side=rand()<0 and -1 or 1
            local tip=mid+V(side*(.36+.3*rand()),-.65,.24*rand())*d.length
            channel(b,mid,tip,width*.51,steps-1,order+1)
        end
    end
    for i,p in ipairs({V(321,48,153),V(-123,24,181),V(74,26,224)}) do
        local b=K.new()
        channel(b,V(38*rand(),335,24*rand()),V.ZERO,.58,7,0)
        local lightning=K.place(scene,b,"ArcField"..i,p)
        lightning:GetComponent("StaticModel").castShadows=false
        lightning.enabled=false
    end
end
