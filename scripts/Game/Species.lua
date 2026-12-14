-- One rest-pose catalogue for the modeller, the locomotion solvers and Focus.
local V,Q=Vector3,Quaternion
local S={}
S.names={"Strider","Caiman","Keeper"}
S.Strider={
    title="掠风鹿",serial="A 17",code="ORIBI",span=4.61,height=3.36,
    root=V(0,1.49,0),seat=V(0,.444,-.144),
    plates={
        {"Hull",V(-.417,.078,-.69),Q(-9,-112,16),.583},
        {"Hull",V(.417,.078,-.69),Q(-9,112,-16),.583},
    },
    legs={},legsN=4,
}
for i=1,4 do
    local s=i%2==0 and 1 or -1
    local fore=i<3
    S.Strider.legs[i]={
        s=s,fore=fore,phase=({.11,.63,.48,.04})[i],
        hip=V(s*(fore and .369 or .304),fore and 0 or .057,fore and .641 or -.73),
        upper=V(s*.035,fore and -.656 or -.65,fore and .222 or -.346),
        lower=V(s*.008,fore and -.632 or -.692,fore and -.228 or .241),
    }
end
S.Caiman={
    title="寻灯鳄",serial="N 09",code="FLOOD",span=7.86,height=1.65,
    root=V.ZERO,plates={
        {"Hull",V(0,.492,.52),Q(-88,0,180),.938},
        {"Waist",V(0,.413,-.383),Q(-98,0,180),.846},
    },
    legsN=4,
}
S.Keeper={
    title="熔心守卫",serial="K 01",code="CENSER",span=9.5,height=5.72,
    root=V(0,2.314,0),plates={
        {"Hull",V(-1.39,.826,1.089),Q(-12,-26,18),1.628},
        {"Hull",V(1.39,.826,1.089),Q(-12,26,-18),1.628},
        {"Mantle",V(0,.857,.823),Q(-9,0,0),1.403},
    },
    legs={},legsN=6,
}
for i=1,6 do
    local s=i%2==0 and 1 or -1
    local tier=1-(i-1)//2
    S.Keeper.legs[i]={
        s=s,tier=tier,phase=(tier*s*.5+(s==1 and .5 or 0))%1,
        hip=V(s*.982,-.311,1.017*tier),
        upper=V(s*(tier==0 and 1.961 or 1.591),.626,1.343*tier),
        lower=V(s*(tier==0 and .734 or .529),-2.367,.645*tier),
    }
end
return S
