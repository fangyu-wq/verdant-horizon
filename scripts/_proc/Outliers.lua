-- Outer volcanic arc. Continuous annuli sit beyond the traversable island,
-- with detached skerries in front and a lower, more distant central saddle.
local V,C=Vector3,Color
local K=require "_proc.Kit"
local max,abs,pi,sin,cos=math.max,math.abs,math.pi,math.sin,math.cos

local function caldera(b,i)
    local back=i==1
    local ring=PlaneGeometry(1,1,back and 1381 or 1109,21)
    ring:Deform(function(u,v)
        local a=u*2*pi
        local shelf=sin(a*4+i)*.45+cos(a*11-i)*.31+sin(a*7+.717)*.24
        local axis=v+.065*cos(9*a+i*3)+.045*sin(22*a-i)+.043*sin(5*a)+.024*sin(51*a+3*i)
        local t=a+.13*v+.031*sin(16*a+4*v)+.006*sin(67*a+v*11)
        local flank=max(0.,1.-abs(axis*2.36)^1.46)^.95
        local strata=sin(t*21.+2*v+i)+.67*cos(37*t-2.3*i)+.52*sin(61*t+1.42*i-2.*v)
        local folds=.26*abs(sin(96*t+v*8))+.146*cos(168*t-11*v)+.132*sin(223*t+12*v)
        local crown=math.sqrt(max(.012,.57+.31*shelf+.201*strata))
        local fault=sin(28*t+.713*i)+.478*sin(96*t-i)+.291*sin(169*t+6*v)
        local ribs=math.abs(sin(231*t+fault*4.56))+.34*cos(367*t+3*v)+.35*sin(521*a+v*7)
        local uplift=29.*strata+89.*math.abs(fault)+28.*ribs+75.*folds
        local rise=back and (250.+256.*crown+uplift) or (-68.+318.*crown+uplift*.876)
        local h=-156.+rise*flank
        h=h+math.min(13.,max(0.,h)*.16)*(.56*math.sin(h*.19)+.9*math.sin(h*.11))
        local r=(back and 5490. or 3220.)+shelf*510.-v*(back and 2610. or 2190.)+34.*fault+21.*strata
        return r*sin(a),h,r*cos(a)
    end)
    ring:ComputeVertexNormals(true)
    ring:ApplyNoiseColor({base=.79,range=.177,scale=V(.017,.02,.017),seed=322+i})
    ring:ApplyGradientColor({from=-13,to=652,colorFrom=C(.49,.67,.72),colorTo=C(.64,.684,.788)})
    K.add(b,"Gneiss",ring,V.ZERO,nil,nil,false)
end
return function(scene)
    local b=K.new()
    caldera(b,1)
    caldera(b,2)
    local model=K.place(scene,b,"OutlyingIslands")
    local mesh=model:GetComponent("StaticModel")
    mesh.viewMask=1
end
