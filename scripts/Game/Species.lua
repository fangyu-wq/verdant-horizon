-- Rest poses shared by the modeller, locomotion solvers and field journal.
local V,Q=Vector3,Quaternion
local S={}
S.names={"Strider","Caiman","Keeper","Pursuer"}
S.Strider={
    title="渡穗",serial="A 17",code="SILKSAIL",span=4.61,height=3.36,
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
        s=s,fore=fore,phase=({.11,.63,.48,.04})[i],gallop=({.195,.364,.74,-.097})[i],
        hip=V(s*(fore and .369 or .304),fore and 0 or .057,fore and .641 or -.73),
        upper=V(s*.035,fore and -.656 or -.65,fore and .222 or -.346),
        lower=V(s*.008,fore and -.632 or -.692,fore and -.228 or .241),
    }
end
S.Pursuer={
    title="叩潮",serial="R 04",code="LOCKJAW",span=4.47,height=2.36,
    root=V(0,1.27,0),legs={},legsN=4,
    plates={
        {"Hull",V(-.473,.178,-.64),Q(-14,-108,14),.624},
        {"Hull",V(.473,.178,-.64),Q(-14,108,-14),.624},
    },
}
for i=1,4 do
    local s=i%2==0 and 1 or -1
    local fore=i<3
    S.Pursuer.legs[i]={
        s=s,fore=fore,phase=({.12,.65,.46,.97})[i],gallop=({.26,.13,.81,.68})[i],
        hip=V(s*(fore and .484 or .354),fore and .055 or -.035,fore and .574 or -.734),
        upper=V(s*.034,fore and -.56 or -.46,fore and .317 or -.369),
        lower=V(s*.041,fore and -.561 or -.574,fore and -.226 or .266),
    }
end
S.Caiman={
    title="滤光鳐",serial="N 09",code="LAMPLUME",span=7.86,height=1.65,
    root=V.ZERO,plates={
        {"Hull",V(0,.492,.52),Q(-88,0,180),.938},
        {"Waist",V(0,.413,-.383),Q(-98,0,180),.846},
    },
    legsN=4,
}
S.Keeper={
    title="抱种花母",serial="K 01",code="CALYX",span=9.5,height=6.82,
    root=V(0,2.314,0),plates={
        {"Hull",V(-1.39,.826,1.089),Q(-12,-26,18),1.628},
        {"Hull",V(1.39,.826,1.089),Q(-12,26,-18),1.628},
        {"Mantle",V(0,.857,.823),Q(-9,0,0),1.403},
    },
    legs={},legsN=6,
}
-- The detached fan's convex hull uses the same two rows as the baked crown.
function S.Keeper.petal(s,i)
    local angle=.071+i*.264
    local ray=V(s*math.sin(angle),math.cos(angle),0)
    local tip=ray*(3.06+.77*math.sin(i*1.327))+V(s*.21,.078,-1.05+.211*i)
    local foot=ray*.36+V(.082*s,0,-.433+.092*i)
    return foot,tip,tip*.61+V(.314*s,-.111,.762)
end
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
